Check health of all running services.

```bash
echo "=== Go API ===" && curl -s http://localhost:8080/health | python3 -m json.tool
echo ""
echo "=== ML Service ===" && curl -s http://localhost:8001/health | python3 -m json.tool
echo ""
echo "=== Containers ===" && sg docker -c "docker ps --format 'table {{.Names}}\t{{.Status}}'"
echo ""
echo "=== DB tables ===" && sg docker -c "docker exec infra-postgres-1 psql -U blast -d blastdb -c 'SELECT count(*) as tables FROM pg_tables WHERE schemaname=\'public\';'"
echo ""
echo "=== Celery queue depth ===" && sg docker -c "docker exec infra-redis-1 redis-cli llen celery"
```
