-- +goose Up
CREATE TABLE segmentation_results (
    id                UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    processing_job_id UUID NOT NULL REFERENCES processing_jobs(id),
    media_asset_id    UUID NOT NULL REFERENCES media_assets(id),
    model_version_id  UUID NOT NULL REFERENCES model_versions(id),
    masks_path        TEXT NOT NULL,
    overlay_path      TEXT,
    fragment_count    INT,
    avg_confidence    FLOAT,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_seg_results_job ON segmentation_results(processing_job_id);
CREATE INDEX idx_seg_results_asset ON segmentation_results(media_asset_id);

-- +goose Down
DROP TABLE segmentation_results;
