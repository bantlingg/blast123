import io
import threading
import time
from pathlib import Path

import numpy as np
from minio import Minio
from PIL import Image

from .config import settings
from .schemas import InferenceResponse, SegmentMask

_minio = Minio(
    settings.minio_endpoint,
    access_key=settings.minio_access_key,
    secret_key=settings.minio_secret_key,
    secure=settings.minio_use_ssl,
)

_models: dict = {}
_models_lock = threading.Lock()


def _get_model(model_version: str):
    if model_version in _models:
        return _models[model_version]

    with _models_lock:
        if model_version in _models:
            return _models[model_version]

        from ultralytics import YOLO

        versioned = Path(settings.models_dir) / f"{model_version}.pt"
        path = str(versioned) if versioned.exists() else settings.model_path
        model = YOLO(path)
        _models[model_version] = model
        return model


def _load_image_from_uri(image_uri: str) -> np.ndarray:
    """Supports minio://bucket/key and http(s) URIs."""
    if image_uri.startswith("minio://"):
        parts = image_uri[len("minio://"):].split("/", 1)
        bucket, key = parts[0], parts[1]
        response = _minio.get_object(bucket, key)
        try:
            data = response.read()
        finally:
            response.close()
            response.release_conn()
    else:
        import urllib.request
        with urllib.request.urlopen(image_uri) as resp:
            data = resp.read()

    img = Image.open(io.BytesIO(data)).convert("RGB")
    return np.array(img)


def _extract_masks(result, img_h: int, img_w: int) -> list[SegmentMask]:
    masks: list[SegmentMask] = []

    if result.masks is None or result.boxes is None:
        return masks

    confs = result.boxes.conf.cpu().numpy()
    boxes = result.boxes.xyxy.cpu().numpy()
    polygons = result.masks.xy  # list of ndarray, already in original image coords

    for polygon_pts, conf, box in zip(polygons, confs, boxes):
        if len(polygon_pts) < 3:
            continue
        x1, y1, x2, y2 = float(box[0]), float(box[1]), float(box[2]), float(box[3])
        masks.append(SegmentMask(
            polygon=polygon_pts.tolist(),
            bbox=[x1, y1, x2, y2],
            confidence=float(conf),
            area_px=abs(x2 - x1) * abs(y2 - y1),
        ))

    return masks


def run_inference(image_uri: str, model_version: str, job_id: str | None) -> InferenceResponse:
    img_array = _load_image_from_uri(image_uri)
    img_h, img_w = img_array.shape[:2]

    model = _get_model(model_version)

    t0 = time.perf_counter()
    results = model(img_array, verbose=False)
    elapsed_ms = (time.perf_counter() - t0) * 1000

    masks = _extract_masks(results[0], img_h, img_w)

    return InferenceResponse(
        job_id=job_id,
        model_version=model_version,
        masks=masks,
        inference_time_ms=round(elapsed_ms, 2),
        image_width=img_w,
        image_height=img_h,
    )


def active_model_versions() -> list[str]:
    return list(_models.keys())
