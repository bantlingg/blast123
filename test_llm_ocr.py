import sys
sys.path.insert(0, 'workers')

from app.services.llm_ocr import _parse_response

print("=== Testing LLM OCR Response Parser ===")

# Test 1: Perfect response (all 8 fields filled)
full_json = '{"target_p80_mm": 150.0, "hole_diameter_mm": 115.0, "hole_depth_m": 8.5, "burden_m": 3.2, "spacing_m": 3.5, "specific_charge_kg_m3": 0.45, "explosive_type": "ANFO", "date": "2026-05-23"}'
fields, conf = _parse_response(full_json)
print(f"Full response:    conf={conf}, fields={list(fields.keys())[:3]}...")
assert conf == 1.0, f"Expected 1.0, got {conf}"
assert fields['target_p80_mm'] == 150.0

# Test 2: Partial (3/8 fields) -> conf=0.375 -> NEEDS_REVIEW (< 0.7)
partial = '{"target_p80_mm": 120.0, "hole_diameter_mm": 100.0, "hole_depth_m": null, "burden_m": null, "spacing_m": null, "specific_charge_kg_m3": null, "explosive_type": "Dynamon", "date": null}'
fields2, conf2 = _parse_response(partial)
print(f"Partial response: conf={conf2}")
assert 0.3 <= conf2 <= 0.5

# Test 3: No JSON -> confidence 0.0 -> NEEDS_REVIEW
fields3, conf3 = _parse_response("Sorry, I could not extract the data.")
print(f"Bad response:     conf={conf3}")
assert conf3 == 0.0

# Test 4: JSON embedded in prose
prose = 'Based on the document, I found: {"target_p80_mm": 200.0, "hole_diameter_mm": 102.0, "hole_depth_m": 10.0, "burden_m": 4.0, "spacing_m": 4.5, "specific_charge_kg_m3": 0.38, "explosive_type": "Emulsion", "date": "2026-04-15"} These are the key values.'
fields4, conf4 = _parse_response(prose)
print(f"Prose response:   conf={conf4}")
assert conf4 == 1.0, f"Should extract JSON from prose, got conf={conf4}"

# Verify NEEDS_REVIEW threshold
print(f"\nNEEDS_REVIEW threshold check:")
print(f"  conf=0.0  -> {'NEEDS_REVIEW' if conf3 < 0.7 else 'COMPLETED'}")
print(f"  conf={conf2} -> {'NEEDS_REVIEW' if conf2 < 0.7 else 'COMPLETED'}")
print(f"  conf=1.0  -> {'NEEDS_REVIEW' if conf < 0.7 else 'COMPLETED'}")

print("\nAll OCR parsing tests passed!")
print("=== LLM OCR Service OK ===")
