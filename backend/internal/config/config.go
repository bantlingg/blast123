package config

import (
	"os"
)

type Config struct {
	DatabaseURL       string
	RedisURL          string
	MinioEndpoint     string
	MinioAccessKey    string
	MinioSecretKey    string
	MinioUseSSL       bool
	JWTPrivateKeyPath string
	JWTPublicKeyPath  string
	ServerPort        string
	MLServiceURL      string
}

func Load() *Config {
	return &Config{
		DatabaseURL:       requireEnv("DATABASE_URL"),
		RedisURL:          requireEnv("REDIS_URL"),
		MinioEndpoint:     requireEnv("MINIO_ENDPOINT"),
		MinioAccessKey:    requireEnv("MINIO_ACCESS_KEY"),
		MinioSecretKey:    requireEnv("MINIO_SECRET_KEY"),
		MinioUseSSL:       os.Getenv("MINIO_USE_SSL") == "true",
		JWTPrivateKeyPath: requireEnv("JWT_PRIVATE_KEY_PATH"),
		JWTPublicKeyPath:  requireEnv("JWT_PUBLIC_KEY_PATH"),
		ServerPort:        envOr("SERVER_PORT", "8080"),
		MLServiceURL:      requireEnv("ML_SERVICE_URL"),
	}
}

func requireEnv(key string) string {
	v := os.Getenv(key)
	if v == "" {
		panic("required env var not set: " + key)
	}
	return v
}

func envOr(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}
