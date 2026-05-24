import sys
sys.path.insert(0, 'workers')

from app.services.metrics import calculate_fragment_metrics

print("=== Testing Fragment Metrics Service ===")

# Simulate 50 rock fragments of known sizes (mm)
import numpy as np
np.random.seed(42)
sizes = np.random.lognormal(mean=3.5, sigma=0.5, size=50).tolist()  # ~20-300mm range
masks = [{"area_px": s * 100} for s in sizes]

result = calculate_fragment_metrics(sizes, masks, img_w=1920, img_h=1080)

print(f"Fragment count:       {len(sizes)}")
print(f"P20:                  {result['p20_mm']} mm")
print(f"P50 (median):         {result['p50_mm']} mm")
print(f"P80:                  {result['p80_mm']} mm")
print(f"Rosin-Rammler params: {result['rosin_rammler_params']}")
print(f"Occluded fraction:    {result['occluded_fraction']}")

# Verify invariants
assert result['p20_mm'] <= result['p50_mm'] <= result['p80_mm'], "P percentiles must be monotonic"
assert result['rosin_rammler_params'] is not None, "Rosin-Rammler fit should succeed with 50 points"
assert 0 <= result['occluded_fraction'] <= 1, "Occluded fraction must be in [0,1]"

# Edge cases
empty = calculate_fragment_metrics([], [], 1920, 1080)
assert empty['p80_mm'] == 0.0, "Empty input should return zeros"

small = calculate_fragment_metrics([10.0, 20.0], [{"area_px": 100}, {"area_px": 200}], 100, 100)
assert small['rosin_rammler_params'] is None, "< 4 points -> no Rosin-Rammler fit"

print("\nAll assertions passed!")
print("=== Metrics Service OK ===")
