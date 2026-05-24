-- +goose Up
CREATE TABLE calibration_profiles (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_site_id       UUID NOT NULL REFERENCES blast_sites(id) ON DELETE CASCADE,
    stereo_baseline_mm  FLOAT NOT NULL,
    focal_length_px     FLOAT NOT NULL,
    distortion_coeffs   JSONB NOT NULL DEFAULT '[]',
    calibration_date    DATE NOT NULL,
    calibration_method  TEXT NOT NULL CHECK (calibration_method IN ('stereo_disparity', 'scale_bar', 'empirical')),
    uncertainty_percent FLOAT NOT NULL,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_calibration_blast_site ON calibration_profiles(blast_site_id);

-- +goose Down
DROP TABLE calibration_profiles;
