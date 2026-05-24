-- +goose Up
CREATE TABLE blast_site_members (
    blast_site_id UUID REFERENCES blast_sites(id) ON DELETE CASCADE,
    user_id       UUID REFERENCES users(id) ON DELETE CASCADE,
    PRIMARY KEY (blast_site_id, user_id)
);

-- +goose Down
DROP TABLE blast_site_members;
