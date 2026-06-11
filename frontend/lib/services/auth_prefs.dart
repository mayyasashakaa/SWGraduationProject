import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'watch_session_sync.dart';

/// API host for both web and mobile on the local network.
///
/// Use the machine IP address so real devices on the same Wi-Fi can reach the
/// backend. If you run a local emulator instead, swap this to `localhost` or
/// `10.0.2.2` as needed.
String finesseApiBase() =>
    kIsWeb ? "http://localhost:5000" : "http://192.168.88.7:5000";

/// Persisted auth + optional remembered email (never store raw password).
class AuthPrefs {
  static const tokenKey = "finesse_auth_token";
  static const savedEmailKey = "finesse_saved_email";
  static const rememberEmailKey = "finesse_remember_email";
  static const userRoleKey = "finesse_user_role";

  static Future<void> saveSession(
    String token, {
    String? email,
    bool rememberEmail = true,
  }) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(tokenKey, token);
    if (rememberEmail && email != null && email.trim().isNotEmpty) {
      await p.setString(savedEmailKey, email.trim().toLowerCase());
      await p.setBool(rememberEmailKey, true);
    } else {
      await p.remove(savedEmailKey);
      await p.setBool(rememberEmailKey, false);
    }
  }

  static Future<void> clearSession() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(tokenKey);
    await p.remove(userRoleKey);
    await p.remove(savedEmailKey);
    await p.remove(rememberEmailKey);
    await WatchSessionSync.push(token: '');
  }

  /// Same rules as [LoginScreen] profile gate → Home vs UserInfo.
  static bool isProfileComplete(Map<String, dynamic> u) {
    bool hasPositiveNum(dynamic v) {
      if (v == null) return false;
      if (v is num) return v > 0;
      final s = v.toString().trim();
      if (s.isEmpty) return false;
      final n = num.tryParse(s);
      return n != null && n > 0;
    }

    final g = u["goal"]?.toString().trim();
    if (g == null || g.isEmpty) return false;
    return hasPositiveNum(u["age"]) &&
        hasPositiveNum(u["height"]) &&
        hasPositiveNum(u["weight"]);
  }
}
