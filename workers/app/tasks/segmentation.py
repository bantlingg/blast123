import json
import uuid
import structlog
from celery import Task

from ..celery_app import app
from ..db import get_conn
from ..storage import upload_bytes
from ..services.disparity import px_to_mm
from ..services.metrics import calculate_fragment_metrics
from ..services.report import generate_pdf, generate_csv

import httpx
from ..config import settings

log = structlog.get_logger()


def _mark_job_failed(job_id: str, error: str) -> None:
    try:
        with get_conn() as conn:
            conn.execute(
                "UPDATE processing_jobs SET status = 'FAILED', error_log = %s, updated_at = NOW() WHERE id = %s",
                (error[:4000], job_id),
            )
            conn.commit()
    except Exception:
        log.exception("failed to mark job as FAILED", job_id=job_id)


@app.task(
    bind=True,
    name="workers.tasks.run_segmentation",
    autoretry_for=(Exception,),
    retry_backoff=True,
    retry_backoff_max=90,
    max_retries=3,
)
def run_segmentation(self: Task, job_id: str, media_asset_id: str):  # noqa: C901
    log.info("segmentation.start", job_id=job_id, asset_id=media_asset_id)
    try:
        _run_segmentation_inner(self, job_id, media_asset_id)
    except Exception as exc:
        if self.request.retries >= self.max_retries:
            _mark_job_failed(job_id, str(exc))
        raise


def _run_segmentation_inner(self: Task, job_id: str, media_asset_id: str):
    with get_conn() as conn:
        conn.execute(
            "UPDATE processing_jobs SET status = 'RUNNING', updated_at = NOW() WHERE id = %s",
            (job_id,),
        )
        conn.commit()

        # load media asset
        asset = conn.execute(
            "SELECT minio_path, blast_event_id FROM media_assets WHERE id = %s",
            (media_asset_id,),
        ).fetchone()
        if asset is None:
            raise ValueError(f"media_asset {media_asset_id} not found")

        # load active model version
        model = conn.execute(
            "SELECT id::text, version FROM model_versions WHERE is_active = true LIMIT 1"
        ).fetchone()
        if model is None:
            raise RuntimeError("no active model version found")

        # call ML service
        image_uri = f"minio://{asset['minio_path']}"
        try:
            resp = httpx.post(
                f"{settings.ml_service_url}/infer",
                json={"image_uri": image_uri, "model_version": model["version"], "job_id": job_id},
                timeout=120.0,
            )
            resp.raise_for_status()
        except httpx.HTTPError as exc:
            log.error("segmentation.ml_service_error", error=str(exc))
            raise

        seg_result = resp.json()
        masks = seg_result["masks"]
        img_w = seg_result["image_width"]
        img_h = seg_result["image_height"]

        # save masks JSON to MinIO
        masks_key = f"{media_asset_id}/masks.json"
        upload_bytes("segmentation-artifacts", masks_key, json.dumps(masks).encode(), "application/json")

        # save SegmentationResult
        avg_conf = sum(m["confidence"] for m in masks) / len(masks) if masks else 0.0
        seg_id = str(uuid.uuid4())
        conn.execute(
            """
            INSERT INTO segmentation_results
                (id, processing_job_id, media_asset_id, model_version_id, masks_path, fragment_count, avg_confidence)
            VALUES (%s, %s, %s, %s, %s, %s, %s)
            """,
            (seg_id, job_id, media_asset_id, model["id"],
             f"segmentation-artifacts/{masks_key}", len(masks), avg_conf),
        )
        conn.commit()

        # load calibration profile for this blast site
        blast_event_id = asset["blast_event_id"]
        calib = conn.execute(
            """
            SELECT cp.id::text, cp.stereo_baseline_mm, cp.focal_length_px,
                   cp.calibration_method, cp.uncertainty_percent
            FROM calibration_profiles cp
            JOIN blast_sites bs ON bs.id = cp.blast_site_id
            JOIN blast_events be ON be.blast_site_id = bs.id
            WHERE be.id = %s
            ORDER BY cp.calibration_date DESC LIMIT 1
            """,
            (blast_event_id,),
        ).fetchone()
        if calib is None:
            raise RuntimeError(f"no calibration profile for blast_event {blast_event_id}")

        # convert px → mm
        fragment_sizes_mm = px_to_mm(masks, calib, img_w, img_h)

        # calculate metrics
        metrics = calculate_fragment_metrics(fragment_sizes_mm, masks, img_w, img_h)

        # load target p80 from passport
        passport = conn.execute(
            "SELECT target_p80_mm FROM blast_passports WHERE blast_event_id = %s LIMIT 1",
            (blast_event_id,),
        ).fetchone()
        target_p80 = passport["target_p80_mm"] if passport else None

        recommendations = _build_recommendations(metrics["p80_mm"], target_p80)

        # idempotent insert
        metrics_id = str(uuid.uuid4())
        conn.execute(
            """
            INSERT INTO fragment_metrics
                (id, blast_event_id, segmentation_result_id, calibration_profile_id,
                 model_version_id, p20_mm, p50_mm, p80_mm, rosin_rammler_params,
                 calibration_method, uncertainty_percent, occluded_fraction, recommendations)
            VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s)
            ON CONFLICT (blast_event_id, segmentation_result_id) DO NOTHING
            """,
            (
                metrics_id, blast_event_id, seg_id, calib["id"], model["id"],
                metrics["p20_mm"], metrics["p50_mm"], metrics["p80_mm"],
                json.dumps(metrics["rosin_rammler_params"]),
                calib["calibration_method"], calib["uncertainty_percent"],
                metrics["occluded_fraction"], json.dumps(recommendations),
            ),
        )
        conn.commit()

        # fetch actual metrics_id (might differ if ON CONFLICT happened)
        saved = conn.execute(
            "SELECT id::text FROM fragment_metrics WHERE blast_event_id = %s AND segmentation_result_id = %s",
            (blast_event_id, seg_id),
        ).fetchone()
        metrics_id = saved["id"]

        # generate reports
        event_row = conn.execute(
            "SELECT * FROM blast_events WHERE id = %s", (blast_event_id,)
        ).fetchone()

        pdf_bytes = generate_pdf(event_row, metrics, passport, target_p80, recommendations)
        csv_bytes = generate_csv(masks, fragment_sizes_mm)

        for fmt, data, ct, ext in [
            ("PDF", pdf_bytes, "application/pdf", "pdf"),
            ("CSV", csv_bytes, "text/csv", "csv"),
        ]:
            key = f"{blast_event_id}/{metrics_id}.{ext}"
            upload_bytes("reports", key, data, ct)
            conn.execute(
                """
                INSERT INTO reports (blast_event_id, fragment_metrics_id, format, minio_path)
                VALUES (%s, %s, %s, %s)
                ON CONFLICT (blast_event_id, format) DO NOTHING
                """,
                (blast_event_id, metrics_id, fmt, f"reports/{key}"),
            )

        conn.execute(
            "UPDATE processing_jobs SET status = 'COMPLETED', updated_at = NOW() WHERE id = %s",
            (job_id,),
        )
        conn.commit()

    log.info("segmentation.done", job_id=job_id, p80=metrics["p80_mm"])


def _build_recommendations(p80_actual: float, p80_target: float | None) -> list[dict]:
    if p80_target is None:
        return []
    delta = p80_actual - p80_target
    if abs(delta) < p80_target * 0.05:
        return [{"type": "ok", "message": "P80 is within 5% of target"}]
    if delta > 0:
        return [{
            "type": "oversize",
            "message": f"Actual P80 {p80_actual:.0f} mm exceeds target {p80_target:.0f} mm by {delta:.0f} mm. "
                       "Consider increasing specific charge or reducing burden.",
        }]
    return [{
        "type": "undersize",
        "message": f"Actual P80 {p80_actual:.0f} mm is below target {p80_target:.0f} mm by {abs(delta):.0f} mm. "
                   "Over-fragmentation detected — consider reducing specific charge.",
    }]
