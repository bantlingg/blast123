-- +goose Up
CREATE TABLE fragment_metrics (
    id                      UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_event_id          UUID NOT NULL REFERENCES blast_events(id),
    segmentation_result_id  UUID NOT NULL REFERENCES segmentation_results(id),
    calibration_profile_id  UUID NOT NULL REFERENCES calibration_profiles(id),
    model_version_id        UUID NOT NULL REFERENCES model_versions(id),
    p20_mm                  FLOAT NOT NULL,
    p50_mm                  FLOAT NOT NULL,
    p80_mm                  FLOAT NOT NULL,
    rosin_rammler_params    JSONB,
    calibration_method      TEXT NOT NULL,
    uncertainty_percent     FLOAT NOT NULL,
    occluded_fraction       FLOAT,
    recommendations         JSONB,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (blast_event_id, segmentation_result_id)
);

CREATE INDEX idx_fragment_metrics_event ON fragment_metrics(blast_event_id);

-- +goose Down
DROP TABLE fragment_metrics;
