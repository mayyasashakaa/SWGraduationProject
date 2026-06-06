import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_prefs.dart';

/// Pushes auth token + API base URL to the Apple Watch companion (iOS only).
class WatchSessionSync {
  WatchSessionSync._();

  static const _iosChannel = MethodChannel('com.finesse/watch_session');
  static const _androidChannel = MethodChannel('com.finesse/wear_session');

  static Future<void> syncFromPrefs() async {
    if (kIsWeb) return;
    if (!Platform.isIOS && !Platform.isAndroid) return;
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AuthPrefs.tokenKey) ?? '';
    await _push(token: token, apiBase: finesseApiBase());
  }

  static Future<void> push({required String? token}) async {
    if (kIsWeb) return;
    if (!Platform.isIOS && !Platform.isAndroid) return;
    await _push(token: token ?? '', apiBase: finesseApiBase());
  }

  static Future<void> _push({
    required String token,
    required String apiBase,
  }) async {
    if (kIsWeb) return;
    try {
      if (Platform.isIOS) {
        await _iosChannel.invokeMethod<void>('sync', {
          'token': token,
          'apiBase': apiBase,
        });
      } else if (Platform.isAndroid) {
        await _androidChannel.invokeMethod<void>('sync', {
          'token': token,
          'apiBase': apiBase,
        });
      }
    } catch (e) {
      debugPrint('WatchSessionSync: $e');
    }
  }
}
