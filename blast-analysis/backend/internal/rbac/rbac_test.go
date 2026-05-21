package rbac

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"

	"blast-analysis/backend/internal/auth"
)

// permChecker builds a Checker with a pre-populated cache (no DB needed).
func permChecker(rolePerms map[string][]string) *Checker {
	cache := make(map[string]map[string]bool)
	for role, perms := range rolePerms {
		cache[role] = make(map[string]bool)
		for _, p := range perms {
			cache[role][p] = true
		}
	}
	return &Checker{cache: cache}
}

func TestPermissionMatrix(t *testing.T) {
	adminID := "admin-role-id"
	engineerID := "engineer-role-id"

	c := permChecker(map[string][]string{
		adminID: {
			"mines.create",
			"users.create",
			"blast_sites.create",
			"blast_sites.members.add",
			"media_assets.upload",
			"blast_passports.create",
			"blast_passports.update",
			"reports.view",
			"reports.export",
			"recommendations.view",
			"roles.assign",
		},
		engineerID: {
			"media_assets.upload",
			"blast_passports.create",
			"blast_passports.update",
		},
	})

	adminPerms := []string{"mines.create", "users.create", "reports.view", "roles.assign"}
	for _, perm := range adminPerms {
		if !c.Has(adminID, perm) {
			t.Errorf("admin should have %q", perm)
		}
	}

	engineerForbidden := []string{"mines.create", "users.create", "roles.assign", "reports.export"}
	for _, perm := range engineerForbidden {
		if c.Has(engineerID, perm) {
			t.Errorf("blasting_engineer should NOT have %q", perm)
		}
	}

	if !c.Has(engineerID, "media_assets.upload") {
		t.Error("blasting_engineer should have media_assets.upload")
	}
}

func TestMiddleware403(t *testing.T) {
	roleID := "limited-role"
	c := permChecker(map[string][]string{
		roleID: {"read.something"},
	})

	mw := c.Middleware("write.something")
	handler := mw(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusOK)
	}))

	req := httptest.NewRequest(http.MethodPost, "/resource", nil)
	ctx := context.WithValue(req.Context(), auth.ClaimsKey, &auth.Claims{RoleID: roleID})
	req = req.WithContext(ctx)

	rec := httptest.NewRecorder()
	handler.ServeHTTP(rec, req)

	if rec.Code != http.StatusForbidden {
		t.Errorf("expected 403, got %d", rec.Code)
	}
}

func TestMiddleware403NoClaims(t *testing.T) {
	c := permChecker(map[string][]string{})
	mw := c.Middleware("any.perm")
	handler := mw(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusOK)
	}))

	req := httptest.NewRequest(http.MethodGet, "/", nil) // no claims in context
	rec := httptest.NewRecorder()
	handler.ServeHTTP(rec, req)

	if rec.Code != http.StatusForbidden {
		t.Errorf("expected 403 with no claims, got %d", rec.Code)
	}
}
