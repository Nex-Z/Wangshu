package service

import (
	"errors"
	"fmt"
	"html"
	"net/http"
	"net/url"
	"os"
	"regexp"
	"strconv"
	"strings"
	"time"

	"github.com/mmcdole/gofeed"

	"wangshu/server/internal/model"
	"wangshu/server/internal/repository"
)

var (
	ErrInvalidFeedURL = errors.New("invalid feed url")
	ErrFeedNotFound   = errors.New("feed not found")
	ErrFetchFeed      = errors.New("fetch feed failed")
	ErrFeedURLExists  = errors.New("feed url exists")
)

var tagPattern = regexp.MustCompile("<[^>]*>")

const defaultFetchTimeout = 45 * time.Second

type FeedService struct {
	repo   *repository.FeedRepository
	parser *gofeed.Parser
}

func NewFeedService(repo *repository.FeedRepository) *FeedService {
	return &FeedService{
		repo:   repo,
		parser: newFeedParser(),
	}
}

func (s *FeedService) AddFeed(rawURL, rawTitle string) (*model.Feed, error) {
	feedURL, err := normalizeFeedURL(rawURL)
	if err != nil {
		return nil, err
	}
	title := firstNonEmpty(rawTitle, feedURL)

	if existing, err := s.repo.GetFeedByURL(feedURL); err == nil {
		return existing, nil
	} else if !errors.Is(err, repository.ErrNotFound) {
		return nil, err
	}
	sortOrder, err := s.repo.NextFeedSortOrder()
	if err != nil {
		return nil, err
	}

	feed := &model.Feed{
		URL:         feedURL,
		Title:       title,
		Description: "",
		SortOrder:   sortOrder,
	}
	if err := s.repo.CreateFeed(feed); err != nil {
		return nil, err
	}

	return feed, nil
}

func (s *FeedService) ListFeeds() ([]model.Feed, error) {
	return s.repo.ListFeeds()
}

func (s *FeedService) ListTimelineArticles() ([]model.Article, error) {
	return s.repo.ListTimelineArticles()
}

func (s *FeedService) ListArticles(feedID uint) ([]model.Article, error) {
	if _, err := s.repo.GetFeedByID(feedID); err != nil {
		if errors.Is(err, repository.ErrNotFound) {
			return nil, ErrFeedNotFound
		}
		return nil, err
	}

	return s.repo.ListArticlesByFeedID(feedID)
}

func (s *FeedService) UpdateFeed(feedID uint, rawURL, rawTitle string) (*model.Feed, error) {
	feed, err := s.repo.GetFeedByID(feedID)
	if err != nil {
		if errors.Is(err, repository.ErrNotFound) {
			return nil, ErrFeedNotFound
		}
		return nil, err
	}

	feedURL, err := normalizeFeedURL(rawURL)
	if err != nil {
		return nil, err
	}

	existing, err := s.repo.GetFeedByURL(feedURL)
	if err == nil && existing.ID != feed.ID {
		return nil, ErrFeedURLExists
	}
	if err != nil && !errors.Is(err, repository.ErrNotFound) {
		return nil, err
	}

	feed.URL = feedURL
	feed.Title = firstNonEmpty(rawTitle, feed.Title, feed.URL)

	if err := s.repo.UpdateFeed(feed); err != nil {
		return nil, err
	}
	return feed, nil
}

func (s *FeedService) DeleteFeed(feedID uint) error {
	if err := s.repo.DeleteFeedByID(feedID); err != nil {
		if errors.Is(err, repository.ErrNotFound) {
			return ErrFeedNotFound
		}
		return err
	}
	return nil
}

func (s *FeedService) ReorderFeeds(feedIDs []uint) error {
	if len(feedIDs) == 0 {
		return nil
	}
	if err := s.repo.UpdateFeedOrder(feedIDs); err != nil {
		if errors.Is(err, repository.ErrNotFound) {
			return ErrFeedNotFound
		}
		return err
	}
	return nil
}

func (s *FeedService) RefreshFeed(feedID uint) (*model.Feed, error) {
	feed, err := s.repo.GetFeedByID(feedID)
	if err != nil {
		if errors.Is(err, repository.ErrNotFound) {
			return nil, ErrFeedNotFound
		}
		return nil, err
	}

	parsedFeed, err := s.parser.ParseURL(feed.URL)
	if err != nil {
		return nil, fmt.Errorf("%w: %w", ErrFetchFeed, err)
	}

	if shouldRefreshTitle(feed.Title, feed.URL) {
		feed.Title = firstNonEmpty(parsedFeed.Title, feed.Title, feed.URL)
	}
	feed.Description = parsedFeed.Description
	if err := s.repo.UpdateFeed(feed); err != nil {
		return nil, err
	}
	if err := s.storeArticles(feed.ID, parsedFeed.Items); err != nil {
		return nil, err
	}

	return feed, nil
}

func (s *FeedService) storeArticles(feedID uint, items []*gofeed.Item) error {
	for _, item := range items {
		article, ok := articleFromFeedItem(feedID, item)
		if !ok {
			continue
		}
		if err := s.repo.UpsertArticle(&article); err != nil {
			return err
		}
	}
	return nil
}

func articleFromFeedItem(feedID uint, item *gofeed.Item) (model.Article, bool) {
	articleURL := firstNonEmpty(item.Link, item.GUID)
	if articleURL == "" {
		return model.Article{}, false
	}

	publishedAt := item.PublishedParsed
	if publishedAt == nil {
		publishedAt = item.UpdatedParsed
	}
	if publishedAt != nil {
		normalized := publishedAt.UTC()
		publishedAt = &normalized
	}

	content := strings.TrimSpace(firstNonEmpty(item.Content, item.Description))
	summary := cleanText(item.Description)
	if summary == "" {
		summary = cleanText(content)
	}

	return model.Article{
		FeedID:      feedID,
		Title:       firstNonEmpty(item.Title, "无标题"),
		Content:     content,
		Summary:     truncate(summary, 220),
		URL:         articleURL,
		PublishedAt: publishedAt,
		CreatedAt:   time.Now().UTC(),
	}, true
}

func normalizeFeedURL(rawURL string) (string, error) {
	feedURL := strings.TrimSpace(rawURL)
	if feedURL == "" {
		return "", ErrInvalidFeedURL
	}

	parsed, err := url.Parse(feedURL)
	if err != nil || parsed.Host == "" {
		return "", ErrInvalidFeedURL
	}
	if parsed.Scheme != "http" && parsed.Scheme != "https" {
		return "", ErrInvalidFeedURL
	}

	return parsed.String(), nil
}

func cleanText(value string) string {
	value = tagPattern.ReplaceAllString(value, " ")
	value = html.UnescapeString(value)
	return strings.Join(strings.Fields(value), " ")
}

func truncate(value string, limit int) string {
	runes := []rune(value)
	if len(runes) <= limit {
		return value
	}
	return string(runes[:limit]) + "..."
}

func firstNonEmpty(values ...string) string {
	for _, value := range values {
		if strings.TrimSpace(value) != "" {
			return strings.TrimSpace(value)
		}
	}
	return ""
}

func shouldRefreshTitle(title, feedURL string) bool {
	title = strings.TrimSpace(title)
	return title == "" || title == strings.TrimSpace(feedURL)
}

func newFeedParser() *gofeed.Parser {
	return &gofeed.Parser{
		UserAgent: "Wangshu/0.1 RSS Reader",
		Client: &http.Client{
			Timeout: feedFetchTimeout(),
		},
	}
}

func feedFetchTimeout() time.Duration {
	rawTimeout := strings.TrimSpace(os.Getenv("RSS_FETCH_TIMEOUT_SECONDS"))
	if rawTimeout == "" {
		return defaultFetchTimeout
	}

	seconds, err := strconv.Atoi(rawTimeout)
	if err != nil || seconds <= 0 {
		return defaultFetchTimeout
	}
	return time.Duration(seconds) * time.Second
}
