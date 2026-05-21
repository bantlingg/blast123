import math
import pytest
from .disparity import px_to_mm


def _mask(area_px: float) -> dict:
    return {"area_px": area_px}


def _equiv_diameter_px(area_px: float) -> float:
    return 2.0 * math.sqrt(area_px / math.pi)


def test_scale_bar_conversion():
    """scale_bar method: size_mm = equiv_diameter_px / px_per_mm."""
    px_per_mm = 5.0
    area_px = 100.0
    expected = _equiv_diameter_px(area_px) / px_per_mm

    calib = {
        "calibration_method": "scale_bar",
        "distortion_coeffs": [px_per_mm],
        "stereo_baseline_mm": 0.0,
        "focal_length_px": 0.0,
    }
    sizes = px_to_mm([_mask(area_px)], calib, 1000, 1000)

    assert len(sizes) == 1
    assert sizes[0] == pytest.approx(expected, abs=0.01)


def test_stereo_disparity_conversion():
    """stereo_disparity: mm_per_px = assumed_depth_mm / focal_length_px."""
    focal_px = 500.0
    baseline_mm = 100.0
    assumed_depth_mm = 1500.0
    area_px = 400.0

    equiv_diam_px = _equiv_diameter_px(area_px)
    mm_per_px = assumed_depth_mm / focal_px
    expected = equiv_diam_px * mm_per_px

    calib = {
        "calibration_method": "stereo_disparity",
        "focal_length_px": focal_px,
        "stereo_baseline_mm": baseline_mm,
    }
    sizes = px_to_mm([_mask(area_px)], calib, 1000, 1000)

    assert len(sizes) == 1
    assert sizes[0] == pytest.approx(expected, abs=0.01)


def test_empirical_conversion():
    """empirical: size_mm = equiv_diameter_px * stereo_baseline_mm (used as coeff)."""
    coeff = 0.25
    area_px = 200.0
    expected = _equiv_diameter_px(area_px) * coeff

    calib = {
        "calibration_method": "empirical",
        "stereo_baseline_mm": coeff,
        "focal_length_px": 0.0,
    }
    sizes = px_to_mm([_mask(area_px)], calib, 1000, 1000)

    assert len(sizes) == 1
    assert sizes[0] == pytest.approx(expected, abs=0.01)


def test_multiple_masks():
    """Multiple masks yield one result each."""
    calib = {
        "calibration_method": "scale_bar",
        "distortion_coeffs": [2.0],
        "stereo_baseline_mm": 0.0,
        "focal_length_px": 0.0,
    }
    masks = [_mask(100.0), _mask(400.0), _mask(900.0)]
    sizes = px_to_mm(masks, calib, 1000, 1000)

    assert len(sizes) == 3
    for s in sizes:
        assert s > 0


def test_empty_masks():
    calib = {"calibration_method": "scale_bar", "distortion_coeffs": [1.0]}
    assert px_to_mm([], calib, 1000, 1000) == []
