package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"strconv"
	"syscall"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/prometheus/client_golang/prometheus"
	"github.com/prometheus/client_golang/prometheus/promhttp"
)

var (
	httpRequestsTotal = prometheus.NewCounterVec(
		prometheus.CounterOpts{
			Name: "http_requests_total",
			Help: "Total HTTP requests by path and status code.",
		},
		[]string{"path", "method", "code"},
	)
	dbConnectionErrors = prometheus.NewCounter(
		prometheus.CounterOpts{
			Name: "db_connection_errors_total",
			Help: "Total database connection errors.",
		},
	)
)

func init() {
	prometheus.MustRegister(httpRequestsTotal, dbConnectionErrors)
}

type config struct {
	Host    string
	Port    int
	DBHost  string
	DBPort  int
	DBName  string
	DBUser  string
	DBPass  string
	LogLevel slog.Level
}

type product struct {
	ID    int     `json:"id"`
	Name  string  `json:"name"`
	Price float64 `json:"price"`
}

type server struct {
	cfg  config
	pool *pgxpool.Pool
	log  *slog.Logger
}

func loadConfig() config {
	level := slog.LevelInfo
	switch os.Getenv("LOG_LEVEL") {
	case "debug":
		level = slog.LevelDebug
	case "warn":
		level = slog.LevelWarn
	case "error":
		level = slog.LevelError
	}

	port, _ := strconv.Atoi(getEnv("DB_PORT", "5432"))

	return config{
		Host:     getEnv("HOST", "0.0.0.0"),
		Port:     8080,
		DBHost:   getEnv("DB_HOST", "postgresql"),
		DBPort:   port,
		DBName:   getEnv("DB_NAME", "retailshop"),
		DBUser:   getEnv("DB_USER", "shopuser"),
		DBPass:   getEnv("DB_PASSWORD", "changeme"),
		LogLevel: level,
	}
}

func getEnv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}

func (s *server) connectDB(ctx context.Context) error {
	dsn := fmt.Sprintf(
		"postgres://%s:%s@%s:%d/%s?sslmode=disable",
		s.cfg.DBUser, s.cfg.DBPass, s.cfg.DBHost, s.cfg.DBPort, s.cfg.DBName,
	)

	pool, err := pgxpool.New(ctx, dsn)
	if err != nil {
		dbConnectionErrors.Inc()
		return fmt.Errorf("create pool: %w", err)
	}

	if err := pool.Ping(ctx); err != nil {
		pool.Close()
		dbConnectionErrors.Inc()
		return fmt.Errorf("ping database: %w", err)
	}

	s.pool = pool
	return nil
}

func (s *server) withMetrics(next http.HandlerFunc, path string) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		rw := &responseWriter{ResponseWriter: w, status: http.StatusOK}
		next(rw, r)
		httpRequestsTotal.WithLabelValues(path, r.Method, strconv.Itoa(rw.status)).Inc()
	}
}

type responseWriter struct {
	http.ResponseWriter
	status int
}

func (rw *responseWriter) WriteHeader(code int) {
	rw.status = code
	rw.ResponseWriter.WriteHeader(code)
}

func (s *server) handleHealth(w http.ResponseWriter, _ *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(http.StatusOK)
	_, _ = w.Write([]byte(`{"status":"ok"}`))
}

func (s *server) handleReady(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")

	if s.pool == nil {
		w.WriteHeader(http.StatusServiceUnavailable)
		_, _ = w.Write([]byte(`{"status":"not ready","reason":"no database pool"}`))
		return
	}

	ctx, cancel := context.WithTimeout(r.Context(), 2*time.Second)
	defer cancel()

	if err := s.pool.Ping(ctx); err != nil {
		dbConnectionErrors.Inc()
		s.log.Warn("readiness check failed", "error", err)
		w.WriteHeader(http.StatusServiceUnavailable)
		_, _ = w.Write([]byte(`{"status":"not ready","reason":"database unreachable"}`))
		return
	}

	w.WriteHeader(http.StatusOK)
	_, _ = w.Write([]byte(`{"status":"ready"}`))
}

func (s *server) handleProducts(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")

	if s.pool == nil {
		http.Error(w, `{"error":"database unavailable"}`, http.StatusServiceUnavailable)
		return
	}

	ctx, cancel := context.WithTimeout(r.Context(), 5*time.Second)
	defer cancel()

	rows, err := s.pool.Query(ctx, "SELECT id, name, price FROM products ORDER BY id")
	if err != nil {
		s.log.Error("query products", "error", err)
		http.Error(w, `{"error":"failed to fetch products"}`, http.StatusInternalServerError)
		return
	}
	defer rows.Close()

	products := []product{}
	for rows.Next() {
		var p product
		if err := rows.Scan(&p.ID, &p.Name, &p.Price); err != nil {
			s.log.Error("scan product", "error", err)
			http.Error(w, `{"error":"failed to read products"}`, http.StatusInternalServerError)
			return
		}
		products = append(products, p)
	}

	if err := rows.Err(); err != nil {
		s.log.Error("rows error", "error", err)
		http.Error(w, `{"error":"failed to fetch products"}`, http.StatusInternalServerError)
		return
	}

	w.WriteHeader(http.StatusOK)
	_ = json.NewEncoder(w).Encode(products)
}

func main() {
	cfg := loadConfig()
	logger := slog.New(slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{Level: cfg.LogLevel}))

	srv := &server{cfg: cfg, log: logger}

	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()

	for attempt := 1; attempt <= 10; attempt++ {
		if err := srv.connectDB(ctx); err != nil {
			logger.Warn("database connection failed, retrying",
				"attempt", attempt, "error", err)
			time.Sleep(time.Duration(attempt) * time.Second)
			continue
		}
		logger.Info("connected to database")
		break
	}
	defer func() {
		if srv.pool != nil {
			srv.pool.Close()
		}
	}()

	mux := http.NewServeMux()
	mux.HandleFunc("/health", srv.withMetrics(srv.handleHealth, "/health"))
	mux.HandleFunc("/ready", srv.withMetrics(srv.handleReady, "/ready"))
	mux.HandleFunc("/api/products", srv.withMetrics(srv.handleProducts, "/api/products"))
	mux.Handle("/metrics", promhttp.Handler())

	httpServer := &http.Server{
		Addr:              fmt.Sprintf("%s:%d", cfg.Host, cfg.Port),
		Handler:           mux,
		ReadHeaderTimeout: 5 * time.Second,
	}

	go func() {
		logger.Info("starting backend server", "addr", httpServer.Addr)
		if err := httpServer.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			logger.Error("server error", "error", err)
			os.Exit(1)
		}
	}()

	stop := make(chan os.Signal, 1)
	signal.Notify(stop, syscall.SIGINT, syscall.SIGTERM)
	<-stop

	shutdownCtx, shutdownCancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer shutdownCancel()

	logger.Info("shutting down")
	if err := httpServer.Shutdown(shutdownCtx); err != nil {
		logger.Error("shutdown error", "error", err)
	}
}
