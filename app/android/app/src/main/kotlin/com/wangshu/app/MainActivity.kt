package com.wangshu.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "wangshu/api_settings"
    private val preferencesName = "wangshu_api_settings"
    private val hostKey = "host"
    private val portKey = "port"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            val preferences = getSharedPreferences(preferencesName, MODE_PRIVATE)
            when (call.method) {
                "load" -> {
                    val host = preferences.getString(hostKey, null)
                    val port = preferences.getString(portKey, null)
                    if (host == null || port == null) {
                        result.success(null)
                    } else {
                        result.success(mapOf(hostKey to host, portKey to port))
                    }
                }
                "save" -> {
                    val host = call.argument<String>(hostKey)
                    val port = call.argument<String>(portKey)
                    if (host.isNullOrBlank() || port.isNullOrBlank()) {
                        result.error("INVALID_ARGUMENTS", "host and port are required", null)
                    } else {
                        preferences.edit()
                            .putString(hostKey, host)
                            .putString(portKey, port)
                            .apply()
                        result.success(null)
                    }
                }
                "reset" -> {
                    preferences.edit().clear().apply()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
