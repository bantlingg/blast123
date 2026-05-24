# Blast Fragmentation Analysis System

## Quick start

```bash
# 1. Infrastructure (Postgres, Redis, MinIO, Prometheus, Grafana)
cd infra && ~/.local/bin/docker-compose -f docker-compose.yml up -d

# 2. MinIO buckets (run once)
bash infra/minio-init.sh

# 3. DB migrations
export GOOSE_DRIVER=postgres
export GOOSE_DBSTRING="postgres://blast:blast_secret@localhost:5432/blastdb?sslmode=disable"
goose -dir infra/migrations up

# 4. JWT keys (run once)
mkdir -p keys
openssl genrsa -out keys/private.pem 2048
openssl rsa -in keys/private.pem -pubout -out keys/public.pem

# 5. Go API
cd backend && source .env && go run cmd/api/main.go

# 6. ML Service
cd ml-service && source /tmp/ml_env.sh && uvicorn app.main:app --port 8001

# 7. Celery workers
cd workers && source /tmp/workers_env.sh && celery -A app.celery_app worker --loglevel=info -Q default,dlq
```

## Architecture

```
infra/              Docker Compose, goose migrations, MinIO init, Prometheus alerts
backend/            Go 1.22 API — chi router, JWT RS256, RBAC, pre-signed URLs
ml-service/         Python FastAPI — YOLO11-seg PyTorch inference via Ultralytics (port 8001)
workers/            Python Celery — OCR pipeline, segmentation pipeline, PDF/CSV reports
flutter-app/        Flutter tablet app — Android, offline-capable via Drift
keys/               RSA keypair for JWT (gitignored)
```

## Service ports

| Service    | Port | Credentials |
|------------|------|-------------|
| Go API     | 8080 | JWT Bearer  |
| ML Service | 8001 | internal only |
| Postgres   | 5432 | blast / blast_secret |
| Redis      | 6379 | — |
| MinIO API  | 9000 | minioadmin / minioadmin_secret |
| MinIO UI   | 9001 | minioadmin / minioadmin_secret |
| Prometheus | 9090 | — |
| Grafana    | 3000 | admin / admin |

## Go backend structure

```
backend/
  cmd/api/main.go              — entry point, chi router, graceful shutdown
  internal/
    auth/jwt.go                — RS256 JWT: IssueAccessToken, IssueRefreshToken, ParseAccessToken
    auth/middleware.go         — Bearer extraction, stores Claims in context via ClaimsKey
    config/config.go           — reads env vars, panics on missing required
    db/pool.go                 — pgxpool connection pool
    handler/auth.go            — POST /auth/login, POST /auth/refresh
    handler/health.go          — GET /health → checks postgres+redis+minio
    handler/blast_passports.go — InitUpload, ConfirmUpload (→ OCR job), ManualEntry
    handler/media_assets.go    — InitUpload, ConfirmUpload (→ SEGMENTATION job)
    handler/jobs.go            — GET /blast-events/{id}/jobs
    handler/reports.go         — GET /blast-events/{id}/reports, download presigned URL
    queue/queue.go             — Celery wire format via Redis LPUSH
    rbac/rbac.go               — loads role→permissions into memory cache, Middleware(perm)
    storage/minio.go           — UploadPresignedURL (15min), DownloadPresignedURL (1hr)
```

## Python workers structure

```
workers/app/
  celery_app.py               — Celery config: acks_late, reject_on_lost, retry 10s/30s/90s
  config.py                   — pydantic-settings from env
  db.py                       — get_conn() → psycopg sync connection
  storage.py                  — MinIO client helpers
  tasks/ocr.py                — downloads PDF, calls llm_ocr, updates blast_passports
  tasks/segmentation.py       — calls ML service, px→mm, P20/P50/P80, generates reports
  services/llm_ocr.py         — Ollama (default) / OpenAI / Anthropic — returns (fields, confidence)
  services/metrics.py         — Rosin-Rammler fit (scipy), numpy percentiles
  services/disparity.py       — px_to_mm: stereo_disparity / scale_bar / empirical
  services/report.py          — generate_pdf (reportlab), generate_csv
```

## Critical invariants — DO NOT violate

- Go API **never** calls ML Service directly — only enqueues via Redis (`queue.EnqueueSegmentation`).
- `fragment_metrics` INSERT uses `ON CONFLICT DO NOTHING` — must stay idempotent.
- `reports` INSERT uses `ON CONFLICT DO NOTHING` — must stay idempotent.
- Pre-signed URLs are **never** stored in DB — always generated on demand via `storage.UploadPresignedURL`.
- ML Service reads MinIO directly via internal URI — no pre-signed URLs.
- OCR confidence < 0.7 → job status = `NEEDS_REVIEW`, NOT `FAILED`.
- `audit_logs` is append-only — no UPDATE or DELETE ever.
- Comparing P80 across different `calibration_method` or `model_version_id` **must** show a warning to the user.

## Roles & RBAC

Roles: `admin`, `blasting_engineer`, `mine_surveyor`  
Permissions are checked by string name (e.g. `media_assets.upload`) — never hardcode role names in handler code.  
Seeded in `infra/migrations/00017_seed_roles.sql`.

## Key env vars (backend/.env)

```
DATABASE_URL=postgres://blast:blast_secret@localhost:5432/blastdb?sslmode=disable
REDIS_URL=redis://localhost:6379/0
MINIO_ENDPOINT=localhost:9000
MINIO_ACCESS_KEY=minioadmin
MINIO_SECRET_KEY=minioadmin_secret
JWT_PRIVATE_KEY_PATH=../keys/private.pem
JWT_PUBLIC_KEY_PATH=../keys/public.pem
ML_SERVICE_URL=http://localhost:8001
```

## Adding a new migration

```bash
export GOOSE_DRIVER=postgres
export GOOSE_DBSTRING="postgres://blast:blast_secret@localhost:5432/blastdb?sslmode=disable"
goose -dir infra/migrations create <name> sql   # creates 000XX_<name>.sql
# edit the file, then:
goose -dir infra/migrations up
```

## Adding a new API route

1. Add handler method in `backend/internal/handler/`
2. Register in `backend/cmd/api/main.go` with correct `perm("...")` middleware
3. Add permission name to `infra/migrations/00017_seed_roles.sql` (or new migration)
4. Run migration

## Running tests

```bash
# Go
cd backend && go test ./...

# Python workers (unit)
cd workers && python -m pytest

# Python ml-service
cd ml-service && python -m pytest
```

## Project Status (2026-05-21)

| Phase | Description | Status |
|-------|-------------|--------|
| 0 | Infrastructure (docker-compose, MinIO init, healthchecks) | ✅ Done |
| 1 | DB Migrations (17 goose files) | ✅ Done |
| 2 | Go Backend API (chi, JWT RS256, RBAC, pre-signed URLs, queue) | ✅ Done |
| 3 | ML Inference Service (FastAPI, ONNX, Prometheus) | ✅ Done |
| 4 | Python Workers (OCR + segmentation pipeline, all services) | ✅ Done |
| 5 | Flutter App | ✅ Done (metrics_screen, blast_site_screen added) |
| 6 | Integration tests & e2e smoke test | ✅ Done (test_idempotency.py + infra/smoke_test.sh) |
| 7 | Observability (prometheus.yml, alerts.yml, Grafana) | ✅ Done |

### Remaining work
- Start Celery workers to cover steps 15-16 of smoke test (metrics + reports require a running worker)
- CORS uses `go-chi/cors` with explicit `AllowedHeaders: [Authorization, Content-Type, X-Request-ID]`
