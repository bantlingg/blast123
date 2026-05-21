from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    minio_endpoint: str = "localhost:9000"
    minio_access_key: str = "minioadmin"
    minio_secret_key: str = "minioadmin_secret"
    minio_use_ssl: bool = False
    device: str = "cpu"  # cpu | cuda
    model_bucket: str = "ml-models"

    class Config:
        env_file = ".env"


settings = Settings()
