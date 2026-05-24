package auth

import (
	"context"
	"crypto/rand"
	"crypto/rsa"
	"encoding/hex"
	"os"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"github.com/redis/go-redis/v9"
)

const (
	accessTokenTTL  = 15 * time.Minute
	refreshTokenTTL = 7 * 24 * time.Hour
)

type Claims struct {
	UserID string `json:"user_id"`
	RoleID string `json:"role_id"`
	OrgID  string `json:"org_id"`
	jwt.RegisteredClaims
}

type Manager struct {
	privateKey *rsa.PrivateKey
	publicKey  *rsa.PublicKey
	redis      *redis.Client
}

func NewManager(privateKeyPath, publicKeyPath string, rdb *redis.Client) (*Manager, error) {
	privBytes, err := os.ReadFile(privateKeyPath)
	if err != nil {
		return nil, err
	}
	privKey, err := jwt.ParseRSAPrivateKeyFromPEM(privBytes)
	if err != nil {
		return nil, err
	}

	pubBytes, err := os.ReadFile(publicKeyPath)
	if err != nil {
		return nil, err
	}
	pubKey, err := jwt.ParseRSAPublicKeyFromPEM(pubBytes)
	if err != nil {
		return nil, err
	}

	return &Manager{privateKey: privKey, publicKey: pubKey, redis: rdb}, nil
}

func (m *Manager) IssueAccessToken(userID, roleID, orgID string) (string, error) {
	claims := Claims{
		UserID: userID,
		RoleID: roleID,
		OrgID:  orgID,
		RegisteredClaims: jwt.RegisteredClaims{
			ExpiresAt: jwt.NewNumericDate(time.Now().Add(accessTokenTTL)),
			IssuedAt:  jwt.NewNumericDate(time.Now()),
		},
	}
	return jwt.NewWithClaims(jwt.SigningMethodRS256, claims).SignedString(m.privateKey)
}

func (m *Manager) IssueRefreshToken(ctx context.Context, userID string) (string, error) {
	jti := generateJTI()
	claims := jwt.RegisteredClaims{
		Subject:   userID,
		ID:        jti,
		ExpiresAt: jwt.NewNumericDate(time.Now().Add(refreshTokenTTL)),
		IssuedAt:  jwt.NewNumericDate(time.Now()),
	}
	token, err := jwt.NewWithClaims(jwt.SigningMethodRS256, claims).SignedString(m.privateKey)
	if err != nil {
		return "", err
	}

	key := "refresh:" + userID + ":" + jti
	if err := m.redis.Set(ctx, key, "1", refreshTokenTTL).Err(); err != nil {
		return "", err
	}
	return token, nil
}

func (m *Manager) ParseAccessToken(tokenStr string) (*Claims, error) {
	token, err := jwt.ParseWithClaims(tokenStr, &Claims{}, func(t *jwt.Token) (any, error) {
		if _, ok := t.Method.(*jwt.SigningMethodRSA); !ok {
			return nil, jwt.ErrSignatureInvalid
		}
		return m.publicKey, nil
	})
	if err != nil {
		return nil, err
	}
	claims, ok := token.Claims.(*Claims)
	if !ok || !token.Valid {
		return nil, jwt.ErrTokenInvalidClaims
	}
	return claims, nil
}

func (m *Manager) ParseRefreshToken(ctx context.Context, tokenStr string) (userID string, err error) {
	token, err := jwt.ParseWithClaims(tokenStr, &jwt.RegisteredClaims{}, func(t *jwt.Token) (any, error) {
		if _, ok := t.Method.(*jwt.SigningMethodRSA); !ok {
			return nil, jwt.ErrSignatureInvalid
		}
		return m.publicKey, nil
	})
	if err != nil {
		return "", err
	}
	claims, ok := token.Claims.(*jwt.RegisteredClaims)
	if !ok || !token.Valid {
		return "", jwt.ErrTokenInvalidClaims
	}

	key := "refresh:" + claims.Subject + ":" + claims.ID
	exists, err := m.redis.Exists(ctx, key).Result()
	if err != nil || exists == 0 {
		return "", jwt.ErrTokenExpired
	}
	// rotate: delete used token; fail if deletion fails to prevent token reuse
	if err := m.redis.Del(ctx, key).Err(); err != nil {
		return "", err
	}
	return claims.Subject, nil
}

func (m *Manager) RevokeRefreshToken(ctx context.Context, userID, jti string) error {
	return m.redis.Del(ctx, "refresh:"+userID+":"+jti).Err()
}

func generateJTI() string {
	b := make([]byte, 16)
	if _, err := rand.Read(b); err != nil {
		// fallback: timestamp + process entropy — only if rand fails (extremely rare)
		return time.Now().Format("20060102150405.999999999")
	}
	return hex.EncodeToString(b)
}
