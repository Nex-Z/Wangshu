import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/article.dart';
import '../domain/feed.dart';

final browseRepositoryProvider = Provider<BrowseRepository>((ref) {
  return BrowseRepository(ref.watch(dioProvider));
});

class BrowseRepository {
  const BrowseRepository(this._dio);

  final Dio _dio;

  Future<List<Feed>> getFeeds() async {
    final response = await _dio.get<Map<String, dynamic>>('/feeds');
    final feeds = response.data?['feeds'] as List<dynamic>? ?? [];
    return feeds
        .map((item) => Feed.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Feed> addFeed(String url) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/feeds',
      data: {'url': url},
    );
    return Feed.fromJson(response.data?['feed'] as Map<String, dynamic>);
  }

  Future<List<Article>> getArticles(int feedId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/feeds/$feedId/articles',
    );
    final articles = response.data?['articles'] as List<dynamic>? ?? [];
    return articles
        .map((item) => Article.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<Article>> refreshFeed(int feedId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/feeds/$feedId/refresh',
    );
    final articles = response.data?['articles'] as List<dynamic>? ?? [];
    return articles
        .map((item) => Article.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
