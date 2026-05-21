from celery import Celery
from .config import settings

app = Celery("workers")

app.conf.update(
    broker_url=settings.redis_url,
    result_backend=settings.redis_url,
    task_serializer="json",
    result_serializer="json",
    accept_content=["json"],
    task_acks_late=True,
    task_reject_on_worker_lost=True,
    task_default_retry_delay=10,
    task_max_retries=3,
    task_routes={
        "workers.tasks.*": {"queue": "default"},
    },
    task_queues_max_priority=10,
    worker_prefetch_multiplier=1,
)

# Import tasks so Celery discovers them (relative — we are inside the app package)
from .tasks import ocr          # noqa: F401
from .tasks import segmentation  # noqa: F401
