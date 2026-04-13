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

  Feed? get selectedFeed {
    for (final feed in feeds) {
      if (feed.id == selectedFeedId) {
        return feed;
      }
    }
    return null;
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
    return _loadInitialState();
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_loadInitialState);
  }

  Future<void> selectFeed(int feedId) async {
    final current = state.asData?.value ?? BrowseState.empty();
    state = AsyncData(
      current.copyWith(
        selectedFeedId: feedId,
        articles: [],
        isRefreshing: true,
        clearMessage: true,
      ),
    );

    try {
      final articles = await _repository.getArticles(feedId);
      state = AsyncData(
        current.copyWith(
          selectedFeedId: feedId,
          articles: articles,
          isRefreshing: false,
          clearMessage: true,
        ),
      );
    } catch (error) {
      state = AsyncData(
        current.copyWith(
          selectedFeedId: feedId,
          isRefreshing: false,
          message: _messageFor(error),
        ),
      );
    }
  }

  Future<void> addFeed(String url) async {
    final current = state.asData?.value ?? BrowseState.empty();
    state = AsyncData(current.copyWith(isRefreshing: true, clearMessage: true));

    try {
      final feed = await _repository.addFeed(url);
      final feeds = await _repository.getFeeds();
      final articles = await _repository.getArticles(feed.id);
      state = AsyncData(
        BrowseState(
          feeds: feeds,
          articles: articles,
          selectedFeedId: feed.id,
          message: '订阅源已加入',
        ),
      );
    } catch (error) {
      state = AsyncData(
        current.copyWith(isRefreshing: false, message: _messageFor(error)),
      );
    }
  }

  Future<void> refreshSelected() async {
    final current = state.asData?.value ?? BrowseState.empty();
    final selectedFeedId = current.selectedFeedId;
    if (selectedFeedId == null) {
      state = AsyncData(current.copyWith(message: '先添加一个订阅源'));
      return;
    }

    state = AsyncData(current.copyWith(isRefreshing: true, clearMessage: true));

    try {
      final articles = await _repository.refreshFeed(selectedFeedId);
      final feeds = await _repository.getFeeds();
      state = AsyncData(
        current.copyWith(
          feeds: feeds,
          articles: articles,
          isRefreshing: false,
          message: '已刷新',
        ),
      );
    } catch (error) {
      state = AsyncData(
        current.copyWith(isRefreshing: false, message: _messageFor(error)),
      );
    }
  }

  Future<BrowseState> _loadInitialState() async {
    final feeds = await _repository.getFeeds();
    final selectedFeedId = feeds.isEmpty ? null : feeds.first.id;
    final articles = selectedFeedId == null
        ? <Article>[]
        : await _repository.getArticles(selectedFeedId);

    return BrowseState(
      feeds: feeds,
      selectedFeedId: selectedFeedId,
      articles: articles,
    );
  }

  String _messageFor(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map<String, dynamic> && data['error'] is String) {
        return data['error'] as String;
      }
      if (error.type == DioExceptionType.connectionError) {
        return '无法连接后端服务';
      }
    }
    return '操作失败，请稍后再试';
  }
}
