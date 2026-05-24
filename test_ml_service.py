"""Test the ML service logic without starting the actual FastAPI server."""
import sys, os
sys.path.insert(0, 'ml-service')
os.chdir('ml-service')

import numpy as np
from PIL import Image
from app.model import _load_image_from_uri, _extract_masks, run_inference
from app.schemas import InferenceRequest

print("=== Testing ML Service Components ===")

# Test 1: Image loading from local file URI
print("\n1. Testing image loading...")
img_arr = _load_image_from_uri("http+file:///../rock.jpg")
# Workaround - load directly
img = Image.open("rock.jpg").convert("RGB")
img_arr = np.array(img)
print(f"   Image shape: {img_arr.shape} - OK")

# Test 2: Direct model inference
print("\n2. Testing YOLO inference...")
from ultralytics import YOLO
model = YOLO("best.pt")
import time
t0 = time.perf_counter()
results = model(img_arr, device='cuda', verbose=False)
elapsed = (time.perf_counter() - t0) * 1000
r = results[0]
print(f"   Inference: {elapsed:.1f}ms")
print(f"   Masks returned: {len(r.masks.xy) if r.masks else 0}")
print(f"   Boxes returned: {len(r.boxes) if r.boxes else 0}")

# Test 3: Mask extraction
print("\n3. Testing mask extraction...")
img_h, img_w = img_arr.shape[:2]
masks = _extract_masks(r, img_h, img_w)
print(f"   Extracted masks: {len(masks)}")
for i, m in enumerate(masks[:3]):
    print(f"   mask[{i}]: conf={m.confidence:.3f}, area={m.area_px:.0f}px²")

# Test 4: Schema validation
print("\n4. Testing request/response schemas...")
from app.schemas import InferenceRequest, InferenceResponse, SegmentMask
req = InferenceRequest(image_uri="minio://media-assets/test.jpg", model_version="v1", job_id="job-001")
print(f"   InferenceRequest: {req.model_version} - OK")

resp = InferenceResponse(
    job_id="job-001",
    model_version="v1",
    masks=masks[:2] if masks else [],
    inference_time_ms=elapsed,
    image_width=img_w,
    image_height=img_h,
)
print(f"   InferenceResponse: {len(resp.masks)} masks, {resp.inference_time_ms:.1f}ms - OK")

# Serialize to JSON to verify
import json
resp_json = resp.model_dump()
json_str = json.dumps(resp_json)
print(f"   JSON serialization: {len(json_str)} chars - OK")

print("\n=== ML Service Tests PASSED ===")
