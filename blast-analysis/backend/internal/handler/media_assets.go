package handler

import (
	"encoding/json"
	"fmt"
	"net/http"
	"time"

	"blast-analysis/backend/internal/auth"
	"blast-analysis/backend/internal/queue"
	"blast-analysis/backend/internal/storage"

	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type MediaAssetHandler struct {
	pool    *pgxpool.Pool
	storage *storage.Client
	queue   *queue.Queue
}

func NewMediaAssetHandler(pool *pgxpool.Pool, s *storage.Client, q *queue.Queue) *MediaAssetHandler {
	return &MediaAssetHandler{pool: pool, storage: s, queue: q}
}

type initUploadRequest struct {
	AssetType string `json:"asset_type"`
	MimeType  string `json:"mime_type"`
	FileSize  int64  `json:"file_size_bytes"`
}

type initUploadResponse struct {
	AssetID    string `json:"asset_id"`
	UploadURL  string `json:"upload_url"`
	ObjectKey  string `json:"object_key"`
}

func (h *MediaAssetHandler) InitUpload(w http.ResponseWriter, r *http.Request) {
	claims := auth.ClaimsFromContext(r.Context())
	eventID := chi.URLParam(r, "eventID")

	var req initUploadRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "invalid request", http.StatusBadRequest)
		return
	}
	if req.AssetType == "" {
		req.AssetType = "stereo_image"
	}

	objectKey := fmt.Sprintf("%s/%d", eventID, time.Now().UnixNano())

	// generate presigned URL before inserting DB record to avoid orphaned rows
	uploadURL, err := h.storage.UploadPresignedURL(r.Context(), "media-assets", objectKey)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	var assetID string
	err = h.pool.QueryRow(r.Context(), `
		INSERT INTO media_assets (blast_event_id, uploaded_by, minio_path, asset_type, file_size_bytes, mime_type)
		VALUES ($1, $2, $3, $4, $5, $6)
		RETURNING id::text
	`, eventID, claims.UserID, "media-assets/"+objectKey, req.AssetType, req.FileSize, req.MimeType).Scan(&assetID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	writeJSON(w, http.StatusCreated, initUploadResponse{
		AssetID:   assetID,
		UploadURL: uploadURL,
		ObjectKey: objectKey,
	})
}

func (h *MediaAssetHandler) ConfirmUpload(w http.ResponseWriter, r *http.Request) {
	eventID := chi.URLParam(r, "eventID")
	assetID := chi.URLParam(r, "assetID")

	// create SEGMENTATION job
	var jobID string
	err := h.pool.QueryRow(r.Context(), `
		INSERT INTO processing_jobs (blast_event_id, media_asset_id, job_type, status)
		VALUES ($1, $2, 'SEGMENTATION', 'PENDING')
		RETURNING id::text
	`, eventID, assetID).Scan(&jobID)
	if err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	if err := h.queue.EnqueueSegmentation(r.Context(), jobID, assetID); err != nil {
		http.Error(w, "internal error", http.StatusInternalServerError)
		return
	}

	writeJSON(w, http.StatusOK, map[string]string{"job_id": jobID, "status": "PENDING"})
}
