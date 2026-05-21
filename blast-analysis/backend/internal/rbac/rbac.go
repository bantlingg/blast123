package rbac

import (
	"context"
	"net/http"
	"sync"

	"blast-analysis/backend/internal/auth"

	"github.com/jackc/pgx/v5/pgxpool"
)

type Checker struct {
	mu    sync.RWMutex
	cache map[string]map[string]bool // roleID -> set of permissions
	pool  *pgxpool.Pool
}

func NewChecker(pool *pgxpool.Pool) *Checker {
	return &Checker{
		cache: make(map[string]map[string]bool),
		pool:  pool,
	}
}

func (c *Checker) Load(ctx context.Context) error {
	rows, err := c.pool.Query(ctx, `
		SELECT r.id::text, p.name
		FROM role_permissions rp
		JOIN roles r ON r.id = rp.role_id
		JOIN permissions p ON p.id = rp.permission_id
	`)
	if err != nil {
		return err
	}
	defer rows.Close()

	m := make(map[string]map[string]bool)
	for rows.Next() {
		var roleID, perm string
		if err := rows.Scan(&roleID, &perm); err != nil {
			return err
		}
		if m[roleID] == nil {
			m[roleID] = make(map[string]bool)
		}
		m[roleID][perm] = true
	}

	c.mu.Lock()
	c.cache = m
	c.mu.Unlock()
	return nil
}

func (c *Checker) Has(roleID, permission string) bool {
	c.mu.RLock()
	defer c.mu.RUnlock()
	return c.cache[roleID][permission]
}

// Middleware returns a handler middleware that enforces a single permission.
func (c *Checker) Middleware(permission string) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			claims := auth.ClaimsFromContext(r.Context())
			if claims == nil || !c.Has(claims.RoleID, permission) {
				http.Error(w, "forbidden", http.StatusForbidden)
				return
			}
			next.ServeHTTP(w, r)
		})
	}
}
