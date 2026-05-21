-- +goose Up
CREATE TYPE job_type AS ENUM ('OCR', 'SEGMENTATION');
CREATE TYPE job_status AS ENUM ('PENDING', 'RUNNING', 'COMPLETED', 'FAILED', 'NEEDS_REVIEW');

CREATE TABLE processing_jobs (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_event_id  UUID NOT NULL REFERENCES blast_events(id),
    media_asset_id  UUID REFERENCES media_assets(id),
    job_type        job_type NOT NULL,
    status          job_status NOT NULL DEFAULT 'PENDING',
    retry_count     INT NOT NULL DEFAULT 0,
    error_log       TEXT,
    celery_task_id  TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_jobs_blast_event ON processing_jobs(blast_event_id);
CREATE INDEX idx_jobs_status ON processing_jobs(status);
CREATE INDEX idx_jobs_updated_at ON processing_jobs(updated_at);

-- +goose Down
DROP TABLE processing_jobs;
DROP TYPE job_status;
DROP TYPE job_type;
