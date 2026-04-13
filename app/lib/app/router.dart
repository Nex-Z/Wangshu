import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/browse/domain/article.dart';
import '../features/browse/presentation/article_detail_page.dart';
import '../features/browse/presentation/browse_page.dart';
import '../features/browse/presentation/feed_management_page.dart';
import '../features/explore/presentation/explore_page.dart';
import '../features/profile/presentation/profile_page.dart';
import '../shared/widgets/app_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/subscriptions',
    routes: [
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/subscriptions',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: BrowsePage()),
            routes: [
              GoRoute(
                path: 'article/:id',
                builder: (context, state) {
                  final article = state.extra;
                  return ArticleDetailPage(
                    article: article is Article ? article : null,
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: '/explore',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ExplorePage()),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ProfilePage()),
          ),
        ],
      ),
      GoRoute(
        path: '/subscriptions/manage',
        builder: (context, state) => const FeedManagementPage(),
      ),
    ],
    errorBuilder: (context, state) =>
        const Scaffold(body: Center(child: Text('页面暂时找不到'))),
  );
});
