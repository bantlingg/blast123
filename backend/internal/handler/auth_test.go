package handler_test

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"blast-analysis/backend/internal/handler"
)

func TestLoginBadJSON(t *testing.T) {
	h := handler.NewAuthHandler(nil, nil)
	req := httptest.NewRequest(http.MethodPost, "/auth/login", strings.NewReader("not-json"))
	rec := httptest.NewRecorder()
	h.Login(rec, req)
	if rec.Code != http.StatusBadRequest {
		t.Errorf("expected 400, got %d", rec.Code)
	}
}

func TestRefreshBadJSON(t *testing.T) {
	h := handler.NewAuthHandler(nil, nil)
	req := httptest.NewRequest(http.MethodPost, "/auth/refresh", strings.NewReader("{bad"))
	rec := httptest.NewRecorder()
	h.Refresh(rec, req)
	if rec.Code != http.StatusBadRequest {
		t.Errorf("expected 400, got %d", rec.Code)
	}
}

func TestLogoutMissingToken(t *testing.T) {
	h := handler.NewAuthHandler(nil, nil)
	req := httptest.NewRequest(http.MethodPost, "/auth/logout",
		strings.NewReader(`{"refresh_token":""}`))
	rec := httptest.NewRecorder()
	h.Logout(rec, req.WithContext(context.Background()))
	if rec.Code != http.StatusBadRequest {
		t.Errorf("expected 400, got %d", rec.Code)
	}
}
