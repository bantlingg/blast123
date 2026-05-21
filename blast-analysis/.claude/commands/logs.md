Show recent logs from all background services.

```bash
echo "=== Go API (last 30 lines) ==="
# Go API writes to stdout — check its process
pgrep -a -f "go run cmd/api" || echo "Go API not running"

echo ""
echo "=== ML Service (last 30 lines) ==="
tail -30 /tmp/ml-service.log 2>/dev/null || echo "No ml-service log"

echo ""
echo "=== Celery (last 30 lines) ==="
tail -30 /tmp/celery.log 2>/dev/null || echo "No celery log"
```
