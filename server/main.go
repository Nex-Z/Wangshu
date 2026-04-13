package main

import (
	"log"
	"net/http"
	"os"
	"time"

	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"

	"wangshu/server/internal/config"
	"wangshu/server/internal/database"
	"wangshu/server/internal/handler"
	"wangshu/server/internal/repository"
	"wangshu/server/internal/service"
)

func main() {
	config.LoadDotEnv()

	db, err := database.Open()
	if err != nil {
		log.Fatalf("connect database: %v", err)
	}
	if err := database.AutoMigrate(db); err != nil {
		log.Fatalf("auto migrate database: %v", err)
	}

	router := gin.New()
	router.Use(gin.Logger(), gin.Recovery())
	router.Use(cors.New(cors.Config{
		AllowOrigins: []string{"*"},
		AllowMethods: []string{"GET", "POST", "OPTIONS"},
		AllowHeaders: []string{"Origin", "Content-Type", "Accept"},
		MaxAge:       12 * time.Hour,
	}))

	router.GET("/healthz", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"status": "ok"})
	})

	feedRepo := repository.NewFeedRepository(db)
	feedService := service.NewFeedService(feedRepo)
	feedHandler := handler.NewFeedHandler(feedService)
	feedHandler.Register(router)

	port := envOrDefault("PORT", "8080")
	log.Printf("wangshu server listening on :%s", port)
	if err := router.Run(":" + port); err != nil {
		log.Fatalf("run server: %v", err)
	}
}

func envOrDefault(key, fallback string) string {
	value := os.Getenv(key)
	if value == "" {
		return fallback
	}
	return value
}
