import 'package:app/app/app.dart';
import 'package:app/features/browse/data/browse_repository.dart';
import 'package:app/features/browse/domain/article.dart';
import 'package:app/features/browse/domain/feed.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the Wangshu app shell', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          browseRepositoryProvider.overrideWithValue(_FakeBrowseRepository()),
        ],
        child: const WangshuApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('订阅'), findsWidgets);
    expect(find.text('探索'), findsOneWidget);
    expect(find.text('我的'), findsOneWidget);
  });
}

class _FakeBrowseRepository extends BrowseRepository {
  _FakeBrowseRepository() : super(Dio());

  @override
  Future<List<Feed>> getFeeds() async => [];

  @override
  Future<Feed> addFeed({required String title, required String url}) {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteFeed(int feedId) async {}

  @override
  Future<List<Article>> getArticles(int feedId) async => [];

  @override
  Future<List<Article>> getTimelineArticles() async => [];

  @override
  Future<List<Article>> refreshFeed(int feedId) async => [];

  @override
  Future<Feed> updateFeed({
    required int feedId,
    required String title,
    required String url,
  }) {
    throw UnimplementedError();
  }
}
