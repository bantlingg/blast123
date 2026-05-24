import math


def px_to_mm(masks: list[dict], calib: dict, img_w: int, img_h: int) -> list[float]:
    """
    Convert mask areas (pixels) to equivalent fragment diameters (mm).

    For stereo_disparity method:
      depth_mm ≈ focal_length_px * stereo_baseline_mm / disparity_px

    Since we don't have a live disparity map here, we approximate depth from
    the camera's known working distance (encoded as stereo_baseline / 2 heuristic)
    and use the pinhole camera model to convert pixel size to mm.

    Real implementation should receive the full disparity map from the stereo pair.
    """
    method = calib["calibration_method"]
    sizes_mm = []

    for mask in masks:
        area_px = mask["area_px"]
        equiv_diameter_px = 2.0 * math.sqrt(area_px / math.pi)

        if method == "stereo_disparity":
            focal = calib["focal_length_px"]
            baseline = calib["stereo_baseline_mm"]
            # approximate: assume median disparity ≈ baseline * focal / 1500 mm depth
            assumed_depth_mm = 1500.0
            mm_per_px = assumed_depth_mm / focal
            size_mm = equiv_diameter_px * mm_per_px
        elif method == "scale_bar":
            # scale_bar calibration stores px_per_mm in distortion_coeffs[0]
            px_per_mm = calib.get("distortion_coeffs", [1.0])[0] or 1.0
            size_mm = equiv_diameter_px / px_per_mm
        else:
            # empirical: use a fixed coefficient stored as stereo_baseline_mm
            coeff = calib["stereo_baseline_mm"]
            size_mm = equiv_diameter_px * coeff

        sizes_mm.append(round(size_mm, 2))

    return sizes_mm
