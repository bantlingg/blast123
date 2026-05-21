Build and vet the Go backend.

```bash
export PATH="/home/zov/go-install/go/bin:/home/zov/go/bin:$PATH"
export GOPATH="/home/zov/go"
cd backend
echo "--- go vet ---"
go vet ./...
echo "--- go build ---"
go build ./...
echo "Build OK"
```
