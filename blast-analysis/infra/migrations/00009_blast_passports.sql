-- +goose Up
CREATE TABLE blast_passports (
    id               UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_event_id   UUID NOT NULL REFERENCES blast_events(id) ON DELETE CASCADE,
    minio_path       TEXT,
    target_p80_mm    FLOAT,
    extracted_fields JSONB,
    ocr_confidence   FLOAT CHECK (ocr_confidence BETWEEN 0 AND 1),
    status           TEXT NOT NULL DEFAULT 'PENDING'
                     CHECK (status IN ('PENDING', 'EXTRACTED', 'NEEDS_REVIEW', 'MANUAL')),
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX idx_blast_passports_event_unique ON blast_passports(blast_event_id);
CREATE INDEX idx_blast_passports_event ON blast_passports(blast_event_id);

-- +goose Down
DROP TABLE blast_passports;
