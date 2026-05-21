-- +goose Up
CREATE TABLE mines (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    organization_id UUID NOT NULL REFERENCES organizations(id) ON DELETE CASCADE,
    name            TEXT NOT NULL,
    location        GEOMETRY(Point, 4326),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_mines_organization ON mines(organization_id);
CREATE INDEX idx_mines_location ON mines USING GIST(location);

-- +goose Down
DROP TABLE mines;
