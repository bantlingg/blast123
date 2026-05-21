-- +goose Up
CREATE TABLE media_assets (
    id               UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_event_id   UUID NOT NULL REFERENCES blast_events(id) ON DELETE CASCADE,
    uploaded_by      UUID NOT NULL REFERENCES users(id),
    minio_path       TEXT NOT NULL,
    asset_type       TEXT NOT NULL DEFAULT 'stereo_image',
    file_size_bytes  BIGINT,
    mime_type        TEXT,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_media_assets_event ON media_assets(blast_event_id);

-- +goose Down
DROP TABLE media_assets;
