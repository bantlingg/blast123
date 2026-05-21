Run goose database migrations up to the latest version.

```bash
export PATH="/home/zov/go/bin:/home/zov/go-install/go/bin:$PATH"
export GOOSE_DRIVER=postgres
export GOOSE_DBSTRING="postgres://blast:blast_secret@localhost:5432/blastdb?sslmode=disable"
goose -dir infra/migrations up
```
