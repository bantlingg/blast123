package auth_test

import (
	"context"
	"crypto/rand"
	"crypto/rsa"
	"crypto/x509"
	"encoding/pem"
	"os"
	"path/filepath"
	"testing"

	"blast-analysis/backend/internal/auth"

	"github.com/alicebob/miniredis/v2"
	"github.com/redis/go-redis/v9"
)

func generateTestKeys(t *testing.T) (privFile, pubFile string) {
	t.Helper()
	dir := t.TempDir()

	privKey, err := rsa.GenerateKey(rand.Reader, 2048)
	if err != nil {
		t.Fatalf("generate rsa key: %v", err)
	}

	privPEM := pem.EncodeToMemory(&pem.Block{
		Type:  "RSA PRIVATE KEY",
		Bytes: x509.MarshalPKCS1PrivateKey(privKey),
	})
	pubBytes, err := x509.MarshalPKIXPublicKey(&privKey.PublicKey)
	if err != nil {
		t.Fatalf("marshal public key: %v", err)
	}
	pubPEM := pem.EncodeToMemory(&pem.Block{
		Type:  "PUBLIC KEY",
		Bytes: pubBytes,
	})

	privFile = filepath.Join(dir, "private.pem")
	pubFile = filepath.Join(dir, "public.pem")
	if err := os.WriteFile(privFile, privPEM, 0600); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(pubFile, pubPEM, 0644); err != nil {
		t.Fatal(err)
	}
	return
}

func newTestManager(t *testing.T, rdb *redis.Client) *auth.Manager {
	t.Helper()
	privFile, pubFile := generateTestKeys(t)
	mgr, err := auth.NewManager(privFile, pubFile, rdb)
	if err != nil {
		t.Fatalf("NewManager: %v", err)
	}
	return mgr
}

func TestSignAndVerify(t *testing.T) {
	mgr := newTestManager(t, nil)

	const userID, roleID, orgID = "user-123", "role-abc", "org-xyz"
	token, err := mgr.IssueAccessToken(userID, roleID, orgID)
	if err != nil {
		t.Fatalf("IssueAccessToken: %v", err)
	}

	claims, err := mgr.ParseAccessToken(token)
	if err != nil {
		t.Fatalf("ParseAccessToken: %v", err)
	}
	if claims.UserID != userID {
		t.Errorf("UserID: got %q, want %q", claims.UserID, userID)
	}
	if claims.RoleID != roleID {
		t.Errorf("RoleID: got %q, want %q", claims.RoleID, roleID)
	}
	if claims.OrgID != orgID {
		t.Errorf("OrgID: got %q, want %q", claims.OrgID, orgID)
	}
}

func TestRefreshRotation(t *testing.T) {
	mr := miniredis.RunT(t)
	rdb := redis.NewClient(&redis.Options{Addr: mr.Addr()})
	mgr := newTestManager(t, rdb)

	ctx := context.Background()
	const userID = "user-rotate"

	refresh1, err := mgr.IssueRefreshToken(ctx, userID)
	if err != nil {
		t.Fatalf("IssueRefreshToken: %v", err)
	}

	// Use refresh1 to get a new token
	gotUserID, err := mgr.ParseRefreshToken(ctx, refresh1)
	if err != nil {
		t.Fatalf("ParseRefreshToken first use: %v", err)
	}
	if gotUserID != userID {
		t.Errorf("userID: got %q, want %q", gotUserID, userID)
	}

	// refresh1 is now consumed — second use must fail
	_, err = mgr.ParseRefreshToken(ctx, refresh1)
	if err == nil {
		t.Error("expected error on second use of same refresh token, got nil")
	}
}

func TestRevokeRefresh(t *testing.T) {
	mr := miniredis.RunT(t)
	rdb := redis.NewClient(&redis.Options{Addr: mr.Addr()})
	mgr := newTestManager(t, rdb)

	ctx := context.Background()
	const userID = "user-revoke"

	refresh, err := mgr.IssueRefreshToken(ctx, userID)
	if err != nil {
		t.Fatalf("IssueRefreshToken: %v", err)
	}

	// Logout: ParseRefreshToken deletes the key (same as revocation)
	_, err = mgr.ParseRefreshToken(ctx, refresh)
	if err != nil {
		t.Fatalf("ParseRefreshToken (logout): %v", err)
	}

	// Token must be invalid now
	_, err = mgr.ParseRefreshToken(ctx, refresh)
	if err == nil {
		t.Error("expected error after revocation, got nil")
	}
}
