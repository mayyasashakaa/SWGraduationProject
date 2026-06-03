import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_prefs.dart';

/// Pushes auth token + API base URL to the Apple Watch companion (iOS only).
class WatchSessionSync {
  WatchSessionSync._();

  static const _channel = MethodChannel('com.finesse/watch_session');

  static Future<void> syncFromPrefs() async {
    if (kIsWeb || !Platform.isIOS) return;
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AuthPrefs.tokenKey) ?? '';
    await _push(token: token, apiBase: finesseApiBase());
  }

  static Future<void> push({required String? token}) async {
    await _push(token: token ?? '', apiBase: finesseApiBase());
  }

  static Future<void> _push({
    required String token,
    required String apiBase,
  }) async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      await _channel.invokeMethod<void>('sync', {
        'token': token,
        'apiBase': apiBase,
      });
    } catch (e) {
      debugPrint('WatchSessionSync: $e');
    }
  }
}
