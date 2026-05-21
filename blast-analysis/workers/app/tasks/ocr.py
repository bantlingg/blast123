import json
import structlog
from celery import Task

from ..celery_app import app
from ..config import settings
from ..db import get_conn
from ..storage import download_bytes
from ..services.llm_ocr import extract_fields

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
    name="workers.tasks.ocr_passport",
    autoretry_for=(Exception,),
    retry_backoff=True,
    retry_backoff_max=90,
    max_retries=3,
)
def ocr_passport(self: Task, job_id: str, blast_passport_id: str):
    log.info("ocr_passport.start", job_id=job_id, passport_id=blast_passport_id)
    try:
        _ocr_passport_inner(job_id, blast_passport_id)
    except Exception as exc:
        if self.request.retries >= self.max_retries:
            _mark_job_failed(job_id, str(exc))
        raise


def _ocr_passport_inner(job_id: str, blast_passport_id: str) -> None:
    with get_conn() as conn:
        conn.execute(
            "UPDATE processing_jobs SET status = 'RUNNING', updated_at = NOW() WHERE id = %s",
            (job_id,),
        )
        conn.commit()

        row = conn.execute(
            "SELECT minio_path FROM blast_passports WHERE id = %s",
            (blast_passport_id,),
        ).fetchone()

        if row is None:
            raise ValueError(f"blast_passport {blast_passport_id} not found")

        minio_path: str = row["minio_path"]
        bucket, key = minio_path.split("/", 1)
        pdf_bytes = download_bytes(bucket, key)

        try:
            fields, confidence = extract_fields(pdf_bytes)
        except Exception as exc:
            log.error("ocr_passport.llm_failed", error=str(exc))
            raise

        status = "EXTRACTED" if confidence >= settings.ocr_confidence_threshold else "NEEDS_REVIEW"

        conn.execute(
            """
            UPDATE blast_passports
            SET extracted_fields = %s,
                ocr_confidence = %s,
                target_p80_mm = %s,
                status = %s,
                updated_at = NOW()
            WHERE id = %s
            """,
            (
                json.dumps(fields),
                confidence,
                fields.get("target_p80_mm"),
                status,
                blast_passport_id,
            ),
        )

        final_status = "COMPLETED" if status == "EXTRACTED" else "NEEDS_REVIEW"
        conn.execute(
            "UPDATE processing_jobs SET status = %s, updated_at = NOW() WHERE id = %s",
            (final_status, job_id),
        )
        conn.commit()

    log.info("ocr_passport.done", job_id=job_id, status=final_status, confidence=confidence)
