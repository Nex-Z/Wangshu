package config

import (
	"os"
	"path/filepath"

	"github.com/joho/godotenv"
)

func LoadDotEnv() {
	_ = godotenv.Load(dotEnvPaths()...)
}

func dotEnvPaths() []string {
	paths := []string{
		".env",
		filepath.Join("config", ".env"),
	}

	if executable, err := os.Executable(); err == nil {
		executableDir := filepath.Dir(executable)
		paths = append(paths,
			filepath.Join(executableDir, ".env"),
			filepath.Join(executableDir, "config", ".env"),
		)
	}

	return uniquePaths(paths)
}

func uniquePaths(paths []string) []string {
	seen := make(map[string]struct{}, len(paths))
	unique := make([]string, 0, len(paths))
	for _, path := range paths {
		cleaned := filepath.Clean(path)
		if _, ok := seen[cleaned]; ok {
			continue
		}
		seen[cleaned] = struct{}{}
		unique = append(unique, cleaned)
	}
	return unique
}
