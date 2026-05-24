import sys, math
sys.path.insert(0, 'workers')

from app.services.disparity import px_to_mm

print("=== Testing Disparity / px_to_mm Service ===")

# Test stereo_disparity method
calib_stereo = {
    "calibration_method": "stereo_disparity",
    "focal_length_px": 1000.0,
    "stereo_baseline_mm": 200.0,
    "distortion_coeffs": [],
    "uncertainty_percent": 5.0,
}
masks = [{"area_px": 10000.0}, {"area_px": 40000.0}, {"area_px": 1000.0}]
sizes = px_to_mm(masks, calib_stereo, 1920, 1080)
print(f"stereo_disparity: {sizes}")
assert all(s > 0 for s in sizes), "All sizes must be positive"

# Verify larger mask -> larger size
assert sizes[0] < sizes[1], "Larger mask area must give larger size"

# Test scale_bar method
calib_scale = {
    "calibration_method": "scale_bar",
    "focal_length_px": 1000.0,
    "stereo_baseline_mm": 200.0,
    "distortion_coeffs": [5.0],  # 5 px per mm
    "uncertainty_percent": 3.0,
}
sizes_scale = px_to_mm(masks, calib_scale, 1920, 1080)
print(f"scale_bar:        {sizes_scale}")
# equiv_diameter for area=10000 = 2*sqrt(10000/pi) = ~112.8px / 5px_per_mm = ~22.6mm
expected = round(2.0 * math.sqrt(10000 / math.pi) / 5.0, 2)
assert abs(sizes_scale[0] - expected) < 0.1, f"Expected ~{expected}, got {sizes_scale[0]}"

# Test empirical method
calib_empirical = {
    "calibration_method": "empirical",
    "focal_length_px": 1000.0,
    "stereo_baseline_mm": 0.05,  # 0.05 mm/px coefficient
    "distortion_coeffs": [],
    "uncertainty_percent": 10.0,
}
sizes_empirical = px_to_mm(masks, calib_empirical, 1920, 1080)
print(f"empirical:        {sizes_empirical}")
assert all(s > 0 for s in sizes_empirical)

# Empty masks
empty = px_to_mm([], calib_stereo, 1920, 1080)
assert empty == [], "Empty masks returns empty list"

print("\nAll assertions passed!")
print("=== Disparity Service OK ===")
