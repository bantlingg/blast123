package handler

import (
	"encoding/json"
	"net/http"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type MineHandler struct {
	pool *pgxpool.Pool
}

func NewMineHandler(pool *pgxpool.Pool) *MineHandler {
	return &MineHandler{pool: pool}
}

type createMineRequest struct {
	OrganizationID string `json:"organization_id"`
	Name           string `json:"name"`
}

type mineResponse struct {
	ID             string `json:"id"`
	OrganizationID string `json:"organization_id"`
	Name           string `json:"name"`
	CreatedAt      string `json:"created_at"`
}

func (h *MineHandler) Create(w http.ResponseWriter, r *http.Request) {
	var req createMineRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}
	if req.OrganizationID == "" || req.Name == "" {
		http.Error(w, "missing required fields", http.StatusBadRequest)
		return
	}

	var resp mineResponse
	var createdAt time.Time
	err := h.pool.QueryRow(r.Context(), `
		INSERT INTO mines (organization_id, name)
		VALUES ($1::uuid, $2)
		RETURNING id::text, organization_id::text, name, created_at
	`, req.OrganizationID, req.Name).Scan(
		&resp.ID, &resp.OrganizationID, &resp.Name, &createdAt,
	)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	resp.CreatedAt = createdAt.Format(time.RFC3339)
	writeJSON(w, http.StatusCreated, resp)
}

func (h *MineHandler) GetByID(w http.ResponseWriter, r *http.Request) {
	mineID := chi.URLParam(r, "mineID")

	var resp mineResponse
	var createdAt time.Time
	err := h.pool.QueryRow(r.Context(), `
		SELECT id::text, organization_id::text, name, created_at
		FROM mines WHERE id = $1::uuid
	`, mineID).Scan(&resp.ID, &resp.OrganizationID, &resp.Name, &createdAt)
	if err != nil {
		http.Error(w, "not found", http.StatusNotFound)
		return
	}
	resp.CreatedAt = createdAt.Format(time.RFC3339)
	writeJSON(w, http.StatusOK, resp)
}

type blastSiteListItem struct {
	ID        string `json:"id"`
	Name      string `json:"name"`
	CreatedAt string `json:"created_at"`
}

func (h *MineHandler) ListBlastSites(w http.ResponseWriter, r *http.Request) {
	mineID := chi.URLParam(r, "mineID")

	rows, err := h.pool.Query(r.Context(), `
		SELECT id::text, name, created_at FROM blast_sites
		WHERE mine_id = $1::uuid
		ORDER BY name
	`, mineID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	defer rows.Close()

	sites := []blastSiteListItem{}
	for rows.Next() {
		var item blastSiteListItem
		var createdAt time.Time
		if err := rows.Scan(&item.ID, &item.Name, &createdAt); err != nil {
			http.Error(w, "internal error", http.StatusInternalServerError)
			return
		}
		item.CreatedAt = createdAt.Format(time.RFC3339)
		sites = append(sites, item)
	}
	writeJSON(w, http.StatusOK, sites)
}
