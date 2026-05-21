import io
import time
from pathlib import Path

import cv2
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

# Lazy-loaded ONNX session; keyed by model_version string.
_sessions: dict = {}


def _get_session(model_version: str):
    if model_version in _sessions:
        return _sessions[model_version]

    import onnxruntime as ort

    object_key = f"{model_version}/model.onnx"
    response = _minio.get_object(settings.model_bucket, object_key)
    model_bytes = response.read()
    response.close()

    providers = ["CUDAExecutionProvider", "CPUExecutionProvider"] if settings.device == "cuda" else ["CPUExecutionProvider"]
    session = ort.InferenceSession(model_bytes, providers=providers)
    _sessions[model_version] = session
    return session


def _load_image_from_uri(image_uri: str) -> np.ndarray:
    """Supports minio://bucket/key and http(s) URIs."""
    if image_uri.startswith("minio://"):
        parts = image_uri[len("minio://"):].split("/", 1)
        bucket, key = parts[0], parts[1]
        response = _minio.get_object(bucket, key)
        data = response.read()
        response.close()
    else:
        import urllib.request
        with urllib.request.urlopen(image_uri) as resp:
            data = resp.read()

    img = Image.open(io.BytesIO(data)).convert("RGB")
    return np.array(img)


def _extract_masks(raw_output, img_h: int, img_w: int, conf_threshold: float = 0.5) -> list[SegmentMask]:
    """
    Decode ONNX YOLOv8-seg output into polygon masks.
    YOLOv8-seg returns two heads: detection boxes and proto masks.
    This is a simplified decoder; adjust to your specific export shape.
    """
    masks: list[SegmentMask] = []

    # raw_output[0]: boxes+scores  shape [1, num_classes+4+mask_dim, num_det]
    # raw_output[1]: proto masks   shape [1, mask_dim, H/4, W/4]
    if len(raw_output) < 2:
        return masks

    preds = raw_output[0][0].T  # [num_det, ...]
    for pred in preds:
        confidence = float(pred[4])
        if confidence < conf_threshold:
            continue

        # YOLOv8 ONNX outputs coordinates in 640x640 space; scale back to original
        x1, y1, x2, y2 = (
            float(pred[0]) * img_w / 640.0,
            float(pred[1]) * img_h / 640.0,
            float(pred[2]) * img_w / 640.0,
            float(pred[3]) * img_h / 640.0,
        )

        # Binary mask from proto — simplified: use bbox as polygon for now
        polygon = [
            [x1, y1], [x2, y1], [x2, y2], [x1, y2]
        ]
        area_px = abs(x2 - x1) * abs(y2 - y1)

        masks.append(SegmentMask(
            polygon=polygon,
            bbox=[x1, y1, x2, y2],
            confidence=confidence,
            area_px=area_px,
        ))

    return masks


def run_inference(image_uri: str, model_version: str, job_id: str | None) -> InferenceResponse:
    img_array = _load_image_from_uri(image_uri)
    img_h, img_w = img_array.shape[:2]

    # preprocess: resize to 640x640, normalize
    resized = cv2.resize(img_array, (640, 640))
    blob = resized.astype(np.float32) / 255.0
    blob = blob.transpose(2, 0, 1)[np.newaxis, ...]  # NCHW

    session = _get_session(model_version)
    input_name = session.get_inputs()[0].name

    t0 = time.perf_counter()
    outputs = session.run(None, {input_name: blob})
    elapsed_ms = (time.perf_counter() - t0) * 1000

    masks = _extract_masks(outputs, img_h, img_w)

    return InferenceResponse(
        job_id=job_id,
        model_version=model_version,
        masks=masks,
        inference_time_ms=round(elapsed_ms, 2),
        image_width=img_w,
        image_height=img_h,
    )


def active_model_versions() -> list[str]:
    return list(_sessions.keys())
