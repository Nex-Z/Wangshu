import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/article.dart';
import 'browse_controller.dart';

class BrowsePage extends ConsumerWidget {
  const BrowsePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(browseControllerProvider, (previous, next) {
      final previousMessage = previous?.asData?.value.message;
      final message = next.asData?.value.message;
      if (message != null && message != previousMessage) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    });

    final browseState = ref.watch(browseControllerProvider);
    return SafeArea(
      child: browseState.when(
        data: (state) => _LoadedView(state: state),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _LoadError(
          onRetry: () => ref.read(browseControllerProvider.notifier).reload(),
        ),
      ),
    );
  }
}

class _LoadedView extends ConsumerWidget {
  const _LoadedView({required this.state});

  final BrowseState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(
            sourceCount: state.feeds.length,
            selectedFeedTitle: state.selectedFeed?.title,
            onManage: () => context.push('/subscriptions/manage'),
            onRefresh: state.isRefreshing
                ? null
                : () => ref
                      .read(browseControllerProvider.notifier)
                      .refreshCurrentFeed(),
          ),
          const SizedBox(height: 14),
          _FeedFilterBar(
            state: state,
            onSelected: (feedId) =>
                ref.read(browseControllerProvider.notifier).selectFeed(feedId),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref
                  .read(browseControllerProvider.notifier)
                  .refreshCurrentFeed(),
              child: _ArticleList(
                articles: state.visibleArticles,
                isRefreshing: state.isRefreshing,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.sourceCount,
    required this.selectedFeedTitle,
    required this.onManage,
    required this.onRefresh,
  });

  final int sourceCount;
  final String? selectedFeedTitle;
  final VoidCallback onManage;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '订阅',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                ),
              ),
            ),
            IconButton.filledTonal(
              onPressed: onManage,
              icon: const Icon(Icons.rss_feed_rounded),
              tooltip: '管理订阅源',
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded),
              tooltip: selectedFeedTitle == null ? '刷新全部' : '刷新当前订阅',
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          selectedFeedTitle == null
              ? '按时间查看来自 $sourceCount 个来源的文章'
              : '正在查看 $selectedFeedTitle',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.66),
          ),
        ),
      ],
    );
  }
}

class _FeedFilterBar extends StatelessWidget {
  const _FeedFilterBar({required this.state, required this.onSelected});

  final BrowseState state;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    if (state.feeds.isEmpty) {
      return const SizedBox.shrink();
    }

    final selectedFeedId = state.selectedFeedId;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: state.feeds.length + 1,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _FeedFilterChip(
              label: '全部',
              selected: selectedFeedId == null,
              onSelected: () => onSelected(null),
            );
          }

          final feed = state.feedsByLatestArticle[index - 1];
          return _FeedFilterChip(
            label: feed.title,
            selected: selectedFeedId == feed.id,
            onSelected: () => onSelected(feed.id),
          );
        },
      ),
    );
  }
}

class _FeedFilterChip extends StatelessWidget {
  const _FeedFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: selected ? colorScheme.onPrimary : colorScheme.onSurface,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
      ),
      selectedColor: AppTheme.appleBlue,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide(
        color: selected
            ? AppTheme.appleBlue
            : colorScheme.outline.withValues(alpha: 0.2),
      ),
    );
  }
}

class _ArticleList extends StatelessWidget {
  const _ArticleList({required this.articles, required this.isRefreshing});

  final List<Article> articles;
  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    if (articles.isEmpty) {
      return ListView(
        children: [
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.18),
          Icon(
            Icons.auto_stories_outlined,
            size: 44,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 14),
          Text(
            isRefreshing ? '正在拉取订阅信息' : '暂时没有订阅内容',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '去“管理订阅源”添加 RSS 订阅',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.62),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: articles.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _ArticleTile(article: articles[index]),
    );
  }
}

class _ArticleTile extends StatelessWidget {
  const _ArticleTile({required this.article});

  final Article article;

  @override
  Widget build(BuildContext context) {
    final date = article.publishedAt ?? article.createdAt;
    final sourceTitle = article.sourceTitle.isEmpty
        ? '未标记来源'
        : article.sourceTitle;

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.push(
          '/subscriptions/article/${article.id}',
          extra: article,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                article.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                article.summary.isEmpty ? '暂无摘要' : article.summary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.25,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.68),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      sourceTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppTheme.appleBlue,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.44),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      DateFormat('MM月dd日 HH:mm').format(date.toLocal()),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppTheme.appleBlue,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 42),
            const SizedBox(height: 14),
            Text(
              '无法连接后端服务',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              '确认 Go 服务正在运行后重试',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            ElevatedButton(onPressed: onRetry, child: const Text('重试')),
          ],
        ),
      ),
    );
  }
}
