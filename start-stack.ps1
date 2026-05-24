# Blast Analysis — Full Stack Startup Script
# Run from X:\blast-analysis directory

param(
    [switch]$SkipDocker,
    [switch]$SkipMigrations
)

$ErrorActionPreference = "Stop"
$ROOT = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Host "=== Blast Analysis Stack Startup ===" -ForegroundColor Cyan

# 1. Docker Compose
if (-not $SkipDocker) {
    Write-Host "`n[1/6] Starting Docker services..." -ForegroundColor Yellow
    $compose = Get-Command "docker" -ErrorAction SilentlyContinue
    if (-not $compose) {
        Write-Host "  Docker not found in PATH. Start Docker Desktop manually first." -ForegroundColor Red
        Write-Host "  Then re-run this script or use -SkipDocker if already running." -ForegroundColor Red
    } else {
        docker compose -f "$ROOT\infra\docker-compose.yml" up -d
        Write-Host "  Waiting 15s for services to be healthy..." -ForegroundColor Gray
        Start-Sleep -Seconds 15
        Write-Host "  Docker services started." -ForegroundColor Green
    }
} else {
    Write-Host "[1/6] Skipping Docker (flag set)" -ForegroundColor Gray
}

# 2. MinIO buckets
Write-Host "`n[2/6] Initializing MinIO buckets..." -ForegroundColor Yellow
$minioInit = "$ROOT\infra\minio-init.sh"
if (Get-Command "bash" -ErrorAction SilentlyContinue) {
    bash $minioInit 2>&1 | Write-Host
} else {
    Write-Host "  bash not found, skipping MinIO init (run manually: bash infra/minio-init.sh)" -ForegroundColor Gray
}

# 3. DB Migrations
if (-not $SkipMigrations) {
    Write-Host "`n[3/6] Running database migrations..." -ForegroundColor Yellow
    $goose = Get-Command "goose" -ErrorAction SilentlyContinue
    if (-not $goose) {
        Write-Host "  goose not installed. Install with: go install github.com/pressly/goose/v3/cmd/goose@latest" -ForegroundColor Red
    } else {
        $env:GOOSE_DRIVER = "postgres"
        $env:GOOSE_DBSTRING = "postgres://blast:blast_secret@localhost:5432/blastdb?sslmode=disable"
        goose -dir "$ROOT\infra\migrations" up
        Write-Host "  Migrations applied." -ForegroundColor Green
    }
}

# 4. JWT keys
Write-Host "`n[4/6] Checking JWT keys..." -ForegroundColor Yellow
if (-not (Test-Path "$ROOT\keys\private.pem")) {
    if (Get-Command "openssl" -ErrorAction SilentlyContinue) {
        New-Item -ItemType Directory -Force "$ROOT\keys" | Out-Null
        openssl genrsa -out "$ROOT\keys\private.pem" 2048 2>&1
        openssl rsa -in "$ROOT\keys\private.pem" -pubout -out "$ROOT\keys\public.pem" 2>&1
        Write-Host "  JWT keys generated." -ForegroundColor Green
    } else {
        Write-Host "  openssl not found. Keys required for JWT auth." -ForegroundColor Red
    }
} else {
    Write-Host "  JWT keys already exist." -ForegroundColor Green
}

Write-Host "`n=== Manual Steps ===" -ForegroundColor Cyan
Write-Host "Run each in a separate terminal:"
Write-Host ""
Write-Host "  # Go API (port 8080)"
Write-Host "  cd backend && go run cmd/api/main.go" -ForegroundColor White
Write-Host ""
Write-Host "  # ML Service (port 8001, uses CUDA)"
Write-Host "  cd ml-service && uvicorn app.main:app --port 8001" -ForegroundColor White
Write-Host ""
Write-Host "  # Celery Workers"
Write-Host "  cd workers && celery -A app.celery_app worker --loglevel=info -Q default,dlq" -ForegroundColor White
Write-Host ""
Write-Host "  # E2E Smoke Test (after all services up)"
Write-Host "  bash infra/smoke_test.sh" -ForegroundColor White
Write-Host ""
Write-Host "=== Flutter Builds ===" -ForegroundColor Cyan
Write-Host "  APK: flutter-app/build/app/outputs/flutter-apk/app-debug.apk"
Write-Host "  Web: Serve flutter-app/build/web/ with any static server"
Write-Host "       e.g.: python -m http.server 8888 --directory flutter-app/build/web/"
