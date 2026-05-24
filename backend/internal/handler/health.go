package handler

import (
	"context"
	"net/http"
	"time"

	"blast-analysis/backend/internal/storage"

	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/redis/go-redis/v9"
)

type HealthHandler struct {
	pool    *pgxpool.Pool
	rdb     *redis.Client
	storage *storage.Client
}

func NewHealthHandler(pool *pgxpool.Pool, rdb *redis.Client, s *storage.Client) *HealthHandler {
	return &HealthHandler{pool: pool, rdb: rdb, storage: s}
}

func (h *HealthHandler) Check(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 3*time.Second)
	defer cancel()

	type status struct {
		Postgres string `json:"postgres"`
		Redis    string `json:"redis"`
		Minio    string `json:"minio"`
	}

	s := status{Postgres: "ok", Redis: "ok", Minio: "ok"}
	httpStatus := http.StatusOK

	if err := h.pool.Ping(ctx); err != nil {
		s.Postgres = "error"
		httpStatus = http.StatusServiceUnavailable
	}
	if err := h.rdb.Ping(ctx).Err(); err != nil {
		s.Redis = "error"
		httpStatus = http.StatusServiceUnavailable
	}
	if err := h.storage.HealthCheck(ctx); err != nil {
		s.Minio = "error"
		httpStatus = http.StatusServiceUnavailable
	}

	writeJSON(w, httpStatus, s)
}
