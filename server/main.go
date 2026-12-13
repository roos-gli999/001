package main

import (
	"context"
	"errors"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"golang.org/x/crypto/bcrypt"

	"xixiangfeng.local/server/internal/auth"
	"xixiangfeng.local/server/internal/club"
	"xixiangfeng.local/server/internal/config"
	"xixiangfeng.local/server/internal/game"
	"xixiangfeng.local/server/internal/notice"
	"xixiangfeng.local/server/internal/record"
	"xixiangfeng.local/server/internal/server"
	"xixiangfeng.local/server/internal/store"
	"xixiangfeng.local/server/internal/user"
)

func main() {
	cfg, err := config.Load()
	if err != nil {
		log.Fatalf("load configuration: %v", err)
	}
	data, err := store.Open(cfg.DataFile)
	if err != nil {
		log.Fatalf("open data store: %v", err)
	}
	tokens, err := auth.NewManager(cfg.TokenSecret, cfg.AccessTTL, cfg.RefreshTTL)
	if err != nil {
		log.Fatalf("configure authentication: %v", err)
	}
	users, err := user.NewService(data, bcrypt.DefaultCost)
	if err != nil {
		log.Fatalf("configure password hashing: %v", err)
	}
	application := server.New(
		tokens,
		users,
		notice.NewService(data),
		club.NewService(data),
		game.NewService(cfg.GameHost, cfg.GamePort),
		record.NewService(data),
		data,
		cfg.AdminToken,
	)

	httpServer := &http.Server{
		Addr:              cfg.Addr,
		Handler:           application.Handler(),
		ReadHeaderTimeout: 5 * time.Second,
		IdleTimeout:       90 * time.Second,
	}
	serverErrors := make(chan error, 1)
	go func() {
		log.Printf("backend listening on http://%s", cfg.Addr)
		serverErrors <- httpServer.ListenAndServe()
	}()

	signals, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	select {
	case <-signals.Done():
	case err := <-serverErrors:
		if !errors.Is(err, http.ErrServerClosed) {
			log.Fatalf("serve HTTP: %v", err)
		}
		return
	}

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if err := httpServer.Shutdown(ctx); err != nil {
		log.Printf("graceful shutdown: %v", err)
	}
}
