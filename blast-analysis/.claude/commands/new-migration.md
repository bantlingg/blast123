Create a new goose SQL migration. Usage: /new-migration <name>

Replace <name> with the migration name, e.g.: /new-migration add_sites_index

```bash
export PATH="/home/zov/go/bin:/home/zov/go-install/go/bin:$PATH"
export GOOSE_DRIVER=postgres
export GOOSE_DBSTRING="postgres://blast:blast_secret@localhost:5432/blastdb?sslmode=disable"
goose -dir infra/migrations create "$ARGUMENTS" sql
echo "Created migration. Edit it in infra/migrations/, then run /migrate"
```
