package handler

import (
	"encoding/json"
	"fmt"
	"net/http"
	"time"

	"blast-analysis/backend/internal/queue"
	"blast-analysis/backend/internal/storage"

	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type BlastPassportHandler struct {
	pool    *pgxpool.Pool
	storage *storage.Client
	queue   *queue.Queue
}

func NewBlastPassportHandler(pool *pgxpool.Pool, s *storage.Client, q *queue.Queue) *BlastPassportHandler {
	return &BlastPassportHandler{pool: pool, storage: s, queue: q}
}

func (h *BlastPassportHandler) InitUpload(w http.ResponseWriter, r *http.Request) {
	eventID := chi.URLParam(r, "eventID")
	objectKey := fmt.Sprintf("%s/%d.pdf", eventID, time.Now().UnixNano())

	// generate presigned URL before inserting DB record to avoid orphaned rows
	uploadURL, err := h.storage.UploadPresignedURL(r.Context(), "blast-passports", objectKey)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	var passportID string
	err = h.pool.QueryRow(r.Context(), `
		INSERT INTO blast_passports (blast_event_id, minio_path, status)
		VALUES ($1, $2, 'PENDING')
		RETURNING id::text
	`, eventID, "blast-passports/"+objectKey).Scan(&passportID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	writeJSON(w, http.StatusCreated, map[string]string{
		"passport_id": passportID,
		"upload_url":  uploadURL,
		"object_key":  objectKey,
	})
}

func (h *BlastPassportHandler) ConfirmUpload(w http.ResponseWriter, r *http.Request) {
	eventID := chi.URLParam(r, "eventID")
	passportID := chi.URLParam(r, "passportID")

	var exists bool
	if err := h.pool.QueryRow(r.Context(), `
		SELECT EXISTS(SELECT 1 FROM blast_passports WHERE id = $1 AND blast_event_id = $2 AND status = 'PENDING')
	`, passportID, eventID).Scan(&exists); err != nil || !exists {
		http.Error(w, "not found", http.StatusNotFound)
		return
	}

	var jobID string
	err := h.pool.QueryRow(r.Context(), `
		INSERT INTO processing_jobs (blast_event_id, job_type, status)
		VALUES ($1, 'OCR', 'PENDING')
		RETURNING id::text
	`, eventID).Scan(&jobID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	if err := h.queue.EnqueueOCR(r.Context(), jobID, passportID); err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	writeJSON(w, http.StatusOK, map[string]string{"job_id": jobID, "status": "PENDING"})
}

type manualEntryRequest struct {
	TargetP80mm     float64        `json:"target_p80_mm"`
	ExtractedFields map[string]any `json:"extracted_fields"`
}

func (h *BlastPassportHandler) ManualEntry(w http.ResponseWriter, r *http.Request) {
	eventID := chi.URLParam(r, "eventID")

	var req manualEntryRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}

	fieldsJSON, _ := json.Marshal(req.ExtractedFields)

	_, err := h.pool.Exec(r.Context(), `
		INSERT INTO blast_passports (blast_event_id, target_p80_mm, extracted_fields, status)
		VALUES ($1, $2, $3, 'MANUAL')
		ON CONFLICT (blast_event_id) DO UPDATE
		SET target_p80_mm = $2, extracted_fields = $3, status = 'MANUAL', updated_at = NOW()
	`, eventID, req.TargetP80mm, fieldsJSON)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	w.WriteHeader(http.StatusNoContent)
}
