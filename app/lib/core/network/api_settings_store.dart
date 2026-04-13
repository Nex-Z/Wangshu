import 'package:flutter/services.dart';

import 'api_settings.dart';

const _channel = MethodChannel('wangshu/api_settings');

class ApiSettingsStore {
  const ApiSettingsStore();

  Future<ApiSettings?> load() async {
    try {
      final value = await _channel.invokeMapMethod<String, String>('load');
      if (value == null) {
        return null;
      }
      final host = value['host'];
      final port = value['port'];
      if (host == null || port == null) {
        return null;
      }
      return ApiSettings(host: normalizeApiHost(host), port: port);
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> save(ApiSettings settings) async {
    try {
      await _channel.invokeMethod<void>('save', {
        'host': settings.host,
        'port': settings.port,
      });
    } on MissingPluginException {
      return;
    }
  }

  Future<void> reset() async {
    try {
      await _channel.invokeMethod<void>('reset');
    } on MissingPluginException {
      return;
    }
  }
}
