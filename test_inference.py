import sys
import time
import numpy as np
from PIL import Image
from ultralytics import YOLO

print("=== ML Inference Test ===")
print(f"Model: ml-service/yolo11n-seg.pt")

model = YOLO('ml-service/yolo11n-seg.pt')

img = Image.open('ml-service/rock.jpg').convert('RGB')
img_arr = np.array(img)
print(f"Image: {img.size[0]}x{img.size[1]} px")

# Warmup
model(img_arr, verbose=False)

# Timed run
t0 = time.perf_counter()
results = model(img_arr, verbose=False)
elapsed_ms = (time.perf_counter() - t0) * 1000

r = results[0]
masks_count = len(r.masks.xy) if r.masks is not None else 0
boxes_count = len(r.boxes) if r.boxes is not None else 0

print(f"Detected objects: {masks_count} masks, {boxes_count} boxes")
print(f"Inference time: {elapsed_ms:.1f}ms")

if r.boxes is not None and len(r.boxes) > 0:
    confs = r.boxes.conf.cpu().numpy()
    print(f"Confidence: min={confs.min():.3f}, max={confs.max():.3f}, mean={confs.mean():.3f}")
    classes = r.boxes.cls.cpu().numpy().astype(int)
    class_names = [model.names[c] for c in classes]
    from collections import Counter
    print(f"Classes detected: {dict(Counter(class_names))}")

if r.masks is not None and len(r.masks.xy) > 0:
    polygons = r.masks.xy
    boxes = r.boxes.xyxy.cpu().numpy()
    confs = r.boxes.conf.cpu().numpy()
    print(f"\nSample masks (first 3):")
    for i, (poly, box, conf) in enumerate(zip(polygons[:3], boxes[:3], confs[:3])):
        x1, y1, x2, y2 = box
        area_px = abs(x2-x1) * abs(y2-y1)
        print(f"  mask[{i}]: {len(poly)} polygon pts, bbox=[{x1:.0f},{y1:.0f},{x2:.0f},{y2:.0f}], area={area_px:.0f}px², conf={conf:.3f}")

print("\n=== ML inference OK ===")
