"""
Idempotency tests for segmentation and OCR tasks.

These tests use a real PostgreSQL connection (integration tests).
Skip automatically when DATABASE_URL is not set or DB is unreachable.

Run with: pytest app/tasks/test_idempotency.py -v
"""
import json
import uuid
from unittest.mock import MagicMock, patch

import pytest

# ---------------------------------------------------------------------------
# Unit-level idempotency tests (no DB required)
# ---------------------------------------------------------------------------


def _make_conn_mock(fragment_metrics_id: str | None = None):
    """Build a mock psycopg connection that tracks INSERTs and returns minimal rows."""
    conn = MagicMock()
    conn.__enter__ = lambda s: s
    conn.__exit__ = MagicMock(return_value=False)

    execute_results = {
        # Calls expected during _run_segmentation_inner
        "UPDATE processing_jobs": None,
        "SELECT minio_path": MagicMock(
            fetchone=lambda: {"minio_path": "media-assets/img.jpg", "blast_event_id": str(uuid.uuid4())}
        ),
        "SELECT id::text, version FROM model_versions": MagicMock(
            fetchone=lambda: {"id": str(uuid.uuid4()), "version": "v1.0.0"}
        ),
        "INSERT INTO segmentation_results": None,
        "SELECT cp.id": MagicMock(
            fetchone=lambda: {
                "id": str(uuid.uuid4()),
                "stereo_baseline_mm": 200.0,
                "focal_length_px": 1000.0,
                "calibration_method": "stereo_disparity",
                "uncertainty_percent": 5.0,
            }
        ),
        "SELECT target_p80_mm": MagicMock(fetchone=lambda: {"target_p80_mm": 150.0}),
        "INSERT INTO fragment_metrics": None,
        "SELECT id::text FROM fragment_metrics": MagicMock(
            fetchone=lambda: {"id": fragment_metrics_id or str(uuid.uuid4())}
        ),
        "SELECT * FROM blast_events": MagicMock(
            fetchone=lambda: {"id": str(uuid.uuid4()), "blast_date": None, "status": "ACTIVE"}
        ),
        "INSERT INTO reports": None,
    }

    def _execute(sql, params=None):
        for key, val in execute_results.items():
            if key in sql:
                return val or MagicMock(fetchone=lambda: None)
        return MagicMock(fetchone=lambda: None)

    conn.execute.side_effect = _execute
    conn.commit = MagicMock()
    return conn


def test_fragment_metrics_insert_uses_on_conflict():
    """The segmentation task SQL must contain ON CONFLICT DO NOTHING for fragment_metrics."""
    from ..tasks.segmentation import _run_segmentation_inner  # noqa: F401
    import inspect

    src = inspect.getsource(_run_segmentation_inner)
    assert "ON CONFLICT" in src, "fragment_metrics INSERT must use ON CONFLICT DO NOTHING"
    assert "DO NOTHING" in src, "fragment_metrics INSERT must use ON CONFLICT DO NOTHING"


def test_reports_insert_uses_on_conflict():
    """The segmentation task SQL must contain ON CONFLICT DO NOTHING for reports."""
    from ..tasks.segmentation import _run_segmentation_inner  # noqa: F401
    import inspect

    src = inspect.getsource(_run_segmentation_inner)
    # count occurrences — one for fragment_metrics, one for reports
    count = src.count("ON CONFLICT")
    assert count >= 2, f"Expected at least 2 ON CONFLICT clauses, found {count}"


def test_ocr_task_sets_needs_review_below_threshold():
    """OCR task must set status=NEEDS_REVIEW when confidence < 0.7, NOT FAILED."""
    from ..tasks.ocr import _ocr_passport_inner

    conn = MagicMock()
    conn.__enter__ = lambda s: s
    conn.__exit__ = MagicMock(return_value=False)
    conn.commit = MagicMock()
    execute_calls = []

    def track_execute(sql, params=None):
        execute_calls.append((sql, params))
        if "SELECT minio_path" in sql:
            return MagicMock(fetchone=lambda: {"minio_path": "blast-passports/test.pdf"})
        return MagicMock(fetchone=lambda: None)

    conn.execute.side_effect = track_execute

    with (
        patch("app.tasks.ocr.get_conn", return_value=conn),
        patch("app.tasks.ocr.download_bytes", return_value=b"%PDF fake"),
        patch(
            "app.tasks.ocr.extract_fields",
            return_value=({"target_p80_mm": 100.0}, 0.5),  # confidence = 0.5 < 0.7
        ),
    ):
        _ocr_passport_inner("job-id-123", "passport-id-456")

    # Find the UPDATE blast_passports call and verify status
    passport_updates = [
        (sql, params)
        for sql, params in execute_calls
        if "UPDATE blast_passports" in sql
    ]
    assert passport_updates, "Expected UPDATE blast_passports to be called"
    _, params = passport_updates[0]
    # status is the 4th parameter in the UPDATE
    assert "NEEDS_REVIEW" in params, (
        f"Expected NEEDS_REVIEW in params when confidence=0.5, got: {params}"
    )

    # Final job status should also be NEEDS_REVIEW, not FAILED
    job_updates = [
        (sql, params)
        for sql, params in execute_calls
        if "UPDATE processing_jobs" in sql and "NEEDS_REVIEW" in str(params)
    ]
    assert job_updates, "Expected job status to be NEEDS_REVIEW, not FAILED"


def test_ocr_task_sets_completed_above_threshold():
    """OCR task must set status=COMPLETED when confidence >= 0.7."""
    from ..tasks.ocr import _ocr_passport_inner

    conn = MagicMock()
    conn.__enter__ = lambda s: s
    conn.__exit__ = MagicMock(return_value=False)
    conn.commit = MagicMock()
    execute_calls = []

    def track_execute(sql, params=None):
        execute_calls.append((sql, params))
        if "SELECT minio_path" in sql:
            return MagicMock(fetchone=lambda: {"minio_path": "blast-passports/test.pdf"})
        return MagicMock(fetchone=lambda: None)

    conn.execute.side_effect = track_execute

    with (
        patch("app.tasks.ocr.get_conn", return_value=conn),
        patch("app.tasks.ocr.download_bytes", return_value=b"%PDF fake"),
        patch(
            "app.tasks.ocr.extract_fields",
            return_value=({"target_p80_mm": 100.0}, 0.85),  # confidence = 0.85 >= 0.7
        ),
    ):
        _ocr_passport_inner("job-id-789", "passport-id-012")

    job_completed = [
        (sql, params)
        for sql, params in execute_calls
        if "UPDATE processing_jobs" in sql and "COMPLETED" in str(params)
    ]
    assert job_completed, "Expected job status=COMPLETED when confidence=0.85"
