package repository

import (
	"errors"

	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"wangshu/server/internal/model"
)

var ErrNotFound = errors.New("not found")

type FeedRepository struct {
	db *gorm.DB
}

func NewFeedRepository(db *gorm.DB) *FeedRepository {
	return &FeedRepository{db: db}
}

func (r *FeedRepository) CreateFeed(feed *model.Feed) error {
	return r.db.Create(feed).Error
}

func (r *FeedRepository) GetFeedByID(id uint) (*model.Feed, error) {
	var feed model.Feed
	if err := r.db.First(&feed, id).Error; err != nil {
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return nil, ErrNotFound
		}
		return nil, err
	}
	return &feed, nil
}

func (r *FeedRepository) GetFeedByURL(feedURL string) (*model.Feed, error) {
	var feed model.Feed
	if err := r.db.Where("url = ?", feedURL).First(&feed).Error; err != nil {
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return nil, ErrNotFound
		}
		return nil, err
	}
	return &feed, nil
}

func (r *FeedRepository) ListFeeds() ([]model.Feed, error) {
	var feeds []model.Feed
	err := r.db.Order("updated_at DESC").Find(&feeds).Error
	return feeds, err
}

func (r *FeedRepository) UpdateFeed(feed *model.Feed) error {
	return r.db.Save(feed).Error
}

func (r *FeedRepository) UpsertArticle(article *model.Article) error {
	return r.db.Clauses(clause.OnConflict{
		Columns: []clause.Column{
			{Name: "feed_id"},
			{Name: "url"},
		},
		DoUpdates: clause.AssignmentColumns([]string{
			"title",
			"content",
			"summary",
			"published_at",
		}),
	}).Create(article).Error
}

func (r *FeedRepository) ListArticlesByFeedID(feedID uint) ([]model.Article, error) {
	var articles []model.Article
	err := r.db.
		Where("feed_id = ?", feedID).
		Order("published_at DESC NULLS LAST").
		Order("created_at DESC").
		Find(&articles).Error
	return articles, err
}
