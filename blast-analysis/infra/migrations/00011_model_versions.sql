-- +goose Up
CREATE TABLE model_versions (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    version             TEXT NOT NULL UNIQUE,
    deploy_date         DATE NOT NULL,
    map_score           FLOAT,
    dataset_description TEXT,
    artifact_path       TEXT NOT NULL,
    is_active           BOOLEAN NOT NULL DEFAULT FALSE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- +goose Down
DROP TABLE model_versions;
