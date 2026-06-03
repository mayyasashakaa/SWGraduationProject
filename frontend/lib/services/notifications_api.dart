import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_prefs.dart';

class AppNotification {
  AppNotification({
    required this.id,
    required this.source,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.read,
    this.payload,
  });

  final String id;
  final String source;
  final String type;
  final String title;
  final String body;
  final DateTime? createdAt;
  final bool read;
  final Map<String, dynamic>? payload;

  factory AppNotification.fromJson(Map<String, dynamic> j) {
    return AppNotification(
      id: j['id']?.toString() ?? '',
      source: j['source']?.toString() ?? 'app',
      type: j['type']?.toString() ?? 'general',
      title: j['title']?.toString() ?? 'Notification',
      body: j['body']?.toString() ?? '',
      createdAt: DateTime.tryParse(j['created_at']?.toString() ?? ''),
      read: j['read'] == true,
      payload: j['payload'] is Map
          ? Map<String, dynamic>.from(j['payload'] as Map)
          : null,
    );
  }
}

class NotificationsApi {
  static String get _base => '${finesseApiBase()}/api/auth/notifications';

  static Map<String, String> _headers(String token) => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

  static Future<({List<AppNotification> items, int unreadCount})> fetch(
    String token, {
    int limit = 50,
  }) async {
    final uri = Uri.parse(_base).replace(
      queryParameters: {'limit': limit.toString()},
    );
    final res = await http.get(uri, headers: _headers(token));
    if (res.statusCode != 200) {
      throw Exception('Failed to load notifications (${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (data['notifications'] as List?) ?? const [];
    final items = list
        .whereType<Map>()
        .map((e) => AppNotification.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final unread = (data['unreadCount'] as num?)?.toInt() ?? 0;
    return (items: items, unreadCount: unread);
  }

  static Future<void> markRead(String token, String id) async {
    final res = await http.patch(
      Uri.parse('$_base/$id/read'),
      headers: _headers(token),
    );
    if (res.statusCode != 200) {
      throw Exception('Could not mark notification read');
    }
  }

  static Future<void> markAllRead(String token) async {
    final res = await http.post(
      Uri.parse('$_base/read-all'),
      headers: _headers(token),
    );
    if (res.statusCode != 200) {
      throw Exception('Could not mark all read');
    }
  }
}
