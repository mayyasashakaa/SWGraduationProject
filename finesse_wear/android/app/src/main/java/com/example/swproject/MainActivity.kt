package com.example.swproject

import android.content.SharedPreferences
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.finesse/wear_session"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            if (call.method == "sync") {
                val token = call.argument<String>("token") ?: ""
                val apiBase = call.argument<String>("apiBase") ?: ""

                // نحفظ الـ token والـ API URL في SharedPreferences
                // نفس المفاتيح اللي بتقراها WearSharedConfig.dart
                val prefs: SharedPreferences = getSharedPreferences(
                    "FlutterSharedPreferences",
                    MODE_PRIVATE
                )
                prefs.edit()
                    .putString("flutter.finesse_auth_token", token)
                    .putString("flutter.finesse_api_base_url", apiBase)
                    .apply()

                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }
}
