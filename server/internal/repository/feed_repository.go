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
	err := r.db.Order("sort_order ASC").Order("created_at ASC").Find(&feeds).Error
	return feeds, err
}

func (r *FeedRepository) NextFeedSortOrder() (int, error) {
	var maxOrder int
	err := r.db.Model(&model.Feed{}).
		Select("COALESCE(MAX(sort_order), 0)").
		Scan(&maxOrder).
		Error
	return maxOrder + 1, err
}

func (r *FeedRepository) UpdateFeed(feed *model.Feed) error {
	return r.db.Save(feed).Error
}

func (r *FeedRepository) UpdateFeedOrder(feedIDs []uint) error {
	return r.db.Transaction(func(tx *gorm.DB) error {
		for index, feedID := range feedIDs {
			result := tx.Model(&model.Feed{}).
				Where("id = ?", feedID).
				Update("sort_order", index+1)
			if result.Error != nil {
				return result.Error
			}
			if result.RowsAffected == 0 {
				return ErrNotFound
			}
		}
		return nil
	})
}

func (r *FeedRepository) DeleteFeedByID(id uint) error {
	return r.db.Transaction(func(tx *gorm.DB) error {
		if err := tx.Where("feed_id = ?", id).Delete(&model.Article{}).Error; err != nil {
			return err
		}
		result := tx.Delete(&model.Feed{}, id)
		if result.Error != nil {
			return result.Error
		}
		if result.RowsAffected == 0 {
			return ErrNotFound
		}
		return nil
	})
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
		Preload("Feed").
		Where("feed_id = ?", feedID).
		Order("published_at DESC NULLS LAST").
		Order("created_at DESC").
		Find(&articles).Error
	return articles, err
}

func (r *FeedRepository) ListTimelineArticles() ([]model.Article, error) {
	var articles []model.Article
	err := r.db.
		Preload("Feed").
		Order("published_at DESC NULLS LAST").
		Order("created_at DESC").
		Find(&articles).Error
	return articles, err
}
