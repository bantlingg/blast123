#!/usr/bin/env bash
set -euo pipefail

MINIO_HOST="${MINIO_HOST:-localhost:9000}"
MINIO_USER="${MINIO_ACCESS_KEY:-minioadmin}"
MINIO_PASS="${MINIO_SECRET_KEY:-minioadmin_secret}"

mc alias set local "http://${MINIO_HOST}" "${MINIO_USER}" "${MINIO_PASS}"

buckets=(
  "blast-passports"
  "media-assets"
  "segmentation-artifacts"
  "reports"
  "ml-models"
)

for bucket in "${buckets[@]}"; do
  if mc ls "local/${bucket}" &>/dev/null; then
    echo "bucket ${bucket} already exists"
  else
    mc mb "local/${bucket}"
    echo "created bucket ${bucket}"
  fi
done
