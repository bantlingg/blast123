from pydantic import BaseModel


class InferenceRequest(BaseModel):
    image_uri: str       # minio://bucket/path  or  http://...
    model_version: str   # e.g. "v1.0.0"
    job_id: str | None = None


class SegmentMask(BaseModel):
    polygon: list[list[float]]   # [[x, y], ...]
    bbox: list[float]            # [x1, y1, x2, y2]
    confidence: float
    area_px: float


class InferenceResponse(BaseModel):
    job_id: str | None
    model_version: str
    masks: list[SegmentMask]
    inference_time_ms: float
    image_width: int
    image_height: int
