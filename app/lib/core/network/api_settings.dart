import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_settings_store.dart';

const configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

final apiSettingsStoreProvider = Provider<ApiSettingsStore>((ref) {
  return const ApiSettingsStore();
});

final apiSettingsProvider =
    AsyncNotifierProvider<ApiSettingsNotifier, ApiSettings>(
      ApiSettingsNotifier.new,
    );

class ApiSettings {
  const ApiSettings({required this.host, required this.port});

  final String host;
  final String port;

  String get baseUrl => 'http://$host:$port/api';

  ApiSettings copyWith({String? host, String? port}) {
    return ApiSettings(host: host ?? this.host, port: port ?? this.port);
  }
}

class ApiSettingsNotifier extends AsyncNotifier<ApiSettings> {
  late final ApiSettingsStore _store;

  @override
  Future<ApiSettings> build() async {
    _store = ref.watch(apiSettingsStoreProvider);
    final defaults = defaultApiSettings();
    final saved = await _store.load();
    return saved ??
        ApiSettings(host: normalizeApiHost(defaults.host), port: defaults.port);
  }

  Future<void> save({required String host, required String port}) async {
    final settings = ApiSettings(
      host: normalizeApiHost(host),
      port: port.trim(),
    );
    state = AsyncData(settings);
    await _store.save(settings);
  }

  Future<void> reset() async {
    final defaults = defaultApiSettings();
    state = AsyncData(defaults);
    await _store.reset();
  }
}

ApiSettings defaultApiSettings() {
  final uri = Uri.tryParse(configuredBaseUrl);
  if (uri != null && uri.host.isNotEmpty && uri.hasPort) {
    return ApiSettings(host: uri.host, port: uri.port.toString());
  }

  return ApiSettings(host: _defaultHostForPlatform(), port: '8080');
}

String _defaultHostForPlatform() {
  if (defaultTargetPlatform == TargetPlatform.android) {
    return '10.0.2.2';
  }
  return '127.0.0.1';
}

String normalizeApiHost(String value) {
  final rawHost = value.trim();
  final uri = Uri.tryParse(rawHost);
  final host = uri != null && uri.host.isNotEmpty
      ? uri.host
      : rawHost.split('/').first.split(':').first;

  if (defaultTargetPlatform == TargetPlatform.android &&
      (host == '127.0.0.1' || host == 'localhost' || host == '0.0.0.0')) {
    return '10.0.2.2';
  }
  return host;
}
