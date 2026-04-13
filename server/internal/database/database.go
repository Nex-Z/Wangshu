package database

import (
	"fmt"
	"os"

	"gorm.io/driver/postgres"
	"gorm.io/gorm"

	"wangshu/server/internal/model"
)

func Open() (*gorm.DB, error) {
	dsn := os.Getenv("DATABASE_DSN")
	if dsn == "" {
		host := envOrDefault("POSTGRES_HOST", "localhost")
		port := envOrDefault("POSTGRES_PORT", "5432")
		user := envOrDefault("POSTGRES_USER", "wangshu")
		password := envOrDefault("POSTGRES_PASSWORD", "wangshu")
		dbName := envOrDefault("POSTGRES_DB", "wangshu")

		dsn = fmt.Sprintf(
			"host=%s port=%s user=%s password=%s dbname=%s sslmode=disable TimeZone=Asia/Shanghai",
			host,
			port,
			user,
			password,
			dbName,
		)
	}

	return gorm.Open(postgres.Open(dsn), &gorm.Config{})
}

func AutoMigrate(db *gorm.DB) error {
	return db.AutoMigrate(
		&model.Feed{},
		&model.Article{},
		&model.Tag{},
		&model.UserPreference{},
	)
}

func envOrDefault(key, fallback string) string {
	value := os.Getenv(key)
	if value == "" {
		return fallback
	}
	return value
}
