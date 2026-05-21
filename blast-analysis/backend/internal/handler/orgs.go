package handler

import (
	"encoding/json"
	"net/http"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type OrgHandler struct {
	pool *pgxpool.Pool
}

func NewOrgHandler(pool *pgxpool.Pool) *OrgHandler {
	return &OrgHandler{pool: pool}
}

type createOrgRequest struct {
	Name string `json:"name"`
}

type orgResponse struct {
	ID        string `json:"id"`
	Name      string `json:"name"`
	CreatedAt string `json:"created_at"`
}

func (h *OrgHandler) Create(w http.ResponseWriter, r *http.Request) {
	var req createOrgRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.Name == "" {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}

	var resp orgResponse
	var createdAt time.Time
	err := h.pool.QueryRow(r.Context(), `
		INSERT INTO organizations (name) VALUES ($1)
		RETURNING id::text, name, created_at
	`, req.Name).Scan(&resp.ID, &resp.Name, &createdAt)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	resp.CreatedAt = createdAt.Format(time.RFC3339)
	writeJSON(w, http.StatusCreated, resp)
}

type orgDetailResponse struct {
	ID         string `json:"id"`
	Name       string `json:"name"`
	MinesCount int    `json:"mines_count"`
	CreatedAt  string `json:"created_at"`
}

func (h *OrgHandler) GetByID(w http.ResponseWriter, r *http.Request) {
	orgID := chi.URLParam(r, "orgID")

	var resp orgDetailResponse
	var createdAt time.Time
	err := h.pool.QueryRow(r.Context(), `
		SELECT o.id::text, o.name,
			   (SELECT COUNT(*) FROM mines WHERE organization_id = o.id) AS mines_count,
			   o.created_at
		FROM organizations o WHERE o.id = $1::uuid
	`, orgID).Scan(&resp.ID, &resp.Name, &resp.MinesCount, &createdAt)
	if err != nil {
		http.Error(w, "not found", http.StatusNotFound)
		return
	}
	resp.CreatedAt = createdAt.Format(time.RFC3339)
	writeJSON(w, http.StatusOK, resp)
}

type mineListItem struct {
	ID        string `json:"id"`
	Name      string `json:"name"`
	CreatedAt string `json:"created_at"`
}

func (h *OrgHandler) ListMines(w http.ResponseWriter, r *http.Request) {
	orgID := chi.URLParam(r, "orgID")

	rows, err := h.pool.Query(r.Context(), `
		SELECT id::text, name, created_at FROM mines
		WHERE organization_id = $1::uuid
		ORDER BY name
	`, orgID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	defer rows.Close()

	mines := []mineListItem{}
	for rows.Next() {
		var item mineListItem
		var createdAt time.Time
		if err := rows.Scan(&item.ID, &item.Name, &createdAt); err != nil {
			http.Error(w, "internal error", http.StatusInternalServerError)
			return
		}
		item.CreatedAt = createdAt.Format(time.RFC3339)
		mines = append(mines, item)
	}
	writeJSON(w, http.StatusOK, mines)
}
