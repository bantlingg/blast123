package handler

import (
	"net/http"

	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type JobHandler struct {
	pool *pgxpool.Pool
}

func NewJobHandler(pool *pgxpool.Pool) *JobHandler {
	return &JobHandler{pool: pool}
}

type jobRow struct {
	ID            string  `json:"id"`
	JobType       string  `json:"job_type"`
	Status        string  `json:"status"`
	RetryCount    int     `json:"retry_count"`
	ErrorLog      *string `json:"error_log,omitempty"`
	CeleryTaskID  *string `json:"celery_task_id,omitempty"`
	CreatedAt     string  `json:"created_at"`
	UpdatedAt     string  `json:"updated_at"`
}

func (h *JobHandler) ListByEvent(w http.ResponseWriter, r *http.Request) {
	eventID := chi.URLParam(r, "eventID")

	rows, err := h.pool.Query(r.Context(), `
		SELECT id::text, job_type::text, status::text, retry_count,
		       error_log, celery_task_id,
		       created_at::text, updated_at::text
		FROM processing_jobs
		WHERE blast_event_id = $1::uuid
		ORDER BY created_at DESC
	`, eventID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}
	defer rows.Close()

	jobs := []jobRow{}
	for rows.Next() {
		var j jobRow
		if err := rows.Scan(&j.ID, &j.JobType, &j.Status, &j.RetryCount,
			&j.ErrorLog, &j.CeleryTaskID, &j.CreatedAt, &j.UpdatedAt); err != nil {
			http.Error(w, "internal error", http.StatusInternalServerError)
			return
		}
		jobs = append(jobs, j)
	}
	if err := rows.Err(); err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	writeJSON(w, http.StatusOK, jobs)
}
