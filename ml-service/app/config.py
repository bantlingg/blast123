from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", protected_namespaces=())

    minio_endpoint: str = "localhost:9000"
    minio_access_key: str = "minioadmin"
    minio_secret_key: str = "minioadmin_secret"
    minio_use_ssl: bool = False
    device: str = "cpu"  # cpu | cuda
    model_bucket: str = "ml-models"
    model_path: str = "best.pt"      # default bundled model
    models_dir: str = "models"       # optional versioned models dir: models/{version}.pt


settings = Settings()
