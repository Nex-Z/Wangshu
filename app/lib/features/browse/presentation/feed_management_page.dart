import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../domain/feed.dart';
import 'browse_controller.dart';

class FeedManagementPage extends ConsumerStatefulWidget {
  const FeedManagementPage({super.key});

  @override
  ConsumerState<FeedManagementPage> createState() => _FeedManagementPageState();
}

class _FeedManagementPageState extends ConsumerState<FeedManagementPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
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

    final stateAsync = ref.watch(browseControllerProvider);
    return Scaffold(
      body: SafeArea(
        child: stateAsync.when(
          data: (state) {
            final feeds = _filterFeeds(state.feeds, _query);
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '订阅管理',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton.filledTonal(
                        onPressed: state.isRefreshing ? null : _showCreateSheet,
                        icon: const Icon(Icons.add_rounded),
                        tooltip: '新增订阅源',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _query = value.trim();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: '搜索订阅源名称或 URL',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _query = '';
                                });
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: feeds.isEmpty
                        ? Center(
                            child: Text(
                              state.feeds.isEmpty ? '还没有订阅源' : '没有匹配的订阅源',
                            ),
                          )
                        : _query.isEmpty
                        ? ReorderableListView.builder(
                            buildDefaultDragHandles: false,
                            itemCount: feeds.length,
                            onReorder: (oldIndex, newIndex) =>
                                _reorderFeeds(feeds, oldIndex, newIndex),
                            itemBuilder: (context, index) {
                              final feed = feeds[index];
                              return Padding(
                                key: ValueKey(feed.id),
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _FeedTile(
                                  feed: feed,
                                  busy: state.isRefreshing,
                                  dragIndex: index,
                                  onTap: () => _showFeedActions(feed),
                                ),
                              );
                            },
                          )
                        : ListView.separated(
                            itemCount: feeds.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final feed = feeds[index];
                              return _FeedTile(
                                feed: feed,
                                busy: state.isRefreshing,
                                onTap: () => _showFeedActions(feed),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: ElevatedButton(
              onPressed: () =>
                  ref.read(browseControllerProvider.notifier).reload(),
              child: const Text('重试'),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _reorderFeeds(
    List<Feed> feeds,
    int oldIndex,
    int newIndex,
  ) async {
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    final reordered = [...feeds];
    final feed = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, feed);
    await ref.read(browseControllerProvider.notifier).reorderFeeds(reordered);
  }

  List<Feed> _filterFeeds(List<Feed> feeds, String query) {
    if (query.isEmpty) {
      return feeds;
    }
    final normalized = query.toLowerCase();
    return feeds.where((feed) {
      return feed.title.toLowerCase().contains(normalized) ||
          feed.url.toLowerCase().contains(normalized);
    }).toList();
  }

  Future<void> _showCreateSheet() async {
    final result = await _showFeedInputSheet(title: '新增订阅源', confirmText: '新增');

    if (result == null) {
      return;
    }
    if (!_validateInput(result)) {
      return;
    }
    await ref
        .read(browseControllerProvider.notifier)
        .addFeed(title: result.title, url: result.url);
  }

  Future<void> _showEditSheet(Feed feed) async {
    final result = await _showFeedInputSheet(
      title: '编辑订阅源',
      initialTitle: feed.title,
      initialUrl: feed.url,
      confirmText: '保存',
    );

    if (result == null) {
      return;
    }
    if (!_validateInput(result)) {
      return;
    }
    await ref
        .read(browseControllerProvider.notifier)
        .updateFeed(feedId: feed.id, title: result.title, url: result.url);
  }

  Future<void> _showFeedActions(Feed feed) async {
    final action = await showModalBottomSheet<_FeedAction>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feed.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  feed.url,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('编辑订阅源'),
                  onTap: () => context.pop(_FeedAction.edit),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_outline_rounded),
                  title: const Text('删除订阅源'),
                  textColor: Theme.of(context).colorScheme.error,
                  iconColor: Theme.of(context).colorScheme.error,
                  onTap: () => context.pop(_FeedAction.delete),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (action == _FeedAction.edit) {
      await _showEditSheet(feed);
    }
    if (action == _FeedAction.delete) {
      await _confirmDelete(feed);
    }
  }

  bool _validateInput(_FeedInputResult result) {
    if (result.title.isEmpty || result.url.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('请输入标题和订阅源 URL')));
      }
      return false;
    }
    return true;
  }

  Future<_FeedInputResult?> _showFeedInputSheet({
    required String title,
    required String confirmText,
    String initialTitle = '',
    String initialUrl = '',
  }) {
    return showModalBottomSheet<_FeedInputResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _FeedInputSheet(
        title: title,
        confirmText: confirmText,
        initialTitle: initialTitle,
        initialUrl: initialUrl,
      ),
    );
  }

  Future<void> _confirmDelete(Feed feed) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('删除订阅源'),
          content: Text('确认删除“${feed.title}”？相关文章也会一起删除。'),
          actions: [
            TextButton(
              onPressed: () => context.pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => context.pop(true),
              child: const Text('删除'),
            ),
          ],
        );
      },
    );
    if (confirm == true) {
      await ref.read(browseControllerProvider.notifier).deleteFeed(feed.id);
    }
  }
}

class _FeedInputResult {
  const _FeedInputResult({required this.title, required this.url});

  final String title;
  final String url;
}

enum _FeedAction { edit, delete }

class _FeedInputSheet extends StatefulWidget {
  const _FeedInputSheet({
    required this.title,
    required this.confirmText,
    required this.initialTitle,
    required this.initialUrl,
  });

  final String title;
  final String confirmText;
  final String initialTitle;
  final String initialUrl;

  @override
  State<_FeedInputSheet> createState() => _FeedInputSheetState();
}

class _FeedInputSheetState extends State<_FeedInputSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _urlController = TextEditingController(text: widget.initialUrl);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.title,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: '少数派',
                labelText: '订阅源标题',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlController,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(context),
              decoration: const InputDecoration(
                hintText: 'https://example.com/feed.xml',
                labelText: '订阅源 URL',
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _submit(context),
                child: Text(widget.confirmText),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submit(BuildContext context) {
    context.pop(
      _FeedInputResult(
        title: _titleController.text.trim(),
        url: _urlController.text.trim(),
      ),
    );
  }
}

class _FeedTile extends StatelessWidget {
  const _FeedTile({
    required this.feed,
    required this.busy,
    required this.onTap,
    this.dragIndex,
  });

  final Feed feed;
  final bool busy;
  final VoidCallback onTap;
  final int? dragIndex;

  @override
  Widget build(BuildContext context) {
    final dragIndex = this.dragIndex;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      feed.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      feed.url,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '更新时间 ${DateFormat('MM-dd HH:mm').format(feed.updatedAt.toLocal())}',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
              if (dragIndex != null)
                ReorderableDragStartListener(
                  index: dragIndex,
                  enabled: !busy,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Icon(
                      Icons.drag_handle_rounded,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.42),
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Icon(
                    Icons.more_horiz_rounded,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.42),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
