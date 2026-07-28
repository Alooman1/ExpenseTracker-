package main

import (
	"context"
	"fmt"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/go-chi/chi/v5"
	chimw "github.com/go-chi/chi/v5/middleware"
	"github.com/go-chi/cors"
	"github.com/joho/godotenv"
	"github.com/pratyush0325/expense-tracker/internal/config"
	"github.com/pratyush0325/expense-tracker/internal/database"
	"github.com/pratyush0325/expense-tracker/internal/handler"
	"github.com/pratyush0325/expense-tracker/internal/middleware"
	"github.com/pratyush0325/expense-tracker/internal/repository"
	"github.com/pratyush0325/expense-tracker/internal/service"
)

func main() {
	godotenv.Load()

	cfg := config.Load()

	pool, err := database.NewPostgresPool(cfg.DatabaseURL)
	if err != nil {
		log.Fatalf("Failed to connect to database: %v", err)
	}
	defer pool.Close()

	if err := database.RunMigrations(context.Background(), pool); err != nil {
		log.Fatalf("Failed to run migrations: %v", err)
	}

	// Repositories
	userRepo := repository.NewUserRepo(pool)
	txnRepo := repository.NewTransactionRepo(pool)
	groupRepo := repository.NewSpendingGroupRepo(pool)
	goalRepo := repository.NewGoalRepo(pool)
	nudgeRepo := repository.NewNudgeRepo(pool)
	splitRepo := repository.NewSplitExpenseRepo(pool)
	resetRepo := repository.NewPasswordResetRepo(pool)

	// Services
	mailer := service.NewMailer(cfg.SMTPHost, cfg.SMTPPort, cfg.SMTPUser, cfg.SMTPPass, cfg.SMTPFrom)
	authSvc := service.NewAuthService(userRepo, resetRepo, mailer, cfg.AppName, cfg.JWTSecret, cfg.JWTAccessExpiry, cfg.JWTRefreshExpiry, cfg.GoogleClientID)
	nudgeSvc := service.NewNudgeService(nudgeRepo, userRepo)
	txnSvc := service.NewTransactionService(txnRepo, nudgeSvc, groupRepo)
	groupSvc := service.NewSpendingGroupService(groupRepo)
	goalSvc := service.NewGoalService(goalRepo)
	splitSvc := service.NewSplitExpenseService(splitRepo, txnRepo)
	aiSvc := service.NewAIService(cfg.OpenAIKey, txnRepo, userRepo, goalRepo)

	// Handlers
	authHandler := handler.NewAuthHandler(authSvc)
	txnHandler := handler.NewTransactionHandler(txnSvc, groupSvc)
	groupHandler := handler.NewSpendingGroupHandler(groupSvc)
	goalHandler := handler.NewGoalHandler(goalSvc)
	nudgeHandler := handler.NewNudgeHandler(nudgeSvc)
	splitHandler := handler.NewSplitExpenseHandler(splitSvc)
	aiHandler := handler.NewAIHandler(aiSvc)
	userHandler := handler.NewUserHandler(userRepo)

	// Router
	r := chi.NewRouter()

	r.Use(chimw.Logger)
	r.Use(chimw.Recoverer)
	r.Use(chimw.RequestID)
	r.Use(chimw.RealIP)
	r.Use(cors.Handler(cors.Options{
		AllowedOrigins:   cfg.CORSOrigins,
		AllowedMethods:   []string{"GET", "POST", "PUT", "DELETE", "OPTIONS"},
		AllowedHeaders:   []string{"Accept", "Authorization", "Content-Type"},
		ExposedHeaders:   []string{"Link"},
		AllowCredentials: true,
		MaxAge:           300,
	}))

	r.Get("/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		w.Write([]byte(`{"status":"ok"}`))
	})

	r.Route("/api/v1", func(r chi.Router) {
		// Prevent browsers (web app) from serving stale cached API responses.
		r.Use(func(next http.Handler) http.Handler {
			return http.HandlerFunc(func(w http.ResponseWriter, req *http.Request) {
				w.Header().Set("Cache-Control", "no-store")
				next.ServeHTTP(w, req)
			})
		})

		// Public routes
		r.Post("/auth/register", authHandler.Register)
		r.Post("/auth/login", authHandler.Login)
		r.Post("/auth/google", authHandler.Google)
		r.Post("/auth/refresh", authHandler.Refresh)
		r.Post("/auth/forgot-password", authHandler.ForgotPassword)
		r.Post("/auth/reset-password", authHandler.ResetPassword)

		// Public: view split by share token
		r.Get("/splits/view/{token}", splitHandler.ViewByToken)

		// Protected routes
		r.Group(func(r chi.Router) {
			r.Use(middleware.Auth(cfg.JWTSecret))

			// User profile
			r.Get("/me", userHandler.GetProfile)
			r.Put("/me/income", userHandler.UpdateIncome)
			r.Put("/me/preferences", userHandler.UpdatePreferences)

			// Transactions
			r.Route("/transactions", func(r chi.Router) {
				r.Post("/", txnHandler.Create)
				r.Get("/", txnHandler.List)
				r.Post("/batch-group", txnHandler.BatchGroup)
				r.Delete("/all", txnHandler.DeleteAll)
				r.Get("/{id}", txnHandler.Get)
				r.Put("/{id}", txnHandler.Update)
				r.Delete("/{id}", txnHandler.Delete)
			})

			// Spending Groups
			r.Route("/groups", func(r chi.Router) {
				r.Post("/", groupHandler.Create)
				r.Get("/", groupHandler.List)
				r.Get("/{id}", groupHandler.Get)
				r.Put("/{id}", groupHandler.Update)
				r.Delete("/{id}", groupHandler.Delete)
			})

			// Goals
			r.Route("/goals", func(r chi.Router) {
				r.Post("/", goalHandler.Create)
				r.Get("/", goalHandler.List)
				r.Get("/{id}", goalHandler.Get)
				r.Put("/{id}", goalHandler.Update)
				r.Delete("/{id}", goalHandler.Delete)
			})

			// Nudges
			r.Route("/nudges", func(r chi.Router) {
				r.Get("/", nudgeHandler.List)
				r.Post("/{id}/ack", nudgeHandler.Acknowledge)
				r.Get("/check-overspend", nudgeHandler.CheckOverspend)
			})

			// Split Expenses
			r.Route("/splits", func(r chi.Router) {
				r.Post("/", splitHandler.Create)
				r.Get("/pending", splitHandler.GetPending)
				r.Get("/transaction/{txnId}", splitHandler.ListByTransaction)
				r.Post("/{id}/settle", splitHandler.Settle)
			})

			// AI
			r.Route("/ai", func(r chi.Router) {
				r.Post("/parse-text", aiHandler.ParseText)
				r.Post("/transcribe", aiHandler.TranscribeVoice)
				r.Get("/summary", aiHandler.MonthlySummary)
				r.Post("/suggest-groups", aiHandler.SuggestGroups)
			})
		})
	})

	srv := &http.Server{
		Addr:         ":" + cfg.Port,
		Handler:      r,
		ReadTimeout:  10 * time.Second,
		WriteTimeout: 30 * time.Second,
		IdleTimeout:  60 * time.Second,
	}

	go func() {
		fmt.Printf("Server starting on :%s\n", cfg.Port)
		if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			log.Fatalf("Server failed: %v", err)
		}
	}()

	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)
	<-quit

	fmt.Println("\nShutting down server...")
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()

	if err := srv.Shutdown(ctx); err != nil {
		log.Fatalf("Server forced to shutdown: %v", err)
	}

	fmt.Println("Server stopped")
}
