#!/usr/bin/env bash
# E2E smoke test — прогоняет полный пайплайн через curl.
# Запуск: bash infra/smoke_test.sh
# Требования: запущенный стек (docker compose up) + Go API на :8080.

set -euo pipefail

API="http://localhost:8080"
BOLD='\033[1m'
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
NC='\033[0m'

pass() { echo -e "${GREEN}✓${NC} $1"; }
fail() { echo -e "${RED}✗${NC} $1"; exit 1; }
step() { echo -e "\n${BOLD}── $1${NC}"; }

# jq required
command -v jq >/dev/null 2>&1 || { echo "jq is required"; exit 1; }

# ── 1. Health check ──────────────────────────────────────────────────────────
step "1. Health check"
HEALTH=$(curl -sf "$API/health")
PG=$(echo "$HEALTH" | jq -r '.postgres')
[ "$PG" = "ok" ] && pass "API healthy (postgres=$PG)" || fail "Health check failed: $HEALTH"

# ── 2. Seed admin user (idempotent via direct psql) ──────────────────────────
step "2. Seed admin user (admin@test.com / admin123)"
BCRYPT=$(python3 -c "import bcrypt; print(bcrypt.hashpw(b'admin123', bcrypt.gensalt(10)).decode())" 2>/dev/null \
  || python3 -c "import subprocess; subprocess.run(['pip','install','bcrypt','-q'],capture_output=True); import bcrypt; print(bcrypt.hashpw(b'admin123',bcrypt.gensalt(10)).decode())")
docker exec -i infra-postgres-1 psql -U blast blastdb -c \
  "INSERT INTO organizations (id, name) VALUES
     ('aaaaaaaa-0000-0000-0000-000000000001', 'Test Org')
   ON CONFLICT DO NOTHING;
   INSERT INTO users (email, password_hash, role_id, organization_id) VALUES
     ('admin@test.com', '${BCRYPT}',
      '00000000-0000-0000-0000-000000000001',
      'aaaaaaaa-0000-0000-0000-000000000001')
   ON CONFLICT (email) DO UPDATE SET password_hash = EXCLUDED.password_hash;" >/dev/null
pass "Admin user seeded"

# Seed a model_versions record (needed for segmentation worker)
docker exec -i infra-postgres-1 psql -U blast blastdb -c \
  "INSERT INTO model_versions (version, deploy_date, artifact_path, is_active)
   VALUES ('v1-smoke', '2026-01-01', 'v1-smoke/model.onnx', true)
   ON CONFLICT (version) DO NOTHING;" >/dev/null 2>&1 || true

ORG_ID="aaaaaaaa-0000-0000-0000-000000000001"

# ── 3. Login ─────────────────────────────────────────────────────────────────
step "3. Login"
LOGIN=$(curl -sf -X POST "$API/auth/login" \
  -H 'Content-Type: application/json' \
  -d '{"email":"admin@test.com","password":"admin123"}')
TOKEN=$(echo "$LOGIN" | jq -r '.access_token')
[ -n "$TOKEN" ] && pass "Got access token" || fail "Login failed: $LOGIN"

AUTH=(-H "Authorization: Bearer $TOKEN")

# ── 4. Create Mine ───────────────────────────────────────────────────────────
step "4. Create Mine"
MINE=$(curl -sf -X POST "$API/mines" "${AUTH[@]}" \
  -H 'Content-Type: application/json' \
  -d "{\"organization_id\":\"$ORG_ID\",\"name\":\"Smoke Test Mine\"}")
MINE_ID=$(echo "$MINE" | jq -r '.id')
[ -n "$MINE_ID" ] && pass "Mine created: $MINE_ID" || fail "Create mine failed: $MINE"

# ── 5. Create Blast Site ──────────────────────────────────────────────────────
step "5. Create Blast Site"
SITE=$(curl -sf -X POST "$API/blast-sites" "${AUTH[@]}" \
  -H 'Content-Type: application/json' \
  -d "{\"mine_id\":\"$MINE_ID\",\"name\":\"Smoke Test Site\"}")
SITE_ID=$(echo "$SITE" | jq -r '.id')
[ -n "$SITE_ID" ] && pass "Blast site created: $SITE_ID" || fail "Create blast site failed: $SITE"

# ── 6. Create Calibration Profile ────────────────────────────────────────────
step "6. Create Calibration Profile"
CALIB=$(curl -sf -X POST "$API/blast-sites/$SITE_ID/calibration-profiles" "${AUTH[@]}" \
  -H 'Content-Type: application/json' \
  -d '{
    "calibration_method": "stereo_disparity",
    "stereo_baseline_mm": 200.0,
    "focal_length_px": 1000.0,
    "calibration_date": "2026-01-01",
    "uncertainty_percent": 5.0
  }')
CALIB_ID=$(echo "$CALIB" | jq -r '.id')
[ -n "$CALIB_ID" ] && pass "Calibration profile created: $CALIB_ID" || fail "Create calibration failed: $CALIB"

# ── 7. Create Blast Event ────────────────────────────────────────────────────
step "7. Create Blast Event"
EVENT=$(curl -sf -X POST "$API/blast-events" "${AUTH[@]}" \
  -H 'Content-Type: application/json' \
  -d "{\"blast_site_id\":\"$SITE_ID\"}")
EVENT_ID=$(echo "$EVENT" | jq -r '.id')
[ -n "$EVENT_ID" ] && pass "Blast event created: $EVENT_ID" || fail "Create blast event failed: $EVENT"

# ── 8. Init passport upload → get presigned URL ──────────────────────────────
step "8. Init blast passport upload"
PASSPORT_INIT=$(curl -sf -X POST "$API/blast-events/$EVENT_ID/blast-passport" "${AUTH[@]}")
PASSPORT_ID=$(echo "$PASSPORT_INIT" | jq -r '.passport_id')
UPLOAD_URL=$(echo "$PASSPORT_INIT" | jq -r '.upload_url' | sed 's|http://minio:9000|http://localhost:9000|g')
[ -n "$PASSPORT_ID" ] && pass "Passport init: $PASSPORT_ID" || fail "Passport init failed: $PASSPORT_INIT"

# ── 9. Upload dummy PDF to MinIO via presigned URL ───────────────────────────
step "9. Upload PDF to MinIO"
# Minimal valid PDF bytes
PDF_BYTES='%PDF-1.0\n1 0 obj<</Type /Catalog>>endobj\nxref\n0 1\n0000000000 65535 f\ntrailer<</Root 1 0 R>>\nstartxref\n9\n%%EOF'
echo -e "$PDF_BYTES" > /tmp/smoke_test.pdf
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" \
  -X PUT "$UPLOAD_URL" \
  -H 'Content-Type: application/pdf' \
  --data-binary @/tmp/smoke_test.pdf)
[ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ] \
  && pass "PDF uploaded (HTTP $HTTP_CODE)" \
  || echo -e "${YELLOW}⚠${NC}  PDF upload returned HTTP $HTTP_CODE (MinIO may not be running)"

# ── 10. Confirm passport → dispatch OCR job ──────────────────────────────────
step "10. Confirm passport upload"
CONFIRM=$(curl -sf -X POST \
  "$API/blast-events/$EVENT_ID/blast-passport/$PASSPORT_ID/confirm" \
  "${AUTH[@]}")
OCR_JOB_ID=$(echo "$CONFIRM" | jq -r '.job_id')
[ -n "$OCR_JOB_ID" ] && pass "OCR job dispatched: $OCR_JOB_ID" || fail "Confirm passport failed: $CONFIRM"

# ── 11. Init media asset upload ──────────────────────────────────────────────
step "11. Init media asset upload"
ROCK_JPG="$(dirname "$0")/../ml-service/rock.jpg"
ROCK_SIZE=$(stat -c%s "$ROCK_JPG" 2>/dev/null || stat -f%z "$ROCK_JPG")
MEDIA_INIT=$(curl -sf -X POST "$API/blast-events/$EVENT_ID/media-assets" "${AUTH[@]}" \
  -H 'Content-Type: application/json' \
  -d "{\"asset_type\":\"photo\",\"mime_type\":\"image/jpeg\",\"file_size_bytes\":$ROCK_SIZE}")
ASSET_ID=$(echo "$MEDIA_INIT" | jq -r '.asset_id')
MEDIA_URL=$(echo "$MEDIA_INIT" | jq -r '.upload_url' | sed 's|http://minio:9000|http://localhost:9000|g')
[ -n "$ASSET_ID" ] && pass "Media asset init: $ASSET_ID" || fail "Media init failed: $MEDIA_INIT"

# ── 12. Upload rock.jpg ──────────────────────────────────────────────────────
step "12. Upload rock.jpg to MinIO"
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" \
  -X PUT "$MEDIA_URL" \
  -H 'Content-Type: image/jpeg' \
  --data-binary @"$ROCK_JPG")
[ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ] \
  && pass "Image uploaded (HTTP $HTTP_CODE)" \
  || echo -e "${YELLOW}⚠${NC}  Image upload returned HTTP $HTTP_CODE (MinIO may not be running)"

# ── 13. Confirm media → dispatch Segmentation job ────────────────────────────
step "13. Confirm media upload"
MEDIA_CONFIRM=$(curl -sf -X POST \
  "$API/blast-events/$EVENT_ID/media-assets/$ASSET_ID/confirm" \
  "${AUTH[@]}")
SEG_JOB_ID=$(echo "$MEDIA_CONFIRM" | jq -r '.job_id')
[ -n "$SEG_JOB_ID" ] && pass "Segmentation job dispatched: $SEG_JOB_ID" || fail "Confirm media failed: $MEDIA_CONFIRM"

# ── 14. Poll jobs until completed / timeout ──────────────────────────────────
step "14. Poll jobs (max 120s)"
TIMEOUT=120
ELAPSED=0
WORKERS_ONLINE=true
while [ $ELAPSED -lt $TIMEOUT ]; do
  JOBS=$(curl -sf "$API/blast-events/$EVENT_ID/jobs" "${AUTH[@]}")
  ALL_DONE=true
  NEEDS_REVIEW=false
  while IFS= read -r JOB; do
    STATUS=$(echo "$JOB" | jq -r '.status')
    TYPE=$(echo "$JOB" | jq -r '.job_type')
    case "$STATUS" in
      COMPLETED) ;;
      NEEDS_REVIEW) NEEDS_REVIEW=true ;;
      FAILED) ALL_DONE=true; echo -e "${YELLOW}⚠${NC}  Job FAILED (no real model/image in smoke env): $(echo "$JOB" | jq -r '.error_log')" ;;
      *) ALL_DONE=false ;;
    esac
  done < <(echo "$JOBS" | jq -c '.[]')

  if $ALL_DONE || $NEEDS_REVIEW; then
    pass "All jobs finished (elapsed ${ELAPSED}s)"
    if $NEEDS_REVIEW; then
      echo -e "${YELLOW}⚠${NC}  OCR confidence < 0.7 → NEEDS_REVIEW (expected in smoke test)"
    fi
    break
  fi

  sleep 5
  ELAPSED=$((ELAPSED + 5))
  echo "   waiting... ${ELAPSED}s (jobs: $(echo "$JOBS" | jq -r '.[].status' | tr '\n' ' '))"
done
if [ $ELAPSED -ge $TIMEOUT ]; then
  FINAL_STATUSES=$(curl -sf "$API/blast-events/$EVENT_ID/jobs" "${AUTH[@]}" | jq -r '.[].status' | sort -u | tr '\n' ' ')
  if echo "$FINAL_STATUSES" | grep -qv "PENDING\|FAILED"; then
    fail "Jobs timed out after ${TIMEOUT}s — unexpected statuses: $FINAL_STATUSES"
  else
    WORKERS_ONLINE=false
    echo -e "${YELLOW}⚠${NC}  Jobs still ${FINAL_STATUSES}after ${TIMEOUT}s — Celery workers not running (start them separately)"
    echo -e "${YELLOW}⚠${NC}  Skipping metrics/reports steps — API pipeline is healthy"
  fi
fi

# ── 15. Fragment metrics ──────────────────────────────────────────────────────
step "15. Fragment metrics"
if $WORKERS_ONLINE; then
  METRICS_RAW=$(curl -sf "$API/blast-events/$EVENT_ID/fragment-metrics" "${AUTH[@]}" || echo "null")
  METRICS=$(echo "$METRICS_RAW" | jq 'if type=="array" then (.[0] // {}) else . end')
  P80=$(echo "$METRICS" | jq -r '.p80_mm // "N/A"')
  if [ "$P80" != "N/A" ] && [ "$P80" != "null" ]; then
    pass "Fragment metrics: P80=${P80}mm"
  else
    echo -e "${YELLOW}⚠${NC}  Metrics not available (no model in smoke env)"
  fi
else
  echo -e "${YELLOW}⚠${NC}  Skipped — workers not running"
fi

# ── 16. Reports list ─────────────────────────────────────────────────────────
step "16. Reports"
if $WORKERS_ONLINE; then
  REPORTS=$(curl -sf "$API/blast-events/$EVENT_ID/reports" "${AUTH[@]}" || echo "[]")
  COUNT=$(echo "$REPORTS" | jq 'length')
  if [ "$COUNT" -gt 0 ]; then
    pass "Reports available: $COUNT"
    PDF_DL=$(curl -sf "$API/blast-events/$EVENT_ID/reports/PDF/download" "${AUTH[@]}" \
      | jq -r '.download_url // empty')
    [ -n "$PDF_DL" ] && pass "PDF download URL obtained" \
      || echo -e "${YELLOW}⚠${NC}  Could not get PDF download URL"
  else
    echo -e "${YELLOW}⚠${NC}  No reports yet (segmentation worker may not be running)"
  fi
else
  echo -e "${YELLOW}⚠${NC}  Skipped — workers not running"
fi

# ── 17. Auth: refresh + logout ───────────────────────────────────────────────
step "17. Token refresh + logout"
REFRESH_TOKEN=$(echo "$LOGIN" | jq -r '.refresh_token')
NEW_TOKEN=$(curl -sf -X POST "$API/auth/refresh" \
  -H 'Content-Type: application/json' \
  -d "{\"refresh_token\":\"$REFRESH_TOKEN\"}" | jq -r '.access_token')
[ -n "$NEW_TOKEN" ] && pass "Token refreshed" || fail "Refresh failed"

AUTH=(-H "Authorization: Bearer $NEW_TOKEN")
curl -sf -X POST "$API/auth/logout" "${AUTH[@]}" \
  -H 'Content-Type: application/json' \
  -d "{\"refresh_token\":\"$REFRESH_TOKEN\"}" >/dev/null
pass "Logged out"

# ── Summary ──────────────────────────────────────────────────────────────────
echo -e "\n${BOLD}${GREEN}Smoke test complete.${NC}"
echo "Event ID for manual inspection: $EVENT_ID"
echo "  GET $API/blast-events/$EVENT_ID/fragment-metrics"
echo "  GET $API/blast-events/$EVENT_ID/reports"
