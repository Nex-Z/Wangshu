package handler

import (
	"errors"
	"fmt"
	"net"
	"net/http"
	"strconv"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/mmcdole/gofeed"

	"wangshu/server/internal/model"
	"wangshu/server/internal/service"
)

type FeedHandler struct {
	service *service.FeedService
}

type addFeedRequest struct {
	URL   string `json:"url" binding:"required"`
	Title string `json:"title"`
}

type updateFeedRequest struct {
	URL   string `json:"url" binding:"required"`
	Title string `json:"title"`
}

type reorderFeedsRequest struct {
	FeedIDs []uint `json:"feed_ids" binding:"required"`
}

type articleResponse struct {
	ID          uint       `json:"id"`
	FeedID      uint       `json:"feed_id"`
	SourceTitle string     `json:"source_title"`
	SourceURL   string     `json:"source_url"`
	Title       string     `json:"title"`
	Content     string     `json:"content"`
	Summary     string     `json:"summary"`
	URL         string     `json:"url"`
	PublishedAt *time.Time `json:"published_at"`
	CreatedAt   time.Time  `json:"created_at"`
}

func NewFeedHandler(service *service.FeedService) *FeedHandler {
	return &FeedHandler{service: service}
}

func (h *FeedHandler) Register(router *gin.Engine) {
	api := router.Group("/api")
	{
		feeds := api.Group("/feeds")
		feeds.POST("", h.AddFeed)
		feeds.GET("", h.ListFeeds)
		feeds.PUT("/order", h.ReorderFeeds)
		feeds.PUT("/:id", h.UpdateFeed)
		feeds.DELETE("/:id", h.DeleteFeed)
		feeds.GET("/:id/articles", h.ListArticles)
		feeds.POST("/:id/refresh", h.RefreshFeed)
		api.GET("/articles", h.ListTimelineArticles)

		api.GET("/explore", h.EmptyExplore)
		api.GET("/profile", h.EmptyProfile)
	}
}

func (h *FeedHandler) AddFeed(c *gin.Context) {
	var request addFeedRequest
	if err := c.ShouldBindJSON(&request); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "请输入 RSS 订阅源 URL"})
		return
	}

	feed, err := h.service.AddFeed(request.URL, request.Title)
	if err != nil {
		respondError(c, err)
		return
	}

	c.JSON(http.StatusCreated, gin.H{"feed": feed})
}

func (h *FeedHandler) ListFeeds(c *gin.Context) {
	feeds, err := h.service.ListFeeds()
	if err != nil {
		respondError(c, err)
		return
	}

	c.JSON(http.StatusOK, gin.H{"feeds": feeds})
}

func (h *FeedHandler) ListArticles(c *gin.Context) {
	feedID, ok := parseID(c)
	if !ok {
		return
	}

	articles, err := h.service.ListArticles(feedID)
	if err != nil {
		respondError(c, err)
		return
	}

	c.JSON(http.StatusOK, gin.H{"articles": buildArticleResponseList(articles)})
}

func (h *FeedHandler) ListTimelineArticles(c *gin.Context) {
	articles, err := h.service.ListTimelineArticles()
	if err != nil {
		respondError(c, err)
		return
	}

	c.JSON(http.StatusOK, gin.H{"articles": buildArticleResponseList(articles)})
}

func (h *FeedHandler) UpdateFeed(c *gin.Context) {
	feedID, ok := parseID(c)
	if !ok {
		return
	}

	var request updateFeedRequest
	if err := c.ShouldBindJSON(&request); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "请输入 RSS 订阅源 URL"})
		return
	}

	feed, err := h.service.UpdateFeed(feedID, request.URL, request.Title)
	if err != nil {
		respondError(c, err)
		return
	}

	c.JSON(http.StatusOK, gin.H{"feed": feed})
}

func (h *FeedHandler) DeleteFeed(c *gin.Context) {
	feedID, ok := parseID(c)
	if !ok {
		return
	}

	if err := h.service.DeleteFeed(feedID); err != nil {
		respondError(c, err)
		return
	}

	c.JSON(http.StatusOK, gin.H{"deleted": true})
}

func (h *FeedHandler) ReorderFeeds(c *gin.Context) {
	var request reorderFeedsRequest
	if err := c.ShouldBindJSON(&request); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "请输入订阅源排序"})
		return
	}

	if err := h.service.ReorderFeeds(request.FeedIDs); err != nil {
		respondError(c, err)
		return
	}

	c.JSON(http.StatusOK, gin.H{"updated": true})
}

func (h *FeedHandler) RefreshFeed(c *gin.Context) {
	feedID, ok := parseID(c)
	if !ok {
		return
	}

	feed, err := h.service.RefreshFeed(feedID)
	if err != nil {
		respondError(c, err)
		return
	}

	articles, err := h.service.ListArticles(feedID)
	if err != nil {
		respondError(c, err)
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"feed":     feed,
		"articles": buildArticleResponseList(articles),
	})
}

func (h *FeedHandler) EmptyExplore(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{"items": []string{}})
}

func (h *FeedHandler) EmptyProfile(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{"preferences": []string{}})
}

func parseID(c *gin.Context) (uint, bool) {
	value, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil || value == 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "无效的订阅源 ID"})
		return 0, false
	}
	return uint(value), true
}

func respondError(c *gin.Context, err error) {
	switch {
	case errors.Is(err, service.ErrInvalidFeedURL):
		c.JSON(http.StatusBadRequest, gin.H{"error": "请输入有效的 RSS/Atom URL"})
	case errors.Is(err, service.ErrFeedNotFound):
		c.JSON(http.StatusNotFound, gin.H{"error": "订阅源不存在"})
	case errors.Is(err, service.ErrFeedURLExists):
		c.JSON(http.StatusConflict, gin.H{"error": "该订阅源 URL 已存在"})
	case errors.Is(err, service.ErrFetchFeed):
		c.JSON(http.StatusBadGateway, gin.H{"error": fetchFeedErrorMessage(err)})
	default:
		c.JSON(http.StatusInternalServerError, gin.H{"error": "服务暂时不可用"})
	}
}

func fetchFeedErrorMessage(err error) string {
	var httpErr gofeed.HTTPError
	if errors.As(err, &httpErr) {
		if httpErr.StatusCode == http.StatusForbidden {
			return "订阅源拒绝访问（HTTP 403），rsshub.app 公共实例可能限制该源，请换用自建 RSSHub 地址"
		}
		return fmt.Sprintf("订阅源暂时无法读取（HTTP %d）", httpErr.StatusCode)
	}

	var netErr net.Error
	if errors.As(err, &netErr) && netErr.Timeout() {
		return "订阅源拉取超时，请稍后重试或调大 RSS_FETCH_TIMEOUT_SECONDS"
	}

	if errors.Is(err, gofeed.ErrFeedTypeNotDetected) {
		return "订阅源返回的内容不是有效 RSS/Atom，rsshub.app 公共实例可能限制该源，请换用自建 RSSHub 地址"
	}

	detail := strings.TrimSpace(strings.TrimPrefix(err.Error(), service.ErrFetchFeed.Error()+":"))
	if detail != "" && detail != err.Error() {
		return "订阅源暂时无法读取：" + detail
	}

	return "订阅源暂时无法读取"
}

func buildArticleResponseList(articles []model.Article) []articleResponse {
	result := make([]articleResponse, 0, len(articles))
	for _, article := range articles {
		result = append(result, articleResponse{
			ID:          article.ID,
			FeedID:      article.FeedID,
			SourceTitle: article.Feed.Title,
			SourceURL:   article.Feed.URL,
			Title:       article.Title,
			Content:     article.Content,
			Summary:     article.Summary,
			URL:         article.URL,
			PublishedAt: article.PublishedAt,
			CreatedAt:   article.CreatedAt,
		})
	}
	return result
}
