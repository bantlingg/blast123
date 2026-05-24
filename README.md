# Blast Fragmentation Analysis System

Система автоматического анализа фрагментации горной породы после взрывных работ.

Планшетное приложение (Android) для работы в условиях шахты → Go API → Python Celery workers → ML inference (YOLOv8-seg ONNX) → PDF/CSV отчёты.

---

## Архитектура

```
flutter-app/     Android/Web/Linux планшетный клиент (offline-capable)
backend/         Go 1.22 REST API — chi, JWT RS256, RBAC, pre-signed URLs
workers/         Python Celery — OCR паспортов взрывных работ, сегментация, отчёты
ml-service/      Python FastAPI — YOLOv8-seg ONNX inference (порт 8001)
infra/           Docker Compose, PostgreSQL/PostGIS, Redis, MinIO, Prometheus, Grafana
```

### Порты сервисов

| Сервис          | Порт      | Доступ                                   |
|-----------------|-----------|------------------------------------------|
| Go API          | 8080      | JWT Bearer                               |
| ML Service      | 8001      | только internal                          |
| PostgreSQL      | 5432      | blast / blast_secret                     |
| Redis           | 6379      | —                                        |
| MinIO API       | 9000      | minioadmin / minioadmin_secret           |
| MinIO Console   | 9001      | minioadmin / minioadmin_secret           |
| Prometheus      | 9090      | —                                        |
| Grafana         | 3000      | admin / admin                            |
| Celery exporter | 9808      | —                                        |

---

## Требования

| Инструмент      | Версия     | Установка                                              |
|-----------------|------------|--------------------------------------------------------|
| Docker + Compose| 24+        | https://docs.docker.com/engine/install/                |
| Go              | 1.22+      | https://go.dev/dl/                                     |
| Python          | 3.11+      | https://www.python.org/downloads/                      |
| Flutter SDK     | 3.44+      | https://docs.flutter.dev/get-started/install           |
| goose           | latest     | `go install github.com/pressly/goose/v3/cmd/goose@latest` |
| jq              | любая      | `apt install jq` / `brew install jq`                   |
| OpenSSL         | любая      | обычно уже установлен                                  |

---

## Быстрый старт

### 1. Клонирование

```bash
git clone <repo-url>
cd blast-analysis
```

### 2. Инфраструктура (Postgres, Redis, MinIO, Prometheus, Grafana)

```bash
cd infra
docker compose -f docker-compose.yml up -d
```

Дождитесь, пока все сервисы пройдут healthcheck:

```bash
docker compose -f docker-compose.yml ps
# все должны быть "healthy"
```

### 3. MinIO бакеты (один раз)

```bash
bash infra/minio-init.sh
```

Создаёт бакеты: `blast-passports`, `media-assets`, `segmentation-artifacts`, `reports`, `ml-models`.

### 4. Миграции базы данных

```bash
export GOOSE_DRIVER=postgres
export GOOSE_DBSTRING="postgres://blast:blast_secret@localhost:5432/blastdb?sslmode=disable"
goose -dir infra/migrations up
```

### 5. RSA ключи для JWT (один раз)

```bash
mkdir -p keys
openssl genrsa -out keys/private.pem 2048
openssl rsa -in keys/private.pem -pubout -out keys/public.pem
```

### 6. Go Backend API

```bash
cd backend
cp .env.example .env   # при необходимости отредактируйте
source .env
go run cmd/api/main.go
```

API доступен на `http://localhost:8080`. Проверка: `curl http://localhost:8080/health`.

### 7. ML Inference Service

```bash
cd ml-service
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --host 0.0.0.0 --port 8001
```

Проверка: `curl http://localhost:8001/health`.

### 8. Celery Workers

```bash
cd workers
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt

# Переменные окружения
export DATABASE_URL="postgres://blast:blast_secret@localhost:5432/blastdb?sslmode=disable"
export REDIS_URL="redis://localhost:6379/0"
export MINIO_ENDPOINT="localhost:9000"
export MINIO_ACCESS_KEY="minioadmin"
export MINIO_SECRET_KEY="minioadmin_secret"
export MINIO_USE_SSL="false"
export ML_SERVICE_URL="http://localhost:8001"
export LLM_PROVIDER="ollama"          # или "openai" / "anthropic"
export OLLAMA_URL="http://localhost:11434"

celery -A app.celery_app worker --loglevel=info -Q default,dlq
```

---

## Flutter App

### Требования

- Flutter SDK 3.44+ (`flutter --version`)
- Android SDK / эмулятор / физический Android планшет

### Запуск

```bash
cd flutter-app

# Первый запуск — получить зависимости
flutter pub get

# Запуск на подключённом устройстве или эмуляторе
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080

# Linux desktop
flutter run -d linux --dart-define=API_BASE_URL=http://localhost:8080

# Web
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8080
```

> `10.0.2.2` — стандартный адрес хост-машины из Android эмулятора.
> Для физического устройства укажите локальный IP вашей машины.

### Сборка APK

```bash
cd flutter-app
flutter build apk --release \
  --dart-define=API_BASE_URL=http://<SERVER_IP>:8080
# APK: build/app/outputs/flutter-apk/app-release.apk
```

### Кодогенерация (Drift + Riverpod)

Запускать после изменения Drift-таблиц или Freezed-моделей:

```bash
cd flutter-app
dart run build_runner build --delete-conflicting-outputs
```

---

## Запуск через Docker (dev override)

Запускает backend, ML service и workers в контейнерах с hot-reload:

```bash
# Убедитесь, что ключи уже созданы (шаг 5)
cd infra
docker compose -f docker-compose.yml -f docker-compose.dev.yml up --build
```

---

## Тесты

### Go

```bash
cd backend
go test ./...
```

### Python workers

```bash
cd workers
python -m pytest
```

### Python ML service

```bash
cd ml-service
python -m pytest
```

### E2E Smoke Test

Проверяет полный pipeline: логин → создание события → загрузка паспорта → загрузка медиа → dispatch jobs → метрики → отчёты.

**Требования:** запущенный стек (шаги 2–8), `jq`.

```bash
bash infra/smoke_test.sh
```

Пример вывода:

```
── 1. Health check
✓ API healthy (postgres=ok)
── 3. Login
✓ Got access token
── 7. Create Blast Event
✓ Blast event created: 550e8400-...
...
Smoke test complete.
```

---

## Переменные окружения

Все переменные задаются в `backend/.env` (скопировать из `backend/.env.example`):

| Переменная            | Описание                                      | Пример                                        |
|-----------------------|-----------------------------------------------|-----------------------------------------------|
| `DATABASE_URL`        | PostgreSQL connection string                  | `postgres://blast:blast_secret@localhost:5432/blastdb?sslmode=disable` |
| `REDIS_URL`           | Redis URL                                     | `redis://localhost:6379/0`                    |
| `MINIO_ENDPOINT`      | MinIO хост:порт                               | `localhost:9000`                              |
| `MINIO_ACCESS_KEY`    | MinIO access key                              | `minioadmin`                                  |
| `MINIO_SECRET_KEY`    | MinIO secret key                              | `minioadmin_secret`                           |
| `MINIO_USE_SSL`       | TLS для MinIO                                 | `false`                                       |
| `JWT_PRIVATE_KEY_PATH`| Путь к RSA private key                        | `../keys/private.pem`                         |
| `JWT_PUBLIC_KEY_PATH` | Путь к RSA public key                         | `../keys/public.pem`                          |
| `SERVER_PORT`         | Порт Go API                                   | `8080`                                        |
| `ML_SERVICE_URL`      | URL ML inference service (только для workers) | `http://localhost:8001`                       |
| `LLM_PROVIDER`        | OCR провайдер: `ollama` / `openai` / `anthropic` | `ollama`                               |
| `OLLAMA_URL`          | URL Ollama (если `LLM_PROVIDER=ollama`)       | `http://localhost:11434`                      |

---

## Роли и права

| Роль                | Права                                                                        |
|---------------------|------------------------------------------------------------------------------|
| `admin`             | Все права                                                                    |
| `blasting_engineer` | Создание/изменение паспортов, просмотр и экспорт отчётов, рекомендации       |
| `mine_surveyor`     | Загрузка медиа, просмотр и экспорт отчётов                                   |

Права проверяются по строковому имени (например `media_assets.upload`), не по роли напрямую.

---

## Observability

- **Prometheus**: `http://localhost:9090`
- **Grafana**: `http://localhost:3000` (admin / admin)
  - Дашборды: Go API latency, ML inference time, Celery queue depth, job failure rate
- **Алерты** (`infra/alerts.yml`):
  - `ProcessingJobStuck` — задача висит > 15 мин
  - `MLServiceDown` — ML service недоступен
  - `QueueDepthHigh` — очередь Celery > 50 задач
  - `JobFailureRateHigh` — процент ошибок > 10% за 5 мин

---

## Критические инварианты

Нарушение любого из них ломает корректность данных:

1. **Go API не вызывает ML Service напрямую** — только через Redis очередь.
2. `fragment_metrics` INSERT использует `ON CONFLICT DO NOTHING` — идемпотентность.
3. `reports` INSERT использует `ON CONFLICT DO NOTHING` — идемпотентность.
4. **Pre-signed URL никогда не хранится в БД** — генерируется на лету, TTL 15 мин (upload) / 1 ч (download).
5. ML Service читает MinIO напрямую через internal URI, без pre-signed.
6. OCR confidence < 0.7 → статус задачи `NEEDS_REVIEW`, не `FAILED`.
7. `audit_logs` — только INSERT, никогда UPDATE/DELETE.
8. Сравнение P80 между событиями с разными `calibration_method` или `model_version_id` → предупреждение пользователю.

---

## Структура репозитория

```
blast-analysis/
├── backend/             Go API (chi, JWT RS256, RBAC, sqlc)
│   ├── cmd/api/main.go
│   └── internal/
│       ├── auth/        JWT issue/parse, middleware
│       ├── config/      env vars
│       ├── db/          pgxpool
│       ├── handler/     HTTP handlers
│       ├── queue/       Celery wire format → Redis LPUSH
│       ├── rbac/        in-memory permission cache
│       ├── sqlc/        auto-generated queries
│       └── storage/     MinIO presigned URLs
├── workers/             Python Celery
│   └── app/
│       ├── tasks/       ocr.py, segmentation.py
│       └── services/    metrics.py, disparity.py, report.py, llm_ocr.py
├── ml-service/          Python FastAPI + ONNX
│   └── app/             model.py, routes.py, schemas.py
├── flutter-app/         Flutter tablet app
│   └── lib/
│       ├── core/        api, auth, db (Drift), connectivity
│       └── features/    auth, mine, blast_event, blast_passport,
│                        media_upload, jobs, metrics, reports
├── infra/
│   ├── docker-compose.yml
│   ├── docker-compose.dev.yml
│   ├── migrations/      17 goose SQL migrations
│   ├── prometheus.yml
│   ├── alerts.yml
│   ├── minio-init.sh
│   └── smoke_test.sh
└── keys/                RSA keypair для JWT (gitignored)
```
