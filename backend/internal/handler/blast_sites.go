package handler

import (
	"encoding/json"
	"net/http"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type BlastSiteHandler struct {
	pool *pgxpool.Pool
}

func NewBlastSiteHandler(pool *pgxpool.Pool) *BlastSiteHandler {
	return &BlastSiteHandler{pool: pool}
}

type createBlastSiteRequest struct {
	MineID string `json:"mine_id"`
	Name   string `json:"name"`
}

type blastSiteResponse struct {
	ID        string `json:"id"`
	MineID    string `json:"mine_id"`
	Name      string `json:"name"`
	CreatedAt string `json:"created_at"`
}

func (h *BlastSiteHandler) Create(w http.ResponseWriter, r *http.Request) {
	var req createBlastSiteRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}
	if req.MineID == "" || req.Name == "" {
		http.Error(w, "missing required fields", http.StatusBadRequest)
		return
	}

	var resp blastSiteResponse
	var createdAt time.Time
	err := h.pool.QueryRow(r.Context(), `
		INSERT INTO blast_sites (mine_id, name)
		VALUES ($1::uuid, $2)
		RETURNING id::text, mine_id::text, name, created_at
	`, req.MineID, req.Name).Scan(&resp.ID, &resp.MineID, &resp.Name, &createdAt)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	resp.CreatedAt = createdAt.Format(time.RFC3339)
	writeJSON(w, http.StatusCreated, resp)
}

type siteMemberItem struct {
	UserID string `json:"user_id"`
	Email  string `json:"email"`
}

type blastSiteDetailResponse struct {
	ID        string           `json:"id"`
	MineID    string           `json:"mine_id"`
	Name      string           `json:"name"`
	Members   []siteMemberItem `json:"members"`
	CreatedAt string           `json:"created_at"`
}

func (h *BlastSiteHandler) GetByID(w http.ResponseWriter, r *http.Request) {
	siteID := chi.URLParam(r, "siteID")

	var resp blastSiteDetailResponse
	var createdAt time.Time
	err := h.pool.QueryRow(r.Context(), `
		SELECT id::text, mine_id::text, name, created_at FROM blast_sites WHERE id = $1::uuid
	`, siteID).Scan(&resp.ID, &resp.MineID, &resp.Name, &createdAt)
	if err != nil {
		http.Error(w, "not found", http.StatusNotFound)
		return
	}
	resp.CreatedAt = createdAt.Format(time.RFC3339)

	rows, err := h.pool.Query(r.Context(), `
		SELECT u.id::text, u.email FROM blast_site_members bsm
		JOIN users u ON u.id = bsm.user_id
		WHERE bsm.blast_site_id = $1::uuid
	`, siteID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	defer rows.Close()

	resp.Members = []siteMemberItem{}
	for rows.Next() {
		var m siteMemberItem
		if err := rows.Scan(&m.UserID, &m.Email); err != nil {
			http.Error(w, "internal error", http.StatusInternalServerError)
			return
		}
		resp.Members = append(resp.Members, m)
	}

	writeJSON(w, http.StatusOK, resp)
}

type addMemberRequest struct {
	UserID string `json:"user_id"`
}

func (h *BlastSiteHandler) AddMember(w http.ResponseWriter, r *http.Request) {
	siteID := chi.URLParam(r, "siteID")

	var req addMemberRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.UserID == "" {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}

	_, err := h.pool.Exec(r.Context(), `
		INSERT INTO blast_site_members (blast_site_id, user_id)
		VALUES ($1::uuid, $2::uuid)
		ON CONFLICT DO NOTHING
	`, siteID, req.UserID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

type createCalibrationProfileRequest struct {
	CalibrationMethod  string  `json:"calibration_method"`
	StereoBaselineMm   float64 `json:"stereo_baseline_mm"`
	FocalLengthPx      float64 `json:"focal_length_px"`
	CalibrationDate    string  `json:"calibration_date"`
	UncertaintyPercent float64 `json:"uncertainty_percent"`
}

type calibrationProfileResponse struct {
	ID                string  `json:"id"`
	CalibrationMethod string  `json:"calibration_method"`
	StereoBaselineMm  float64 `json:"stereo_baseline_mm"`
	FocalLengthPx     float64 `json:"focal_length_px"`
	CalibrationDate   string  `json:"calibration_date"`
	CreatedAt         string  `json:"created_at"`
}

func (h *BlastSiteHandler) GetCalibrationProfiles(w http.ResponseWriter, r *http.Request) {
	siteID := chi.URLParam(r, "siteID")

	rows, err := h.pool.Query(r.Context(), `
		SELECT id::text, calibration_method, stereo_baseline_mm, focal_length_px,
		       calibration_date::text, created_at
		FROM calibration_profiles
		WHERE blast_site_id = $1::uuid
		ORDER BY created_at DESC
	`, siteID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	defer rows.Close()

	profiles := []calibrationProfileResponse{}
	for rows.Next() {
		var p calibrationProfileResponse
		var createdAt time.Time
		if err := rows.Scan(
			&p.ID, &p.CalibrationMethod, &p.StereoBaselineMm, &p.FocalLengthPx,
			&p.CalibrationDate, &createdAt,
		); err != nil {
			http.Error(w, "internal error", http.StatusInternalServerError)
			return
		}
		p.CreatedAt = createdAt.Format(time.RFC3339)
		profiles = append(profiles, p)
	}
	if err := rows.Err(); err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	writeJSON(w, http.StatusOK, profiles)
}

func (h *BlastSiteHandler) CreateCalibrationProfile(w http.ResponseWriter, r *http.Request) {
	siteID := chi.URLParam(r, "siteID")

	var req createCalibrationProfileRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}
	if req.CalibrationMethod == "" || req.CalibrationDate == "" {
		http.Error(w, "missing required fields", http.StatusBadRequest)
		return
	}

	var resp calibrationProfileResponse
	var createdAt time.Time
	err := h.pool.QueryRow(r.Context(), `
		INSERT INTO calibration_profiles
			(blast_site_id, stereo_baseline_mm, focal_length_px, calibration_date,
			 calibration_method, uncertainty_percent)
		VALUES ($1::uuid, $2, $3, $4::date, $5, $6)
		RETURNING id::text, calibration_method, stereo_baseline_mm, focal_length_px,
		          calibration_date::text, created_at
	`, siteID, req.StereoBaselineMm, req.FocalLengthPx, req.CalibrationDate,
		req.CalibrationMethod, req.UncertaintyPercent,
	).Scan(
		&resp.ID, &resp.CalibrationMethod, &resp.StereoBaselineMm, &resp.FocalLengthPx,
		&resp.CalibrationDate, &createdAt,
	)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	resp.CreatedAt = createdAt.Format(time.RFC3339)
	writeJSON(w, http.StatusCreated, resp)
}
