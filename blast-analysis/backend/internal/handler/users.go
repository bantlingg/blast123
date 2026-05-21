package handler

import (
	"encoding/json"
	"net/http"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"golang.org/x/crypto/bcrypt"
)

type UserHandler struct {
	pool *pgxpool.Pool
}

func NewUserHandler(pool *pgxpool.Pool) *UserHandler {
	return &UserHandler{pool: pool}
}

type createUserRequest struct {
	Email          string `json:"email"`
	Password       string `json:"password"`
	RoleID         string `json:"role_id"`
	OrganizationID string `json:"organization_id"`
}

type userResponse struct {
	ID             string `json:"id"`
	Email          string `json:"email"`
	RoleID         string `json:"role_id"`
	OrganizationID string `json:"organization_id"`
	IsActive       bool   `json:"is_active"`
	CreatedAt      string `json:"created_at"`
}

func (h *UserHandler) Create(w http.ResponseWriter, r *http.Request) {
	var req createUserRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}
	if req.Email == "" || req.Password == "" || req.RoleID == "" || req.OrganizationID == "" {
		http.Error(w, "missing required fields", http.StatusBadRequest)
		return
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	var resp userResponse
	var createdAt time.Time
	err = h.pool.QueryRow(r.Context(), `
		INSERT INTO users (organization_id, email, password_hash, role_id)
		VALUES ($1::uuid, $2, $3, $4::uuid)
		RETURNING id::text, email, role_id::text, organization_id::text, is_active, created_at
	`, req.OrganizationID, req.Email, string(hash), req.RoleID).Scan(
		&resp.ID, &resp.Email, &resp.RoleID, &resp.OrganizationID, &resp.IsActive, &createdAt,
	)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	resp.CreatedAt = createdAt.Format(time.RFC3339)
	writeJSON(w, http.StatusCreated, resp)
}

func (h *UserHandler) GetByID(w http.ResponseWriter, r *http.Request) {
	userID := chi.URLParam(r, "userID")

	var resp userResponse
	var createdAt time.Time
	err := h.pool.QueryRow(r.Context(), `
		SELECT id::text, email, role_id::text, organization_id::text, is_active, created_at
		FROM users WHERE id = $1::uuid
	`, userID).Scan(&resp.ID, &resp.Email, &resp.RoleID, &resp.OrganizationID, &resp.IsActive, &createdAt)
	if err != nil {
		http.Error(w, "not found", http.StatusNotFound)
		return
	}
	resp.CreatedAt = createdAt.Format(time.RFC3339)
	writeJSON(w, http.StatusOK, resp)
}

type updateUserRequest struct {
	Email    *string `json:"email"`
	IsActive *bool   `json:"is_active"`
}

func (h *UserHandler) Update(w http.ResponseWriter, r *http.Request) {
	userID := chi.URLParam(r, "userID")

	var req updateUserRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}

	_, err := h.pool.Exec(r.Context(), `
		UPDATE users SET
			email     = COALESCE($2, email),
			is_active = COALESCE($3, is_active),
			updated_at = NOW()
		WHERE id = $1::uuid
	`, userID, req.Email, req.IsActive)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (h *UserHandler) Delete(w http.ResponseWriter, r *http.Request) {
	userID := chi.URLParam(r, "userID")

	_, err := h.pool.Exec(r.Context(), `
		UPDATE users SET is_active = false, updated_at = NOW() WHERE id = $1::uuid
	`, userID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

type assignRoleRequest struct {
	RoleID string `json:"role_id"`
}

func (h *UserHandler) AssignRole(w http.ResponseWriter, r *http.Request) {
	userID := chi.URLParam(r, "userID")

	var req assignRoleRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.RoleID == "" {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}

	_, err := h.pool.Exec(r.Context(), `
		UPDATE users SET role_id = $2::uuid, updated_at = NOW() WHERE id = $1::uuid
	`, userID, req.RoleID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}
