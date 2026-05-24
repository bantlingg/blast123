package handler

import (
	"encoding/json"
	"net/http"
	"time"

	"blast-analysis/backend/internal/auth"

	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type BlastEventHandler struct {
	pool *pgxpool.Pool
}

func NewBlastEventHandler(pool *pgxpool.Pool) *BlastEventHandler {
	return &BlastEventHandler{pool: pool}
}

type createBlastEventRequest struct {
	BlastSiteID string  `json:"blast_site_id"`
	BlastDate   *string `json:"blast_date"`
	Description *string `json:"description"`
}

type blastEventResponse struct {
	ID          string  `json:"id"`
	BlastSiteID string  `json:"blast_site_id"`
	BlastDate   *string `json:"blast_date,omitempty"`
	Status      string  `json:"status"`
	CreatedAt   string  `json:"created_at"`
}

func (h *BlastEventHandler) Create(w http.ResponseWriter, r *http.Request) {
	var req createBlastEventRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.BlastSiteID == "" {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}

	claims := auth.ClaimsFromContext(r.Context())

	var id, status string
	var createdAt time.Time
	err := h.pool.QueryRow(r.Context(), `
		INSERT INTO blast_events (blast_site_id, created_by, blast_date, status)
		VALUES ($1::uuid, $2::uuid, $3::timestamptz, 'DRAFT')
		RETURNING id::text, status, created_at
	`, req.BlastSiteID, claims.UserID, req.BlastDate).Scan(&id, &status, &createdAt)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	writeJSON(w, http.StatusCreated, blastEventResponse{
		ID:          id,
		BlastSiteID: req.BlastSiteID,
		BlastDate:   req.BlastDate,
		Status:      status,
		CreatedAt:   createdAt.Format(time.RFC3339),
	})
}

type blastEventDetailResponse struct {
	ID          string  `json:"id"`
	BlastSiteID string  `json:"blast_site_id"`
	SiteName    string  `json:"site_name"`
	MineID      string  `json:"mine_id"`
	MineName    string  `json:"mine_name"`
	BlastDate   *string `json:"blast_date,omitempty"`
	Status      string  `json:"status"`
	CreatedAt   string  `json:"created_at"`
}

func (h *BlastEventHandler) GetByID(w http.ResponseWriter, r *http.Request) {
	eventID := chi.URLParam(r, "eventID")

	var resp blastEventDetailResponse
	var blastDate *time.Time
	var createdAt time.Time
	err := h.pool.QueryRow(r.Context(), `
		SELECT
			e.id::text, e.blast_site_id::text, s.name, s.mine_id::text, m.name,
			e.blast_date, e.status, e.created_at
		FROM blast_events e
		JOIN blast_sites s ON s.id = e.blast_site_id
		JOIN mines m ON m.id = s.mine_id
		WHERE e.id = $1::uuid
	`, eventID).Scan(
		&resp.ID, &resp.BlastSiteID, &resp.SiteName, &resp.MineID, &resp.MineName,
		&blastDate, &resp.Status, &createdAt,
	)
	if err != nil {
		http.Error(w, "not found", http.StatusNotFound)
		return
	}

	resp.CreatedAt = createdAt.Format(time.RFC3339)
	if blastDate != nil {
		s := blastDate.Format(time.RFC3339)
		resp.BlastDate = &s
	}

	writeJSON(w, http.StatusOK, resp)
}

type fragmentMetric struct {
	ID                   string   `json:"id"`
	P20Mm                float64  `json:"p20_mm"`
	P50Mm                float64  `json:"p50_mm"`
	P80Mm                float64  `json:"p80_mm"`
	CalibrationMethod    string   `json:"calibration_method"`
	UncertaintyPercent   float64  `json:"uncertainty_percent"`
	OccludedFraction     *float64 `json:"occluded_fraction,omitempty"`
	Recommendations      *string  `json:"recommendations,omitempty"`
	FragmentCount        *int     `json:"fragment_count,omitempty"`
	AvgConfidence        *float64 `json:"avg_confidence,omitempty"`
	CreatedAt            string   `json:"created_at"`
}

func (h *BlastEventHandler) GetFragmentMetrics(w http.ResponseWriter, r *http.Request) {
	eventID := chi.URLParam(r, "eventID")

	rows, err := h.pool.Query(r.Context(), `
		SELECT
			fm.id::text, fm.p20_mm, fm.p50_mm, fm.p80_mm,
			fm.calibration_method, fm.uncertainty_percent, fm.occluded_fraction,
			fm.recommendations::text, fm.created_at,
			sr.fragment_count, sr.avg_confidence
		FROM fragment_metrics fm
		LEFT JOIN segmentation_results sr ON sr.id = fm.segmentation_result_id
		WHERE fm.blast_event_id = $1::uuid
		ORDER BY fm.created_at DESC
	`, eventID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	defer rows.Close()

	metrics := []fragmentMetric{}
	for rows.Next() {
		var m fragmentMetric
		var createdAt time.Time
		if err := rows.Scan(
			&m.ID, &m.P20Mm, &m.P50Mm, &m.P80Mm,
			&m.CalibrationMethod, &m.UncertaintyPercent, &m.OccludedFraction,
			&m.Recommendations, &createdAt,
			&m.FragmentCount, &m.AvgConfidence,
		); err != nil {
			http.Error(w, "internal error", http.StatusInternalServerError)
			return
		}
		m.CreatedAt = createdAt.Format(time.RFC3339)
		metrics = append(metrics, m)
	}

	writeJSON(w, http.StatusOK, metrics)
}
