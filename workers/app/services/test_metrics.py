import math
import pytest
from .metrics import calculate_fragment_metrics


def _masks_from_sizes(sizes_mm, calib_mm_per_px=1.0):
    """Build dummy mask dicts from known mm sizes (area = pi*(d/2)^2 px)."""
    masks = []
    for s in sizes_mm:
        equiv_diam_px = s / calib_mm_per_px
        area_px = math.pi * (equiv_diam_px / 2) ** 2
        masks.append({"area_px": area_px})
    return masks


def test_percentiles_known_data():
    # Ten fragments with known sizes: P20=20, P50=50, P80=80 (approximately)
    sizes = [10.0, 20.0, 30.0, 40.0, 50.0, 60.0, 70.0, 80.0, 90.0, 100.0]
    masks = _masks_from_sizes(sizes)
    img_w, img_h = 1000, 1000

    result = calculate_fragment_metrics(sizes, masks, img_w, img_h)

    assert result["p20_mm"] == pytest.approx(27.8, abs=1.0), result["p20_mm"]
    assert result["p50_mm"] == pytest.approx(55.0, abs=1.0), result["p50_mm"]
    assert result["p80_mm"] == pytest.approx(82.0, abs=1.0), result["p80_mm"]


def test_percentiles_exact_quartiles():
    # 5 fragments: known P20 / P50 / P80
    sizes = [100.0, 200.0, 300.0, 400.0, 500.0]
    masks = _masks_from_sizes(sizes)

    result = calculate_fragment_metrics(sizes, masks, 500, 500)

    assert result["p20_mm"] == pytest.approx(180.0, abs=2.0)
    assert result["p50_mm"] == pytest.approx(300.0, abs=2.0)
    assert result["p80_mm"] == pytest.approx(420.0, abs=2.0)


def test_empty_sizes_returns_zeros():
    result = calculate_fragment_metrics([], [], 1000, 1000)
    assert result["p20_mm"] == 0.0
    assert result["p50_mm"] == 0.0
    assert result["p80_mm"] == 0.0
    assert result["rosin_rammler_params"] is None


def test_occluded_fraction_capped_at_one():
    # masks that cover > 100% should be capped
    sizes = [100.0]
    masks = [{"area_px": 2_000_000}]  # larger than image
    result = calculate_fragment_metrics(sizes, masks, 1000, 1000)
    assert result["occluded_fraction"] == 1.0


def test_rosin_rammler_fit():
    # Synthetic log-normal data — Rosin-Rammler should fit (params not None)
    import numpy as np
    rng = np.random.default_rng(42)
    sizes = rng.lognormal(mean=4.0, sigma=0.5, size=50).tolist()
    masks = _masks_from_sizes(sizes)

    result = calculate_fragment_metrics(sizes, masks, 1000, 1000)

    assert result["rosin_rammler_params"] is not None, "Expected fit to succeed"
    assert result["rosin_rammler_params"]["d_prime"] > 0
    assert result["rosin_rammler_params"]["n"] > 0
