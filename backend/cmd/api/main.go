package main

import (
	"context"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"blast-analysis/backend/internal/auth"
	"blast-analysis/backend/internal/config"
	"blast-analysis/backend/internal/db"
	"blast-analysis/backend/internal/handler"
	"blast-analysis/backend/internal/queue"
	"blast-analysis/backend/internal/rbac"
	"blast-analysis/backend/internal/storage"

	"github.com/go-chi/chi/v5"
	"github.com/go-chi/chi/v5/middleware"
	"github.com/go-chi/cors"
	"github.com/prometheus/client_golang/prometheus/promhttp"
	"github.com/redis/go-redis/v9"
	"github.com/rs/zerolog"
	"github.com/rs/zerolog/log"
)

func main() {
	log.Logger = zerolog.New(os.Stdout).With().Timestamp().Logger()

	cfg := config.Load()

	ctx := context.Background()

	pool, err := db.NewPool(ctx, cfg.DatabaseURL)
	if err != nil {
		log.Fatal().Err(err).Msg("failed to connect to postgres")
	}
	defer pool.Close()

	opt, err := redis.ParseURL(cfg.RedisURL)
	if err != nil {
		log.Fatal().Err(err).Msg("invalid redis URL")
	}
	rdb := redis.NewClient(opt)
	defer rdb.Close()

	minioClient, err := storage.NewClient(cfg.MinioEndpoint, cfg.MinioAccessKey, cfg.MinioSecretKey, cfg.MinioUseSSL)
	if err != nil {
		log.Fatal().Err(err).Msg("failed to create minio client")
	}

	jwtMgr, err := auth.NewManager(cfg.JWTPrivateKeyPath, cfg.JWTPublicKeyPath, rdb)
	if err != nil {
		log.Fatal().Err(err).Msg("failed to init jwt manager")
	}

	checker := rbac.NewChecker(pool)
	if err := checker.Load(ctx); err != nil {
		log.Fatal().Err(err).Msg("failed to load rbac")
	}

	q := queue.New(rdb)

	// handlers
	authH := handler.NewAuthHandler(pool, jwtMgr)
	healthH := handler.NewHealthHandler(pool, rdb, minioClient)
	mediaH := handler.NewMediaAssetHandler(pool, minioClient, q)
	passportH := handler.NewBlastPassportHandler(pool, minioClient, q)
	jobH := handler.NewJobHandler(pool)
	reportH := handler.NewReportHandler(pool, minioClient)
	eventH := handler.NewBlastEventHandler(pool)
	userH := handler.NewUserHandler(pool)
	orgH := handler.NewOrgHandler(pool)
	mineH := handler.NewMineHandler(pool)
	siteH := handler.NewBlastSiteHandler(pool)

	authMw := auth.Middleware(jwtMgr)
	perm := checker.Middleware

	r := chi.NewRouter()
	r.Use(cors.Handler(cors.Options{
		AllowedOrigins:   []string{"*"},
		AllowedMethods:   []string{"GET", "POST", "PUT", "DELETE", "OPTIONS"},
		AllowedHeaders:   []string{"Authorization", "Content-Type", "X-Request-ID"},
		ExposedHeaders:   []string{"X-Request-ID"},
		MaxAge:           300,
	}))
	r.Use(middleware.RequestID)
	r.Use(middleware.RealIP)
	r.Use(requestLogger)
	r.Use(middleware.Recoverer)

	r.Get("/health", healthH.Check)
	r.Handle("/metrics", promhttp.Handler())

	r.Post("/auth/login", authH.Login)
	r.Post("/auth/refresh", authH.Refresh)

	r.Group(func(r chi.Router) {
		r.Use(authMw)

		r.Post("/auth/logout", authH.Logout)

		// Organizations
		r.With(perm("users.create")).Post("/organizations", orgH.Create)
		r.Get("/organizations/{orgID}", orgH.GetByID)
		r.Get("/organizations/{orgID}/mines", orgH.ListMines)

		// Mines
		r.With(perm("mines.create")).Post("/mines", mineH.Create)
		r.Get("/mines/{mineID}", mineH.GetByID)
		r.Get("/mines/{mineID}/blast-sites", mineH.ListBlastSites)

		// Blast sites
		r.With(perm("blast_sites.create")).Post("/blast-sites", siteH.Create)
		r.Get("/blast-sites/{siteID}", siteH.GetByID)
		r.With(perm("blast_sites.members.add")).Post("/blast-sites/{siteID}/members", siteH.AddMember)
		r.Get("/blast-sites/{siteID}/calibration-profiles", siteH.GetCalibrationProfiles)
		r.Post("/blast-sites/{siteID}/calibration-profiles", siteH.CreateCalibrationProfile)

		// Users
		r.With(perm("users.create")).Post("/users", userH.Create)
		r.Get("/users/{userID}", userH.GetByID)
		r.With(perm("users.update")).Put("/users/{userID}", userH.Update)
		r.With(perm("users.delete")).Delete("/users/{userID}", userH.Delete)
		r.With(perm("roles.assign")).Post("/users/{userID}/role", userH.AssignRole)

		// Blast events
		r.Route("/blast-events", func(r chi.Router) {
			r.Post("/", eventH.Create)
			r.Route("/{eventID}", func(r chi.Router) {
				r.Get("/", eventH.GetByID)
				r.With(perm("recommendations.view")).Get("/fragment-metrics", eventH.GetFragmentMetrics)
				r.Get("/jobs", jobH.ListByEvent)

				r.With(perm("media_assets.upload")).Post("/media-assets", mediaH.InitUpload)
				r.With(perm("media_assets.upload")).Post("/media-assets/{assetID}/confirm", mediaH.ConfirmUpload)

				r.With(perm("blast_passports.create")).Post("/blast-passport", passportH.InitUpload)
				r.With(perm("blast_passports.create")).Post("/blast-passport/{passportID}/confirm", passportH.ConfirmUpload)
				r.With(perm("blast_passports.update")).Put("/blast-passport", passportH.ManualEntry)

				r.With(perm("reports.view")).Get("/reports", reportH.List)
				r.With(perm("reports.export")).Get("/reports/{format}/download", reportH.DownloadURL)
			})
		})
	})

	srv := &http.Server{
		Addr:         ":" + cfg.ServerPort,
		Handler:      r,
		ReadTimeout:  10 * time.Second,
		WriteTimeout: 30 * time.Second,
		IdleTimeout:  60 * time.Second,
	}

	go func() {
		log.Info().Str("port", cfg.ServerPort).Msg("starting server")
		if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			log.Fatal().Err(err).Msg("server error")
		}
	}()

	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)
	<-quit

	shutCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := srv.Shutdown(shutCtx); err != nil {
		log.Error().Err(err).Msg("graceful shutdown failed")
	}
}

func requestLogger(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		ww := middleware.NewWrapResponseWriter(w, r.ProtoMajor)
		next.ServeHTTP(ww, r)
		log.Info().
			Str("method", r.Method).
			Str("path", r.URL.Path).
			Int("status", ww.Status()).
			Dur("latency", time.Since(start)).
			Str("request_id", middleware.GetReqID(r.Context())).
			Msg("request")
	})
}
