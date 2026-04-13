import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_settings.dart';
import '../../browse/presentation/browse_controller.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apiSettings = ref.watch(apiSettingsProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '我的',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '偏好、标签和阅读节奏会在这里管理',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.62),
              ),
            ),
            const SizedBox(height: 24),
            _ProfileItem(
              title: '订阅管理',
              subtitle: '统一管理 RSS 订阅源',
              icon: Icons.rss_feed_rounded,
              onTap: () => context.push('/subscriptions/manage'),
            ),
            const SizedBox(height: 12),
            _ProfileItem(
              title: '后端服务',
              subtitle: apiSettings.maybeWhen(
                data: (settings) => settings.baseUrl,
                orElse: () => defaultApiSettings().baseUrl,
              ),
              icon: Icons.dns_outlined,
              onTap: () => _showApiSettingsSheet(context, ref),
            ),
            const SizedBox(height: 12),
            const _ProfileItem(
              title: '阅读偏好',
              subtitle: '备用字段已在后端准备',
              icon: Icons.tune_rounded,
            ),
            const SizedBox(height: 12),
            const _ProfileItem(
              title: '标签',
              subtitle: '后续用于整理订阅和文章',
              icon: Icons.local_offer_outlined,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showApiSettingsSheet(BuildContext context, WidgetRef ref) {
    final settings = ref
        .read(apiSettingsProvider)
        .maybeWhen(data: (settings) => settings, orElse: defaultApiSettings);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ApiSettingsSheet(
        initialSettings: settings,
        onSaved: (host, port) async {
          await ref
              .read(apiSettingsProvider.notifier)
              .save(host: host, port: port);
          ref.invalidate(browseControllerProvider);
        },
        onReset: () async {
          await ref.read(apiSettingsProvider.notifier).reset();
          ref.invalidate(browseControllerProvider);
        },
      ),
    );
  }
}

class _ProfileItem extends StatelessWidget {
  const _ProfileItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.62),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.34),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApiSettingsSheet extends StatefulWidget {
  const _ApiSettingsSheet({
    required this.initialSettings,
    required this.onSaved,
    required this.onReset,
  });

  final ApiSettings initialSettings;
  final Future<void> Function(String host, String port) onSaved;
  final Future<void> Function() onReset;

  @override
  State<_ApiSettingsSheet> createState() => _ApiSettingsSheetState();
}

class _ApiSettingsSheetState extends State<_ApiSettingsSheet> {
  late final TextEditingController _hostController;
  late final TextEditingController _portController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _hostController = TextEditingController(text: widget.initialSettings.host);
    _portController = TextEditingController(text: widget.initialSettings.port);
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '后端服务',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _hostController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: '服务器地址',
                hintText: '127.0.0.1',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _portController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _save(context),
              decoration: const InputDecoration(
                labelText: '端口',
                hintText: '8080',
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '当前地址：http://${normalizeApiHost(_hostController.text)}:${_portController.text.trim()}/api',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.58),
              ),
            ),
            if (defaultTargetPlatform == TargetPlatform.android) ...[
              const SizedBox(height: 6),
              Text(
                'Android 模拟器访问电脑本机服务请使用 10.0.2.2',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.58),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton(
                  onPressed: _saving ? null : () => _reset(context),
                  child: const Text('恢复默认'),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: _saving ? null : () => _save(context),
                  child: Text(_saving ? '保存中' : '保存'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    final host = normalizeApiHost(_hostController.text);
    final port = _portController.text.trim();
    final portValue = int.tryParse(port);
    if (host.isEmpty ||
        portValue == null ||
        portValue <= 0 ||
        portValue > 65535) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请输入有效的地址和端口')));
      return;
    }

    setState(() {
      _saving = true;
    });
    await widget.onSaved(host, port);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('后端服务地址已保存')));
      context.pop();
    }
  }

  Future<void> _reset(BuildContext context) async {
    setState(() {
      _saving = true;
    });
    await widget.onReset();
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已恢复默认后端地址')));
      context.pop();
    }
  }
}
