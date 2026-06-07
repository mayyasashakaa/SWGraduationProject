import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

String workoutLogBaseUrl() =>
    kIsWeb ? "http://localhost:5000" : "http://192.168.88.10:5000";

class WorkoutLogService {
  /// Logs a completed session; [minutes] should match the session you finished.
  static Future<bool> logSession({
    required String token,
    required int minutes,
    String? note,
  }) async {
    if (minutes < 1) return false;
    final body = <String, dynamic>{"minutes": minutes};
    if (note != null && note.trim().isNotEmpty) {
      body["note"] = note.trim();
    }
    final res = await http.post(
      Uri.parse("${workoutLogBaseUrl()}/api/auth/logWorkoutSession"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode(body),
    );
    return res.statusCode == 200;
  }
}
