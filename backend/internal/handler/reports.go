package handler

import (
	"net/http"
	"strings"

	"blast-analysis/backend/internal/storage"

	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type ReportHandler struct {
	pool    *pgxpool.Pool
	storage *storage.Client
}

func NewReportHandler(pool *pgxpool.Pool, s *storage.Client) *ReportHandler {
	return &ReportHandler{pool: pool, storage: s}
}

func (h *ReportHandler) List(w http.ResponseWriter, r *http.Request) {
	eventID := chi.URLParam(r, "eventID")

	rows, err := h.pool.Query(r.Context(), `
		SELECT id::text, format, generated_at::text
		FROM reports WHERE blast_event_id = $1::uuid
		ORDER BY generated_at DESC
	`, eventID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	defer rows.Close()

	type reportRow struct {
		ID          string `json:"id"`
		Format      string `json:"format"`
		GeneratedAt string `json:"generated_at"`
	}
	reports := []reportRow{}
	for rows.Next() {
		var rr reportRow
		if err := rows.Scan(&rr.ID, &rr.Format, &rr.GeneratedAt); err != nil {
			http.Error(w, "internal error", http.StatusInternalServerError)
			return
		}
		reports = append(reports, rr)
	}
	if err := rows.Err(); err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	writeJSON(w, http.StatusOK, reports)
}

func (h *ReportHandler) DownloadURL(w http.ResponseWriter, r *http.Request) {
	eventID := chi.URLParam(r, "eventID")
	format := chi.URLParam(r, "format")

	var minioPath string
	err := h.pool.QueryRow(r.Context(), `
		SELECT minio_path FROM reports
		WHERE blast_event_id = $1::uuid AND format = $2
		ORDER BY generated_at DESC LIMIT 1
	`, eventID, format).Scan(&minioPath)
	if err != nil {
		http.Error(w, "not found", http.StatusNotFound)
		return
	}

	const prefix = "reports/"
	if !strings.HasPrefix(minioPath, prefix) {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	objectKey := minioPath[len(prefix):]
	url, err := h.storage.DownloadPresignedURL(r.Context(), "reports", objectKey)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	writeJSON(w, http.StatusOK, map[string]string{"download_url": url})
}
