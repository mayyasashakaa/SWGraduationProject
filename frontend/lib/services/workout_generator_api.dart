import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

String _base() => kIsWeb ? "http://localhost:5000" : "http://192.168.88.10:5000";

/// Server-built session from [exercises] (goal + experience heuristics).
class WorkoutGeneratorApi {
  static Future<Map<String, dynamic>?> generate(
    String token, {
    String experience = "intermediate",
  }) async {
    final res = await http.post(
      Uri.parse("${_base()}/api/auth/workout/generate"),
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode({"experience": experience}),
    );
    if (res.statusCode != 200) return null;
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }
}
