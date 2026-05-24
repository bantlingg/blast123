import math
import numpy as np
from scipy.optimize import curve_fit


def _rosin_rammler(x, d_prime, n):
    """Cumulative passing: R(x) = 100 * (1 - exp(-(x/d_prime)^n))"""
    return 100.0 * (1.0 - np.exp(-((x / d_prime) ** n)))


def calculate_fragment_metrics(
    sizes_mm: list[float],
    masks: list[dict],
    img_w: int,
    img_h: int,
) -> dict:
    if not sizes_mm:
        return {
            "p20_mm": 0.0, "p50_mm": 0.0, "p80_mm": 0.0,
            "rosin_rammler_params": None, "occluded_fraction": 0.0,
        }

    arr = np.array(sizes_mm)
    p20 = float(np.percentile(arr, 20))
    p50 = float(np.percentile(arr, 50))
    p80 = float(np.percentile(arr, 80))

    rr_params = _fit_rosin_rammler(arr)

    # occluded_fraction: ratio of image area covered by masks
    total_mask_area = sum(m["area_px"] for m in masks)
    image_area = img_w * img_h
    occluded_fraction = round(min(total_mask_area / image_area, 1.0), 4) if image_area > 0 else 0.0

    return {
        "p20_mm": round(p20, 2),
        "p50_mm": round(p50, 2),
        "p80_mm": round(p80, 2),
        "rosin_rammler_params": rr_params,
        "occluded_fraction": occluded_fraction,
    }


def _fit_rosin_rammler(sizes: np.ndarray) -> dict | None:
    if len(sizes) < 4:
        return None
    try:
        x_data = np.sort(sizes)
        # empirical CDF as y
        y_data = np.linspace(0, 100, len(x_data))
        popt, _ = curve_fit(
            _rosin_rammler, x_data, y_data,
            p0=[float(np.median(sizes)), 1.2],
            bounds=([0.01, 0.1], [10000, 10]),
            maxfev=2000,
        )
        return {"d_prime": round(float(popt[0]), 3), "n": round(float(popt[1]), 3)}
    except Exception:
        return None
