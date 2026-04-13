import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/browse_repository.dart';
import '../domain/article.dart';
import '../domain/feed.dart';

final browseControllerProvider =
    AsyncNotifierProvider<BrowseController, BrowseState>(BrowseController.new);

class BrowseState {
  const BrowseState({
    required this.feeds,
    required this.articles,
    this.selectedFeedId,
    this.isRefreshing = false,
    this.message,
  });

  factory BrowseState.empty() {
    return const BrowseState(feeds: [], articles: []);
  }

  final List<Feed> feeds;
  final List<Article> articles;
  final int? selectedFeedId;
  final bool isRefreshing;
  final String? message;

  List<Article> get visibleArticles {
    final feedId = selectedFeedId;
    if (feedId == null) {
      return articles;
    }
    return articles.where((article) => article.feedId == feedId).toList();
  }

  Feed? get selectedFeed {
    final feedId = selectedFeedId;
    if (feedId == null) {
      return null;
    }
    for (final feed in feeds) {
      if (feed.id == feedId) {
        return feed;
      }
    }
    return null;
  }

  List<Feed> get feedsByLatestArticle {
    final latestByFeed = <int, DateTime>{};
    for (final article in articles) {
      final articleTime = article.publishedAt ?? article.createdAt;
      final current = latestByFeed[article.feedId];
      if (current == null || articleTime.isAfter(current)) {
        latestByFeed[article.feedId] = articleTime;
      }
    }

    final sortedFeeds = [...feeds];
    sortedFeeds.sort((a, b) {
      final latestA = latestByFeed[a.id];
      final latestB = latestByFeed[b.id];
      if (latestA != null && latestB != null) {
        return latestB.compareTo(latestA);
      }
      if (latestA != null) {
        return -1;
      }
      if (latestB != null) {
        return 1;
      }
      return a.sortOrder.compareTo(b.sortOrder);
    });
    return sortedFeeds;
  }

  BrowseState copyWith({
    List<Feed>? feeds,
    List<Article>? articles,
    int? selectedFeedId,
    bool clearSelectedFeed = false,
    bool? isRefreshing,
    String? message,
    bool clearMessage = false,
  }) {
    return BrowseState(
      feeds: feeds ?? this.feeds,
      articles: articles ?? this.articles,
      selectedFeedId: clearSelectedFeed
          ? null
          : selectedFeedId ?? this.selectedFeedId,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      message: clearMessage ? null : message ?? this.message,
    );
  }
}

class BrowseController extends AsyncNotifier<BrowseState> {
  late final BrowseRepository _repository;

  @override
  Future<BrowseState> build() async {
    _repository = ref.watch(browseRepositoryProvider);
    return _loadState();
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_loadState);
  }

  void selectFeed(int? feedId) {
    final current = state.asData?.value ?? BrowseState.empty();
    state = AsyncData(
      current.copyWith(
        selectedFeedId: feedId,
        clearSelectedFeed: feedId == null,
        clearMessage: true,
      ),
    );
  }

  Future<void> addFeed({required String title, required String url}) async {
    final current = state.asData?.value ?? BrowseState.empty();
    state = AsyncData(current.copyWith(isRefreshing: true, clearMessage: true));
    try {
      await _repository.addFeed(title: title, url: url);
      final reloaded = await _loadState();
      state = AsyncData(reloaded.copyWith(message: '订阅源已加入'));
    } catch (error) {
      state = AsyncData(
        current.copyWith(isRefreshing: false, message: _messageFor(error)),
      );
    }
  }

  Future<void> updateFeed({
    required int feedId,
    required String title,
    required String url,
  }) async {
    final current = state.asData?.value ?? BrowseState.empty();
    state = AsyncData(current.copyWith(isRefreshing: true, clearMessage: true));
    try {
      await _repository.updateFeed(feedId: feedId, title: title, url: url);
      final reloaded = await _loadState();
      state = AsyncData(reloaded.copyWith(message: '订阅源已更新'));
    } catch (error) {
      state = AsyncData(
        current.copyWith(isRefreshing: false, message: _messageFor(error)),
      );
    }
  }

  Future<void> deleteFeed(int feedId) async {
    final current = state.asData?.value ?? BrowseState.empty();
    state = AsyncData(current.copyWith(isRefreshing: true, clearMessage: true));
    try {
      await _repository.deleteFeed(feedId);
      final reloaded = await _loadState();
      state = AsyncData(reloaded.copyWith(message: '订阅源已删除'));
    } catch (error) {
      state = AsyncData(
        current.copyWith(isRefreshing: false, message: _messageFor(error)),
      );
    }
  }

  Future<void> reorderFeeds(List<Feed> feeds) async {
    final current = state.asData?.value ?? BrowseState.empty();
    state = AsyncData(current.copyWith(feeds: feeds, clearMessage: true));
    try {
      await _repository.reorderFeeds(feeds.map((feed) => feed.id).toList());
      final reloaded = await _loadState();
      state = AsyncData(reloaded.copyWith(message: '订阅源排序已更新'));
    } catch (error) {
      state = AsyncData(
        current.copyWith(isRefreshing: false, message: _messageFor(error)),
      );
    }
  }

  Future<void> refreshFeedByID(int feedId) async {
    final current = state.asData?.value ?? BrowseState.empty();
    final feedTitle = _feedTitle(current.feeds, feedId);
    state = AsyncData(current.copyWith(isRefreshing: true, clearMessage: true));
    try {
      await _repository.refreshFeed(feedId);
      final reloaded = await _loadState();
      state = AsyncData(reloaded.copyWith(message: '${feedTitle ?? '订阅源'}已刷新'));
    } catch (error) {
      state = AsyncData(
        current.copyWith(isRefreshing: false, message: _messageFor(error)),
      );
    }
  }

  Future<void> refreshCurrentFeed() async {
    final current = state.asData?.value ?? BrowseState.empty();
    final selectedFeedId = current.selectedFeedId;
    if (selectedFeedId == null) {
      await refreshAllFeeds();
      return;
    }
    await refreshFeedByID(selectedFeedId);
  }

  Future<void> refreshAllFeeds() async {
    final current = state.asData?.value ?? BrowseState.empty();
    if (current.feeds.isEmpty) {
      state = AsyncData(current.copyWith(message: '还没有订阅源'));
      return;
    }

    state = AsyncData(current.copyWith(isRefreshing: true, clearMessage: true));
    try {
      final failures = await Future.wait(
        current.feeds.map((feed) async {
          try {
            await _repository.refreshFeed(feed.id);
            return null;
          } catch (_) {
            return feed.title;
          }
        }),
      );
      final reloaded = await _loadState();
      final failedFeeds = failures.whereType<String>().toList();
      final message = failedFeeds.isEmpty
          ? '已刷新全部订阅源'
          : '部分订阅源刷新失败：${failedFeeds.take(3).join('、')}';
      state = AsyncData(reloaded.copyWith(message: message));
    } catch (error) {
      state = AsyncData(
        current.copyWith(isRefreshing: false, message: _messageFor(error)),
      );
    }
  }

  Future<BrowseState> _loadState() async {
    final currentSelectedFeedId = state.asData?.value.selectedFeedId;
    final feeds = await _repository.getFeeds();
    final articles = await _repository.getTimelineArticles();
    final selectedFeedExists =
        currentSelectedFeedId != null &&
        feeds.any((feed) => feed.id == currentSelectedFeedId);
    return BrowseState(
      feeds: feeds,
      articles: articles,
      selectedFeedId: selectedFeedExists ? currentSelectedFeedId : null,
    );
  }

  String? _feedTitle(List<Feed> feeds, int feedId) {
    for (final feed in feeds) {
      if (feed.id == feedId) {
        return feed.title;
      }
    }
    return null;
  }

  String _messageFor(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map<String, dynamic> && data['error'] is String) {
        return data['error'] as String;
      }
      if (data is Map && data['error'] is String) {
        return data['error'] as String;
      }
      if (data is String && data.trim().isNotEmpty) {
        return data.trim();
      }
      if (error.type == DioExceptionType.connectionError) {
        return '无法连接后端服务';
      }
      if (error.response?.statusCode != null) {
        return '请求失败（${error.response!.statusCode}）';
      }
      if (error.message != null && error.message!.isNotEmpty) {
        return error.message!;
      }
    }
    return '操作失败：$error';
  }
}
