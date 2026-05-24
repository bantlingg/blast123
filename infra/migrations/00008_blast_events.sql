-- +goose Up
CREATE TABLE blast_events (
    id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_site_id UUID NOT NULL REFERENCES blast_sites(id),
    created_by    UUID NOT NULL REFERENCES users(id),
    blast_date    TIMESTAMPTZ,
    status        TEXT NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT', 'ACTIVE', 'COMPLETED')),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_blast_events_blast_site ON blast_events(blast_site_id);
CREATE INDEX idx_blast_events_created_by ON blast_events(created_by);

-- +goose Down
DROP TABLE blast_events;
