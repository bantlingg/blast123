# Implementation Plan — Blast Fragmentation Analysis System (MVP)

Этот файл — пошаговый план для Claude Code. Каждая фаза самодостаточна и заканчивается рабочим состоянием.

---

## Статус реализации (2026-05-21)

- [x] **Фаза 0** — Инфраструктура (docker-compose, MinIO init, healthchecks)
- [x] **Фаза 1** — База данных (все 17 миграций goose)
- [x] **Фаза 2** — Go Backend API (chi, JWT RS256, RBAC, pre-signed URLs, queue dispatch)
- [x] **Фаза 3** — ML Inference Service (FastAPI, ONNX, Prometheus metrics)
- [x] **Фаза 4** — Python Workers (OCR + segmentation pipeline, все сервисы)
- [x] **Фаза 5** — Flutter App (все экраны созданы, включая metrics + blast_site)
- [ ] **Фаза 6** — E2E smoke test (`bash infra/smoke_test.sh` — требует запущенного стека)
- [x] **Фаза 7** — Observability (prometheus.yml, alerts.yml, Grafana dashboards)

### Ближайшие задачи
1. ~~Создать `flutter-app/lib/features/metrics/metrics_screen.dart`~~ ✅
2. ~~Создать `flutter-app/lib/features/blast_site/blast_site_screen.dart`~~ ✅
3. ~~Создать `workers/app/tasks/test_idempotency.py`~~ ✅
4. E2E smoke test (curl через весь пайплайн)

---

---

## Структура монорепо

```
blast-analysis/
├── backend/          # Go API
├── workers/          # Python Celery workers
├── ml-service/       # Python FastAPI ML inference
├── flutter-app/      # Flutter tablet app
├── infra/
│   ├── docker-compose.yml
│   ├── docker-compose.dev.yml
│   └── migrations/   # SQL миграции (goose)
└── PLAN.md
```

Команда инициализации:

```bash
mkdir -p blast-analysis/{backend,workers,ml-service,flutter-app,infra/migrations}
cd blast-analysis
git init
```

---

## Фаза 0 — Инфраструктура (Docker Compose)

**Цель:** поднять все stateful-сервисы одной командой.

### infra/docker-compose.yml

Сервисы:
- `postgres` — `postgis/postgis:16-3.4`; порт 5432; volume `pgdata`
- `redis` — `redis:7-alpine`; порт 6379
- `minio` — `minio/minio:latest`; порты 9000/9001; volume `miniodata`; команда `server /data --console-address ":9001"`

Переменные окружения postgres:
```
POSTGRES_DB=blastdb
POSTGRES_USER=blast
POSTGRES_PASSWORD=blast_secret
```

MinIO env:
```
MINIO_ROOT_USER=minioadmin
MINIO_ROOT_PASSWORD=minioadmin_secret
```

Health checks для всех трёх сервисов — Go API и Workers зависят от них (`depends_on: condition: service_healthy`).

### infra/docker-compose.dev.yml (override)

Добавляет:
- `backend` — Go API (hot-reload через `air`)
- `workers` — Python Celery worker
- `ml-service` — Python FastAPI ML

Запуск:
```bash
docker compose -f infra/docker-compose.yml -f infra/docker-compose.dev.yml up
```

### MinIO bucket init

Скрипт `infra/minio-init.sh`, запускается после старта MinIO:
```bash
mc alias set local http://localhost:9000 minioadmin minioadmin_secret
mc mb local/blast-passports
mc mb local/media-assets
mc mb local/segmentation-artifacts
mc mb local/reports
mc mb local/ml-models
```

---

## Фаза 1 — База данных (Миграции)

**Цель:** полная схема PostgreSQL через goose.

### Установка goose

```bash
go install github.com/pressly/goose/v3/cmd/goose@latest
```

### Порядок миграций (файлы в infra/migrations/)

Каждый файл: `YYYYMMDDHHMMSS_<name>.sql`

**001_extensions.sql**
```sql
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS postgis;
```

**002_organizations.sql**
```sql
CREATE TABLE organizations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

**003_mines.sql**
```sql
CREATE TABLE mines (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    organization_id UUID NOT NULL REFERENCES organizations(id),
    name TEXT NOT NULL,
    location GEOMETRY(Point, 4326),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_mines_organization ON mines(organization_id);
CREATE INDEX idx_mines_location ON mines USING GIST(location);
```

**004_blast_sites.sql**
```sql
CREATE TABLE blast_sites (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    mine_id UUID NOT NULL REFERENCES mines(id),
    name TEXT NOT NULL,
    location GEOMETRY(Point, 4326),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_blast_sites_mine ON blast_sites(mine_id);
```

**005_roles_users.sql**
```sql
CREATE TABLE roles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL UNIQUE  -- admin | blasting_engineer | mine_surveyor
);

CREATE TABLE permissions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL UNIQUE  -- e.g. "blast_passports.create"
);

CREATE TABLE role_permissions (
    role_id UUID REFERENCES roles(id),
    permission_id UUID REFERENCES permissions(id),
    PRIMARY KEY (role_id, permission_id)
);

CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    organization_id UUID NOT NULL REFERENCES organizations(id),
    email TEXT NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    role_id UUID NOT NULL REFERENCES roles(id),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_users_organization ON users(organization_id);
CREATE INDEX idx_users_email ON users(email);
```

**006_blast_sites_members.sql**
```sql
CREATE TABLE blast_site_members (
    blast_site_id UUID REFERENCES blast_sites(id),
    user_id UUID REFERENCES users(id),
    PRIMARY KEY (blast_site_id, user_id)
);
```

**007_calibration_profiles.sql**
```sql
CREATE TABLE calibration_profiles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_site_id UUID NOT NULL REFERENCES blast_sites(id),
    stereo_baseline_mm FLOAT NOT NULL,
    focal_length_px FLOAT NOT NULL,
    distortion_coeffs JSONB NOT NULL DEFAULT '[]',
    calibration_date DATE NOT NULL,
    calibration_method TEXT NOT NULL CHECK (calibration_method IN ('stereo_disparity','scale_bar','empirical')),
    uncertainty_percent FLOAT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

**008_blast_events.sql**
```sql
CREATE TABLE blast_events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_site_id UUID NOT NULL REFERENCES blast_sites(id),
    created_by UUID NOT NULL REFERENCES users(id),
    blast_date TIMESTAMPTZ,
    status TEXT NOT NULL DEFAULT 'DRAFT',  -- DRAFT | ACTIVE | COMPLETED
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

**009_blast_passports.sql**
```sql
CREATE TABLE blast_passports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_event_id UUID NOT NULL REFERENCES blast_events(id),
    minio_path TEXT,                    -- путь к PDF в MinIO
    target_p80_mm FLOAT,               -- из документа
    extracted_fields JSONB,            -- все извлечённые OCR-поля
    ocr_confidence FLOAT,              -- 0.0–1.0
    status TEXT NOT NULL DEFAULT 'PENDING',  -- PENDING | EXTRACTED | NEEDS_REVIEW
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

**010_media_assets.sql**
```sql
CREATE TABLE media_assets (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_event_id UUID NOT NULL REFERENCES blast_events(id),
    uploaded_by UUID NOT NULL REFERENCES users(id),
    minio_path TEXT NOT NULL,
    asset_type TEXT NOT NULL DEFAULT 'stereo_image',
    file_size_bytes BIGINT,
    mime_type TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

**011_model_versions.sql**
```sql
CREATE TABLE model_versions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    version TEXT NOT NULL UNIQUE,
    deploy_date DATE NOT NULL,
    map_score FLOAT,
    dataset_description TEXT,
    artifact_path TEXT NOT NULL,   -- путь в MinIO ml-models/
    is_active BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

**012_processing_jobs.sql**
```sql
CREATE TYPE job_type AS ENUM ('OCR', 'SEGMENTATION');
CREATE TYPE job_status AS ENUM ('PENDING', 'RUNNING', 'COMPLETED', 'FAILED', 'NEEDS_REVIEW');

CREATE TABLE processing_jobs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_event_id UUID NOT NULL REFERENCES blast_events(id),
    media_asset_id UUID REFERENCES media_assets(id),
    job_type job_type NOT NULL,
    status job_status NOT NULL DEFAULT 'PENDING',
    retry_count INT NOT NULL DEFAULT 0,
    error_log TEXT,
    celery_task_id TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_jobs_blast_event ON processing_jobs(blast_event_id);
CREATE INDEX idx_jobs_status ON processing_jobs(status);
```

**013_segmentation_results.sql**
```sql
CREATE TABLE segmentation_results (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    processing_job_id UUID NOT NULL REFERENCES processing_jobs(id),
    media_asset_id UUID NOT NULL REFERENCES media_assets(id),
    model_version_id UUID NOT NULL REFERENCES model_versions(id),
    masks_path TEXT NOT NULL,       -- JSON масок в MinIO
    overlay_path TEXT,              -- overlay-изображение в MinIO
    fragment_count INT,
    avg_confidence FLOAT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

**014_fragment_metrics.sql**
```sql
CREATE TABLE fragment_metrics (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_event_id UUID NOT NULL REFERENCES blast_events(id),
    segmentation_result_id UUID NOT NULL REFERENCES segmentation_results(id),
    calibration_profile_id UUID NOT NULL REFERENCES calibration_profiles(id),
    model_version_id UUID NOT NULL REFERENCES model_versions(id),
    p20_mm FLOAT NOT NULL,
    p50_mm FLOAT NOT NULL,
    p80_mm FLOAT NOT NULL,
    rosin_rammler_params JSONB,     -- {n: float, d_prime: float}
    calibration_method TEXT NOT NULL,
    uncertainty_percent FLOAT NOT NULL,
    occluded_fraction FLOAT,
    recommendations JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (blast_event_id, segmentation_result_id)  -- идемпотентность
);
```

**015_reports.sql**
```sql
CREATE TABLE reports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    blast_event_id UUID NOT NULL REFERENCES blast_events(id),
    fragment_metrics_id UUID NOT NULL REFERENCES fragment_metrics(id),
    format TEXT NOT NULL CHECK (format IN ('PDF', 'XLSX', 'CSV')),
    minio_path TEXT NOT NULL,
    generated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (blast_event_id, format)  -- идемпотентность
);
```

**016_audit_logs.sql**
```sql
CREATE TABLE audit_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id),
    action TEXT NOT NULL,
    resource_type TEXT NOT NULL,
    resource_id UUID,
    metadata JSONB,
    device_id TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_audit_logs_user ON audit_logs(user_id);
CREATE INDEX idx_audit_logs_resource ON audit_logs(resource_type, resource_id);
```

**017_seed_roles.sql**
```sql
INSERT INTO roles (id, name) VALUES
    ('00000000-0000-0000-0000-000000000001', 'admin'),
    ('00000000-0000-0000-0000-000000000002', 'blasting_engineer'),
    ('00000000-0000-0000-0000-000000000003', 'mine_surveyor');

INSERT INTO permissions (id, name) VALUES
    (uuid_generate_v4(), 'users.create'),
    (uuid_generate_v4(), 'users.update'),
    (uuid_generate_v4(), 'users.delete'),
    (uuid_generate_v4(), 'roles.assign'),
    (uuid_generate_v4(), 'mines.create'),
    (uuid_generate_v4(), 'blast_sites.create'),
    (uuid_generate_v4(), 'blast_sites.members.add'),
    (uuid_generate_v4(), 'blast_passports.create'),
    (uuid_generate_v4(), 'blast_passports.update'),
    (uuid_generate_v4(), 'media_assets.upload'),
    (uuid_generate_v4(), 'reports.view'),
    (uuid_generate_v4(), 'reports.export'),
    (uuid_generate_v4(), 'reports.update'),
    (uuid_generate_v4(), 'recommendations.view');

-- admin получает все права
INSERT INTO role_permissions (role_id, permission_id)
SELECT '00000000-0000-0000-0000-000000000001', id FROM permissions;

-- blasting_engineer
INSERT INTO role_permissions (role_id, permission_id)
SELECT '00000000-0000-0000-0000-000000000002', id FROM permissions
WHERE name IN ('blast_passports.create','blast_passports.update','reports.view','reports.export','recommendations.view');

-- mine_surveyor
INSERT INTO role_permissions (role_id, permission_id)
SELECT '00000000-0000-0000-0000-000000000003', id FROM permissions
WHERE name IN ('media_assets.upload','reports.view','reports.export');
```

### Запуск миграций

```bash
export GOOSE_DRIVER=postgres
export GOOSE_DBSTRING="postgres://blast:blast_secret@localhost:5432/blastdb?sslmode=disable"
goose -dir infra/migrations up
```

---

## Фаза 2 — Go Backend API

**Цель:** полный REST API с JWT, RBAC, pre-signed URLs, job dispatch.

### Инициализация

```bash
cd backend
go mod init blast-analysis/backend

go get github.com/go-chi/chi/v5
go get github.com/go-chi/chi/v5/middleware
go get github.com/golang-jwt/jwt/v5
go get github.com/jackc/pgx/v5
go get github.com/jackc/pgx/v5/pgxpool
go get github.com/sqlc-dev/sqlc           # генерация
go get github.com/minio/minio-go/v7
go get github.com/redis/go-redis/v9
go get github.com/rs/zerolog
go get github.com/pressly/goose/v3
go get golang.org/x/crypto
```

### Структура пакетов

```
backend/
├── cmd/api/main.go
├── internal/
│   ├── config/         config.go (env vars)
│   ├── db/             pgxpool setup
│   ├── auth/           jwt.go, middleware.go
│   ├── rbac/           middleware.go, checker.go
│   ├── storage/        minio.go (presigned URLs)
│   ├── queue/          redis.go, enqueue.go
│   ├── handler/
│   │   ├── auth.go        POST /auth/login, POST /auth/refresh
│   │   ├── users.go       CRUD /users
│   │   ├── orgs.go        CRUD /organizations
│   │   ├── mines.go       CRUD /mines
│   │   ├── blast_sites.go CRUD /blast-sites
│   │   ├── blast_events.go
│   │   ├── blast_passports.go
│   │   ├── media_assets.go  presigned upload URL
│   │   ├── jobs.go          статус ProcessingJob
│   │   └── reports.go       presigned download URL
│   └── sqlc/           # auto-generated
├── sqlc.yaml
└── query/              # .sql файлы для sqlc
```

### Ключевые детали реализации

**config/config.go** — читает из env:
```
DATABASE_URL, REDIS_URL, MINIO_ENDPOINT, MINIO_ACCESS_KEY, MINIO_SECRET_KEY
JWT_PRIVATE_KEY_PATH, JWT_PUBLIC_KEY_PATH
SERVER_PORT (default 8080)
ML_SERVICE_URL (внутренний URL, не используется напрямую — только workers)
```

**auth/jwt.go**:
- RS256, access token TTL 15 мин, refresh token TTL 7 дней
- Refresh token хранится в Redis (ключ `refresh:{user_id}:{jti}`, TTL 7 дней)
- При logout — удалить из Redis

**rbac/middleware.go**:
```go
// RequirePermission возвращает middleware, проверяющий конкретное право
func RequirePermission(perm string) func(http.Handler) http.Handler
// Права загружаются из БД при старте и кэшируются в памяти (map[roleID][]string)
// Инвалидация кэша — при изменении role_permissions через Admin API
```

**storage/minio.go**:
```go
// UploadPresignedURL — TTL 15 мин, bucket + object key как аргументы
func UploadPresignedURL(ctx, bucket, objectKey string) (string, error)
// DownloadPresignedURL — TTL 1 час
func DownloadPresignedURL(ctx, bucket, objectKey string) (string, error)
```

**queue/enqueue.go** — отправляет задачи в Redis в формате Celery:
```go
// Celery task message format (JSON):
// {"id": "<uuid>", "task": "workers.tasks.ocr_passport", "args": [...], "kwargs": {...}}
func EnqueueOCR(ctx, jobID, blastPassportID string) error
func EnqueueSegmentation(ctx, jobID, mediaAssetID string) error
```

> Важно: формат Celery task message — Redis LIST `celery` (default queue).
> Структура: `{"id":"<task-uuid>","task":"<task-name>","args":[],"kwargs":{},"retries":0}`

**handler/media_assets.go** — flow загрузки:
1. `POST /blast-events/{id}/media-assets` — создать запись MediaAsset в БД, вернуть presigned upload URL
2. `POST /blast-events/{id}/media-assets/{assetId}/confirm` — подтвердить загрузку, создать ProcessingJob SEGMENTATION, отправить в очередь

**handler/blast_passports.go** — flow загрузки паспорта:
1. `POST /blast-events/{id}/blast-passport` — создать запись BlastPassport, вернуть presigned upload URL
2. `POST /blast-events/{id}/blast-passport/confirm` — создать ProcessingJob OCR, отправить в очередь
3. `PUT /blast-events/{id}/blast-passport` — ручной ввод полей (без PDF)

### Маршруты (chi router)

```
POST   /auth/login
POST   /auth/refresh
POST   /auth/logout

GET    /health
GET    /metrics

POST   /organizations                         [users.create == admin]
GET    /organizations/{id}
GET    /organizations/{id}/mines

POST   /mines                                 [mines.create]
GET    /mines/{id}
GET    /mines/{id}/blast-sites

POST   /blast-sites                           [blast_sites.create]
GET    /blast-sites/{id}
POST   /blast-sites/{id}/members              [blast_sites.members.add]
POST   /blast-sites/{id}/calibration-profiles

POST   /users                                 [users.create]
GET    /users/{id}
PUT    /users/{id}                            [users.update]
DELETE /users/{id}                            [users.delete]
POST   /users/{id}/role                       [roles.assign]

POST   /blast-events
GET    /blast-events/{id}
POST   /blast-events/{id}/blast-passport
POST   /blast-events/{id}/blast-passport/confirm
PUT    /blast-events/{id}/blast-passport      (manual entry)
POST   /blast-events/{id}/media-assets        [media_assets.upload]
POST   /blast-events/{id}/media-assets/{assetId}/confirm
GET    /blast-events/{id}/jobs
GET    /blast-events/{id}/reports             [reports.view]
GET    /blast-events/{id}/reports/{format}/download  [reports.export] → presigned URL
GET    /blast-events/{id}/fragment-metrics
```

### sqlc

**sqlc.yaml**:
```yaml
version: "2"
sql:
  - engine: "postgresql"
    queries: "query/"
    schema: "infra/migrations/"
    gen:
      go:
        package: "sqlcgen"
        out: "internal/sqlc"
        emit_json_tags: true
        emit_pointers_for_null_fields: true
```

Генерация: `sqlc generate`

### Observability

- `GET /health` — проверяет pgxpool.Ping + Redis.Ping + MinIO.BucketExists; 200 / 503
- `GET /metrics` — `github.com/prometheus/client_golang/prometheus/promhttp`
- Middleware логирует: method, path, status, latency (zerolog + request-id)
- `api_request_latency_seconds` histogram с labels `method`, `path`, `status`

---

## Фаза 3 — ML Inference Service

**Цель:** изолированный FastAPI сервис, только inference, без бизнес-логики.

### Инициализация

```bash
cd ml-service
python -m venv .venv
source .venv/bin/activate

pip install fastapi uvicorn[standard] ultralytics onnxruntime \
            minio pillow numpy opencv-python-headless pydantic-settings
pip freeze > requirements.txt
```

### Структура

```
ml-service/
├── app/
│   ├── main.py
│   ├── config.py       (MINIO_*, MODEL_PATH, DEVICE)
│   ├── model.py        (загрузка ONNX, inference)
│   ├── schemas.py      (InferenceRequest, InferenceResponse)
│   └── routes.py
├── Dockerfile
└── requirements.txt
```

### schemas.py

```python
class InferenceRequest(BaseModel):
    image_uri: str           # minio://bucket/path или http URL
    model_version: str       # e.g. "v1.0.0"

class SegmentMask(BaseModel):
    polygon: list[list[float]]   # [[x,y], ...]
    bbox: list[float]            # [x1,y1,x2,y2]
    confidence: float
    area_px: float

class InferenceResponse(BaseModel):
    job_id: str
    model_version: str
    masks: list[SegmentMask]
    inference_time_ms: float
    image_width: int
    image_height: int
```

### routes.py

```
POST /infer           — основной endpoint
GET  /health          — {"status":"ok","model_loaded":true,"device":"cpu|cuda"}
GET  /metrics         — prometheus
GET  /models          — список загруженных моделей
```

### model.py

- При старте: загружает ONNX из MinIO (`ml-models/{version}/model.onnx`) в память
- Inference: изображение → resize → ONNX session run → decode masks → polygon extraction
- Polygon extraction: OpenCV `cv2.findContours` на каждой маске
- Не хранит состояние между запросами

### Dockerfile

```dockerfile
FROM python:3.11-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app/ ./app/
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8001"]
```

---

## Фаза 4 — Python Processing Workers

**Цель:** Celery workers, выполняющие полный pipeline обработки.

### Инициализация

```bash
cd workers
python -m venv .venv
source .venv/bin/activate

pip install celery[redis] psycopg[binary] minio httpx \
            pillow opencv-python-headless numpy scipy \
            reportlab openpyxl pydantic-settings structlog \
            opentelemetry-sdk opentelemetry-instrumentation-celery
pip freeze > requirements.txt
```

### Структура

```
workers/
├── app/
│   ├── celery_app.py       (Celery instance, config)
│   ├── config.py
│   ├── db.py               (psycopg connection pool)
│   ├── storage.py          (MinIO client)
│   ├── tasks/
│   │   ├── ocr.py          (OCR BlastPassport)
│   │   └── segmentation.py (полный pipeline сегментации)
│   └── services/
│       ├── disparity.py    (stereo disparity → мм)
│       ├── metrics.py      (P20/P50/P80, Rosin-Rammler)
│       ├── report.py       (PDF/CSV генерация)
│       └── llm_ocr.py      (Ollama/GPT-4o Vision)
├── Dockerfile
└── requirements.txt
```

### celery_app.py

```python
app = Celery('workers')
app.conf.update(
    broker_url=settings.REDIS_URL,
    result_backend=settings.REDIS_URL,
    task_serializer='json',
    result_serializer='json',
    task_acks_late=True,          # ACK только после успеха
    task_reject_on_worker_lost=True,
    task_default_retry_delay=10,  # exponential: 10s → 30s → 90s
    task_max_retries=3,
)
```

### tasks/ocr.py

```python
@app.task(bind=True, name='workers.tasks.ocr_passport',
          autoretry_for=(Exception,), retry_backoff=True,
          max_retries=3, retry_backoff_max=90)
def ocr_passport(self, job_id: str, blast_passport_id: str):
    # 1. Обновить job status → RUNNING
    # 2. Скачать PDF из MinIO
    # 3. Вызвать llm_ocr.extract_fields(pdf_bytes)
    # 4. Сохранить extracted_fields + ocr_confidence в blast_passports
    # 5. Если confidence < 0.7 → status = NEEDS_REVIEW
    # 6. Обновить job status → COMPLETED (или NEEDS_REVIEW)
    # При исключении: self.retry() до max_retries, затем DLQ + job → FAILED
```

### tasks/segmentation.py

```python
@app.task(bind=True, name='workers.tasks.run_segmentation',
          autoretry_for=(Exception,), retry_backoff=True,
          max_retries=3, retry_backoff_max=90)
def run_segmentation(self, job_id: str, media_asset_id: str):
    # 1. job → RUNNING
    # 2. Загрузить MediaAsset metadata из БД → minio_path
    # 3. POST ml-service/infer с image_uri
    # 4. Сохранить SegmentationResult (masks → MinIO, metadata → БД)
    # 5. Загрузить CalibrationProfile для blast_site
    # 6. disparity.px_to_mm(masks, calibration_profile)
    # 7. metrics.calculate(fragment_sizes_mm) → P20/P50/P80, Rosin-Rammler
    # 8. Загрузить target_p80 из BlastPassport
    # 9. Сформировать recommendations (сравнение p80_actual vs p80_target)
    # 10. Идемпотентно сохранить FragmentMetrics (ON CONFLICT DO NOTHING)
    # 11. Генерировать Report PDF + CSV → MinIO
    # 12. Идемпотентно сохранить Report metadata (ON CONFLICT DO NOTHING)
    # 13. job → COMPLETED
```

**Идемпотентность** — шаги 10 и 12 используют:
```sql
INSERT INTO fragment_metrics (...) VALUES (...)
ON CONFLICT (blast_event_id, segmentation_result_id) DO NOTHING;
```

### services/disparity.py

```python
def px_to_mm(masks: list[dict], profile: CalibrationProfile) -> list[float]:
    """
    Для каждой маски: вычислить эквивалентный диаметр в пикселях,
    затем конвертировать через формулу stereo disparity:
      depth_mm = (focal_length_px * stereo_baseline_mm) / disparity_px
      size_mm = pixel_size * depth_mm / focal_length_px
    
    Для MVP: disparity_px аппроксимируется через известную baseline и
    median depth из пары изображений (если есть). Иначе — scale_bar или empirical.
    Всегда сохранять calibration_method и uncertainty_percent.
    """
```

### services/metrics.py

```python
def calculate_fragment_metrics(sizes_mm: list[float]) -> dict:
    """
    Возвращает:
      - p20, p50, p80 (numpy percentile)
      - rosin_rammler_params: fit через scipy.optimize.curve_fit
        формула: R(x) = 100 * exp(-(x/d_prime)^n)
      - occluded_fraction: оценка из отношения площади масок к площади изображения
    """
```

### services/report.py

```python
def generate_pdf(blast_event, metrics, passport, output_path) -> bytes:
    # reportlab: заголовок, параметры взрыва, P20/P50/P80 таблица,
    # гистограмма (matplotlib → PNG → вставить в PDF),
    # кумулятивная кривая Rosin-Rammler,
    # сравнение target P80 vs actual P80,
    # recommendations

def generate_csv(metrics) -> bytes:
    # fragment_id, size_mm, confidence — все фрагменты
```

### DLQ

Celery DLQ через dedicated queue:
```python
app.conf.task_routes = {
    'workers.tasks.*': {'queue': 'default'},
}
# При max_retries исчерпан:
# задача уходит в queue 'dlq', job.status = FAILED
# Admin notification: запись в audit_logs + (TODO post-MVP: email/webhook)
```

---

## Фаза 5 — Flutter App

**Цель:** tablet app для взрывника и маркшейдера, с offline queue.

### Инициализация

```bash
cd flutter-app
flutter create . --org com.blastanalysis --platforms android

# pubspec.yaml dependencies:
flutter pub add dio go_router flutter_riverpod riverpod_annotation \
               drift sqlite3_flutter_libs path_provider \
               flutter_secure_storage connectivity_plus \
               file_picker open_filex
flutter pub add --dev build_runner drift_dev riverpod_generator
```

### Структура

```
flutter-app/lib/
├── main.dart
├── core/
│   ├── api/          api_client.dart (dio interceptors, refresh token)
│   ├── auth/         auth_provider.dart (JWT storage, auto-refresh)
│   ├── db/           local_db.dart (drift schema), sync_queue.dart
│   └── connectivity/ connectivity_provider.dart
├── features/
│   ├── auth/         login_screen.dart
│   ├── mine/         mine_list_screen.dart, mine_detail_screen.dart
│   ├── blast_event/  blast_event_screen.dart, create_blast_event.dart
│   ├── blast_passport/ passport_upload_screen.dart, manual_entry_screen.dart
│   ├── media_upload/ camera_screen.dart, upload_provider.dart
│   ├── jobs/         job_status_screen.dart (polling)
│   └── reports/      report_list_screen.dart, report_viewer.dart
└── router.dart
```

### Drift schema (core/db/local_db.dart)

Таблицы для offline:
- `LocalBlastPassportDraft` — draft fields, `syncStatus` (pending/synced/failed)
- `LocalMediaAssetQueue` — local file path, blast_event_id, `syncStatus`
- `LocalSyncAction` — generic action queue: `{type, payload, clientId, sequenceNumber, createdAt}`

### API client (core/api/api_client.dart)

- Dio interceptor: добавляет `Authorization: Bearer <token>`
- На 401: автоматически вызывает `/auth/refresh`, повторяет запрос
- Offline interceptor: если нет сети → пишет в LocalSyncAction (только для безопасных idempotent операций)

### Upload flow (media_upload/upload_provider.dart)

```
1. Пользователь выбирает файл
2. POST /blast-events/{id}/media-assets → получить presigned URL + asset_id
3. PUT <presigned_url> с файлом (прямо на MinIO)
4. POST /blast-events/{id}/media-assets/{asset_id}/confirm
5. Показать статус ProcessingJob (polling каждые 5 сек)
```

Если нет сети: файл + metadata в LocalMediaAssetQueue, sync при восстановлении.

### Offline sync (core/db/sync_queue.dart)

```dart
// При появлении сети (connectivity_plus):
// 1. Прочитать все LocalSyncAction WHERE syncStatus = 'pending' ORDER BY sequenceNumber
// 2. Для каждого: выполнить запрос к API с заголовком X-Client-Id и X-Sequence-Number
// 3. При успехе: syncStatus = 'synced'
// 4. При 409 Conflict: сохранить как 'conflict', показать пользователю
```

### Job status polling (features/jobs/)

```dart
// Riverpod AsyncNotifier с Timer.periodic(5 seconds)
// GET /blast-events/{id}/jobs
// При status == COMPLETED → показать кнопку "Открыть отчёт"
// При status == FAILED → показать ошибку + кнопку "Повторить"
// При status == NEEDS_REVIEW → показать форму ручного ввода
```

### Router (go_router)

```
/login
/mines
/mines/:mineId
/mines/:mineId/blast-sites/:siteId
/blast-events/:eventId
/blast-events/:eventId/passport
/blast-events/:eventId/upload
/blast-events/:eventId/jobs
/blast-events/:eventId/reports
```

---

## Фаза 6 — Интеграция и тестирование

### End-to-end smoke test

```bash
# 1. Поднять инфраструктуру
docker compose -f infra/docker-compose.yml up -d
# Дождаться health checks

# 2. Применить миграции
goose -dir infra/migrations up

# 3. Создать бакеты MinIO
bash infra/minio-init.sh

# 4. Запустить Go API
cd backend && go run cmd/api/main.go

# 5. Запустить ML Service
cd ml-service && uvicorn app.main:app --port 8001

# 6. Запустить Workers
cd workers && celery -A app.celery_app worker --loglevel=info -Q default,dlq

# 7. Smoke test через curl:
curl -X POST http://localhost:8080/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"admin@test.com","password":"admin123"}'
# Ожидаем: {"access_token":"...","refresh_token":"..."}
```

### Go unit tests

```bash
cd backend
go test ./internal/auth/...      # JWT sign/verify, refresh rotation
go test ./internal/rbac/...      # permission matrix
go test ./internal/storage/...   # presigned URL format (mock MinIO)
go test ./internal/handler/...   # HTTP handler tests (httptest)
```

### Python tests

```bash
cd workers
pytest app/services/test_metrics.py    # P20/P50/P80 на известных данных
pytest app/services/test_disparity.py  # px→mm конвертация
pytest app/tasks/test_idempotency.py   # повторный запуск не создаёт дублей
```

### Проверка RBAC

```bash
# blasting_engineer не может создать Mine:
TOKEN=$(get_token blasting_engineer)
curl -X POST http://localhost:8080/mines \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"name":"test","organization_id":"..."}' 
# Ожидаем: 403 Forbidden

# mine_surveyor не может читать recommendations:
TOKEN=$(get_token mine_surveyor)
curl http://localhost:8080/blast-events/123/fragment-metrics \
  -H "Authorization: Bearer $TOKEN"
# Ожидаем: 403 (recommendations поле скрыто)
```

---

## Фаза 7 — Observability (базовая)

### Prometheus + Grafana (добавить в docker-compose.yml)

```yaml
prometheus:
  image: prom/prometheus:latest
  volumes:
    - ./infra/prometheus.yml:/etc/prometheus/prometheus.yml
  ports: ["9090:9090"]

grafana:
  image: grafana/grafana:latest
  ports: ["3000:3000"]
  environment:
    GF_SECURITY_ADMIN_PASSWORD: admin
```

### infra/prometheus.yml

```yaml
scrape_configs:
  - job_name: 'go-api'
    static_configs:
      - targets: ['backend:8080']
  - job_name: 'ml-service'
    static_configs:
      - targets: ['ml-service:8001']
  - job_name: 'workers'
    static_configs:
      - targets: ['workers:9808']  # celery prometheus exporter
```

### Алерты (infra/alerts.yml)

Добавить правила:
- `ProcessingJobStuck`: `time() - processing_jobs_updated_at > 900` (15 мин)
- `MLServiceDown`: `up{job="ml-service"} == 0`
- `QueueDepthHigh`: `celery_queue_length{queue="default"} > 50`
- `JobFailureRateHigh`: `rate(job_failures_total[5m]) / rate(jobs_total[5m]) > 0.1`

---

## Критические инварианты (проверять при каждом PR)

1. **Go API не вызывает ML Service напрямую** — только через очередь.
2. **FragmentMetrics.INSERT использует `ON CONFLICT DO NOTHING`** — идемпотентность.
3. **Report.INSERT использует `ON CONFLICT DO NOTHING`** — идемпотентность.
4. **pre-signed upload URL не хранится в БД** — генерируется по запросу, TTL 15 мин.
5. **pre-signed download URL не хранится в БД** — генерируется по запросу, TTL 1 час.
6. **ML Inference Service работает через внутренний MinIO URI** — без pre-signed.
7. **Сравнение P80 между BlastEvent с разными `calibration_method` → предупреждение.**
8. **Сравнение P80 между BlastEvent с разными `model_version_id` → предупреждение.**
9. **OCR confidence < 0.7 → job status = NEEDS_REVIEW**, не FAILED.
10. **audit_logs — append-only**, никаких UPDATE/DELETE.

---

## Порядок реализации (рекомендуемый)

```
Фаза 0 (infra)         → 1 день
Фаза 1 (migrations)    → 1 день
Фаза 2 (Go API)        → 4–5 дней
Фаза 3 (ML Service)    → 2 дня
Фаза 4 (Workers)       → 3–4 дня
Фаза 5 (Flutter)       → 5–7 дней
Фаза 6 (Integration)   → 2 дня
Фаза 7 (Observability) → 1 день
```

**Минимальный working demo (без Flutter):**
Фаза 0 → 1 → 2 (auth + jobs) → 3 → 4 (segmentation task) — ~8 дней.
