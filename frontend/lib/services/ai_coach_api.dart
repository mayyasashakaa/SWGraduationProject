import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_prefs.dart';

class AiCoachApi {
  static Map<String, String> _headers(String token) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  static Future<List<Map<String, dynamic>>> fetchHistory(String token) async {
    final res = await http.get(
      Uri.parse('${finesseApiBase()}/api/auth/ai-chat/history'),
      headers: _headers(token),
    );
    if (res.statusCode != 200) return [];
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (data['messages'] as List?) ?? [];
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<bool> clearHistory(String token) async {
    final res = await http.delete(
      Uri.parse('${finesseApiBase()}/api/auth/ai-chat/history'),
      headers: _headers(token),
    );
    return res.statusCode == 200;
  }

  /// Last 7 days: steps, calories, water, workouts + rule-based tips.
  static Future<Map<String, dynamic>?> fetchWeeklyInsight(String token) async {
    final res = await http.get(
      Uri.parse('${finesseApiBase()}/api/auth/ai-coach/weekly-insight'),
      headers: _headers(token),
    );
    if (res.statusCode != 200) return null;
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}
