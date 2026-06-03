import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_prefs.dart';
import 'reminder_notification_service.dart';

class SupportNotificationService {
  SupportNotificationService._();
  static Timer? _timer;
  static bool _running = false;

  static String _keyForUser(int userId) => "support_last_seen_msg_$userId";

  static Future<void> start(String token) async {
    if (_running) return;
    _running = true;
    await ReminderNotificationService.requestPermissions();
    await _poll(token, bootstrapIfMissing: true);
    _timer = Timer.periodic(const Duration(seconds: 25), (_) {
      _poll(token);
    });
  }

  static Future<void> stop() async {
    _running = false;
    _timer?.cancel();
    _timer = null;
  }

  static Future<void> _poll(
    String token, {
    bool bootstrapIfMissing = false,
  }) async {
    try {
      final p = await SharedPreferences.getInstance();
      final knownUserId = p.getInt("support_last_user_id");
      int since = 0;
      bool hasSince = false;
      if (knownUserId != null) {
        final k = _keyForUser(knownUserId);
        final v = p.getInt(k);
        if (v != null && v > 0) {
          since = v;
          hasSince = true;
        }
      }

      final uri = Uri.parse(
        "${finesseApiBase()}/api/auth/support/notifications",
      ).replace(queryParameters: {"since_message_id": since.toString()});
      final res = await http.get(
        uri,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );
      if (res.statusCode != 200) return;
      final out = jsonDecode(res.body) as Map<String, dynamic>;
      final userId = (out["viewer_user_id"] as num?)?.toInt();
      final latest = (out["latestMessageId"] as num?)?.toInt() ?? 0;
      final list = (out["notifications"] as List?) ?? const [];
      if (userId == null) return;

      await p.setInt("support_last_user_id", userId);
      final k = _keyForUser(userId);
      final old = p.getInt(k) ?? 0;

      if (bootstrapIfMissing && !hasSince) {
        await p.setInt(k, latest > 0 ? latest : old);
        return;
      }

      for (final item in list) {
        if (item is! Map) continue;
        final m = Map<String, dynamic>.from(item);
        final messageId = (m["message_id"] as num?)?.toInt() ?? 0;
        if (messageId <= old) continue;
        await ReminderNotificationService.showSupportNotification(
          id: messageId,
          title: (m["title"] ?? "New support message").toString(),
          body: (m["body"] ?? "").toString(),
        );
      }

      if (latest > old) {
        await p.setInt(k, latest);
      }
    } catch (_) {
      // silent; polling should never crash UI
    }
  }
}
