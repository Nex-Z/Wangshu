import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/article.dart';
import '../domain/feed.dart';
import 'browse_controller.dart';

class BrowsePage extends ConsumerStatefulWidget {
  const BrowsePage({super.key});

  @override
  ConsumerState<BrowsePage> createState() => _BrowsePageState();
}

class _BrowsePageState extends ConsumerState<BrowsePage> {
  final _urlController = TextEditingController();

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
        data: _buildLoaded,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _LoadError(
          onRetry: () => ref.read(browseControllerProvider.notifier).reload(),
        ),
      ),
    );
  }

  Widget _buildLoaded(BrowseState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BrowseHeader(
            selectedFeed: state.selectedFeed,
            onRefresh: state.isRefreshing
                ? null
                : () => ref
                      .read(browseControllerProvider.notifier)
                      .refreshSelected(),
          ),
          const SizedBox(height: 18),
          _AddFeedBar(
            controller: _urlController,
            busy: state.isRefreshing,
            onSubmit: _addFeed,
          ),
          const SizedBox(height: 16),
          _FeedSelector(
            feeds: state.feeds,
            selectedFeedId: state.selectedFeedId,
            onSelected: (feed) {
              ref.read(browseControllerProvider.notifier).selectFeed(feed.id);
            },
          ),
          const SizedBox(height: 14),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(browseControllerProvider.notifier).refreshSelected(),
              child: _ArticleList(
                articles: state.articles,
                isRefreshing: state.isRefreshing,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addFeed() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('输入订阅源 URL')));
      return;
    }

    await ref.read(browseControllerProvider.notifier).addFeed(url);
    if (mounted) {
      _urlController.clear();
    }
  }
}

class _BrowseHeader extends StatelessWidget {
  const _BrowseHeader({required this.selectedFeed, required this.onRefresh});

  final Feed? selectedFeed;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final subtitle = selectedFeed == null
        ? '添加一个 RSS 源，开始整理自己的信息入口'
        : selectedFeed!.title;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '浏览',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.66),
                ),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded),
          tooltip: '刷新',
        ),
      ],
    );
  }
}

class _AddFeedBar extends StatelessWidget {
  const _AddFeedBar({
    required this.controller,
    required this.busy,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool busy;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => busy ? null : onSubmit(),
            decoration: const InputDecoration(
              hintText: 'https://example.com/feed.xml',
              prefixIcon: Icon(Icons.rss_feed_rounded),
            ),
          ),
        ),
        const SizedBox(width: 10),
        ElevatedButton(
          onPressed: busy ? null : onSubmit,
          child: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('添加'),
        ),
      ],
    );
  }
}

class _FeedSelector extends StatelessWidget {
  const _FeedSelector({
    required this.feeds,
    required this.selectedFeedId,
    required this.onSelected,
  });

  final List<Feed> feeds;
  final int? selectedFeedId;
  final ValueChanged<Feed> onSelected;

  @override
  Widget build(BuildContext context) {
    if (feeds.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: feeds.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final feed = feeds[index];
          return ChoiceChip(
            selected: feed.id == selectedFeedId,
            label: Text(feed.title),
            labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            onSelected: (_) => onSelected(feed),
          );
        },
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
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.16),
          Icon(
            Icons.auto_stories_outlined,
            size: 44,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 14),
          Text(
            isRefreshing ? '正在读取订阅源' : '还没有文章',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '添加 RSS 源后，文章会出现在这里',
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

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          context.push('/browse/article/${article.id}', extra: article);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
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
              const SizedBox(height: 8),
              Text(
                article.summary.isEmpty ? '暂无摘要' : article.summary,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.68),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.44),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('MM月dd日 HH:mm').format(date.toLocal()),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.chevron_right_rounded,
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
