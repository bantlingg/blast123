import io
from minio import Minio
from .config import settings

_client: Minio | None = None


def get_client() -> Minio:
    global _client
    if _client is None:
        _client = Minio(
            settings.minio_endpoint,
            access_key=settings.minio_access_key,
            secret_key=settings.minio_secret_key,
            secure=settings.minio_use_ssl,
        )
    return _client


def download_bytes(bucket: str, key: str) -> bytes:
    client = get_client()
    response = client.get_object(bucket, key)
    data = response.read()
    response.close()
    return data


def upload_bytes(bucket: str, key: str, data: bytes, content_type: str = "application/octet-stream") -> None:
    client = get_client()
    client.put_object(bucket, key, io.BytesIO(data), length=len(data), content_type=content_type)
