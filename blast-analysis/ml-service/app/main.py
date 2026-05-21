from fastapi import FastAPI, HTTPException
from prometheus_client import Counter, Histogram, make_asgi_app
import time

from .model import run_inference, active_model_versions
from .schemas import InferenceRequest, InferenceResponse

app = FastAPI(title="ML Inference Service", version="1.0.0")

# Prometheus metrics
inference_counter = Counter("ml_inference_total", "Total inference requests", ["model_version"])
inference_latency = Histogram("ml_inference_latency_seconds", "Inference latency", ["model_version"])
inference_errors = Counter("ml_inference_errors_total", "Failed inference requests")

metrics_app = make_asgi_app()
app.mount("/metrics", metrics_app)


@app.post("/infer", response_model=InferenceResponse)
def infer(req: InferenceRequest):
    t0 = time.perf_counter()
    try:
        result = run_inference(req.image_uri, req.model_version, req.job_id)
        inference_counter.labels(model_version=req.model_version).inc()
        inference_latency.labels(model_version=req.model_version).observe(time.perf_counter() - t0)
        return result
    except Exception as exc:
        inference_errors.inc()
        raise HTTPException(status_code=500, detail=str(exc)) from exc


@app.get("/health")
def health():
    return {
        "status": "ok",
        "loaded_models": active_model_versions(),
    }


@app.get("/models")
def models():
    return {"loaded": active_model_versions()}
