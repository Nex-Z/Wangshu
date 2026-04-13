package handler

import (
	"errors"
	"net/http"
	"strconv"

	"github.com/gin-gonic/gin"

	"wangshu/server/internal/service"
)

type FeedHandler struct {
	service *service.FeedService
}

type addFeedRequest struct {
	URL string `json:"url" binding:"required"`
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
		feeds.GET("/:id/articles", h.ListArticles)
		feeds.POST("/:id/refresh", h.RefreshFeed)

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

	feed, err := h.service.AddFeed(request.URL)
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

	c.JSON(http.StatusOK, gin.H{"articles": articles})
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
		"articles": articles,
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
	case errors.Is(err, service.ErrFetchFeed):
		c.JSON(http.StatusBadGateway, gin.H{"error": "订阅源暂时无法读取"})
	default:
		c.JSON(http.StatusInternalServerError, gin.H{"error": "服务暂时不可用"})
	}
}
