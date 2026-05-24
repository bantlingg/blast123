-- +goose Up
CREATE TABLE blast_sites (
    id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    mine_id    UUID NOT NULL REFERENCES mines(id) ON DELETE CASCADE,
    name       TEXT NOT NULL,
    location   GEOMETRY(Point, 4326),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_blast_sites_mine ON blast_sites(mine_id);
CREATE INDEX idx_blast_sites_location ON blast_sites USING GIST(location);

-- +goose Down
DROP TABLE blast_sites;
