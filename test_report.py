import sys
sys.path.insert(0, 'workers')

from app.services.report import generate_pdf, generate_csv

print("=== Testing Report Generation Service ===")

blast_event = {"id": "test-event-001", "blast_date": "2026-05-23T10:00:00"}
metrics = {
    "p20_mm": 15.5, "p50_mm": 28.3, "p80_mm": 42.1,
    "rosin_rammler_params": {"d_prime": 32.4, "n": 2.1},
    "occluded_fraction": 0.72,
}
masks = [
    {"area_px": 5000.0, "confidence": 0.91, "bbox": [100, 50, 200, 150]},
    {"area_px": 12000.0, "confidence": 0.85, "bbox": [250, 100, 400, 250]},
    {"area_px": 3200.0, "confidence": 0.78, "bbox": [450, 80, 530, 160]},
]
sizes_mm = [22.5, 39.1, 18.0]
recommendations = [{"message": "P80 actual (42.1mm) exceeds target (35mm). Consider adjusting blast pattern."}]

# Test PDF generation
pdf_bytes = generate_pdf(blast_event, metrics, passport=None, target_p80=35.0, recommendations=recommendations)
assert len(pdf_bytes) > 500, f"PDF too small: {len(pdf_bytes)} bytes"
assert pdf_bytes[:4] == b'%PDF', f"Not a valid PDF (got {pdf_bytes[:4]})"
print(f"PDF generated: {len(pdf_bytes):,} bytes - OK")

# Test CSV generation
csv_bytes = generate_csv(masks, sizes_mm)
lines = csv_bytes.decode('utf-8').strip().split('\n')
assert len(lines) == 4, f"Expected 4 CSV lines (header + 3 rows), got {len(lines)}"
assert 'fragment_id' in lines[0], "CSV header missing"
assert '22.5' in lines[1], "CSV row 1 data missing"
print(f"CSV generated: {len(csv_bytes)} bytes, {len(lines)} lines - OK")

# Edge case: empty fragments
empty_csv = generate_csv([], [])
empty_lines = empty_csv.decode('utf-8').strip().split('\n')
assert len(empty_lines) == 1, "Empty CSV should have only header"

empty_pdf = generate_pdf({}, {"p20_mm": 0, "p50_mm": 0, "p80_mm": 0, "rosin_rammler_params": None, "occluded_fraction": 0}, None, None, [])
assert empty_pdf[:4] == b'%PDF', "Empty event PDF still valid"

print("\nAll assertions passed!")
print("=== Report Service OK ===")
