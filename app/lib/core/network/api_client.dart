import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_settings.dart';

final dioProvider = Provider<Dio>((ref) {
  final settings = ref
      .watch(apiSettingsProvider)
      .maybeWhen(data: (settings) => settings, orElse: defaultApiSettings);
  final dio = Dio(
    BaseOptions(
      baseUrl: settings.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 60),
      headers: {'Content-Type': 'application/json'},
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});
