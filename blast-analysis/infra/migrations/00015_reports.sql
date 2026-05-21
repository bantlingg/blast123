-- +goose Up
CREATE TABLE reports (
    id                   UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_event_id       UUID NOT NULL REFERENCES blast_events(id),
    fragment_metrics_id  UUID NOT NULL REFERENCES fragment_metrics(id),
    format               TEXT NOT NULL CHECK (format IN ('PDF', 'XLSX', 'CSV')),
    minio_path           TEXT NOT NULL,
    generated_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (blast_event_id, format)
);

CREATE INDEX idx_reports_event ON reports(blast_event_id);

-- +goose Down
DROP TABLE reports;
