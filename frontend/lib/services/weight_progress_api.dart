import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

String _weightApiBase() =>
    kIsWeb ? "http://localhost:5000" : "http://192.168.88.10:5000";

class WeightProgressApi {
  /// Entries (ascending by date) + optional [insight] map from backend.
  static Future<
    ({List<Map<String, dynamic>> entries, Map<String, dynamic>? insight})
  >
  getProgress(String token) async {
    final res = await http.get(
      Uri.parse("${_weightApiBase()}/api/auth/getProgress"),
      headers: {"Authorization": "Bearer $token"},
    );
    if (res.statusCode != 200) {
      return (entries: <Map<String, dynamic>>[], insight: null);
    }
    final decoded = jsonDecode(res.body);
    if (decoded is List<dynamic>) {
      final list = decoded
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      return (entries: list, insight: null);
    }
    if (decoded is Map<String, dynamic>) {
      final m = Map<String, dynamic>.from(decoded);
      final raw = m["entries"];
      final list = raw is List<dynamic>
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : <Map<String, dynamic>>[];
      final ins = m["insight"];
      final insight = ins is Map<String, dynamic>
          ? Map<String, dynamic>.from(ins)
          : null;
      return (entries: list, insight: insight);
    }
    return (entries: <Map<String, dynamic>>[], insight: null);
  }

  static Future<Map<String, dynamic>?> getUser(String token) async {
    final res = await http.get(
      Uri.parse("${_weightApiBase()}/api/auth/getUserData"),
      headers: {"Authorization": "Bearer $token"},
    );
    if (res.statusCode != 200) return null;
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }

  static Future<http.Response> logWeight(
    String token, {
    required double weightKg,
    double? bodyFatPct,
    String? recordDateYmd,
  }) async {
    final body = <String, dynamic>{"weight": weightKg};
    if (bodyFatPct != null) body["body_fat"] = bodyFatPct;
    if (recordDateYmd != null) body["record_date"] = recordDateYmd;
    return http.post(
      Uri.parse("${_weightApiBase()}/api/auth/logWeight"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode(body),
    );
  }

  static Future<http.Response> setTarget(String token, double targetKg) {
    return http.post(
      Uri.parse("${_weightApiBase()}/api/auth/weightTarget"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"target_weight": targetKg}),
    );
  }
}
