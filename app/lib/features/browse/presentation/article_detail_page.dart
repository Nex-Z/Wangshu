import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../domain/article.dart';

class ArticleDetailPage extends StatelessWidget {
  const ArticleDetailPage({super.key, required this.article});

  final Article? article;

  @override
  Widget build(BuildContext context) {
    final item = article;
    if (item == null) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.article_outlined, size: 42),
                const SizedBox(height: 12),
                const Text('文章需要从列表进入'),
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () => context.go('/subscriptions'),
                  child: const Text('回到订阅'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final date = item.publishedAt ?? item.createdAt;
    final body = _plainText(item.content.isEmpty ? item.summary : item.content);

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            pinned: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => context.pop(),
            ),
            title: const Text('阅读'),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
            sliver: SliverList.list(
              children: [
                Text(
                  item.title,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.18,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  DateFormat('yyyy年MM月dd日 HH:mm').format(date.toLocal()),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.56),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  body.isEmpty ? '原文暂时没有可读正文。' : body,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    height: 1.72,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  '原文链接',
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  item.url,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _plainText(String value) {
    final withoutTags = value.replaceAll(RegExp('<[^>]*>'), ' ');
    return withoutTags.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
