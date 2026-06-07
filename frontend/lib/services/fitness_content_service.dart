import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

String fitnessApiBase() =>
    kIsWeb ? "http://localhost:5000" : "http://192.168.88.10:5000";

class FitnessContentService {
  static Future<Map<String, dynamic>?> fetchWeeklyPlan(
    String token, {
    String? weekStart,
  }) async {
    final q = (weekStart != null && weekStart.isNotEmpty)
        ? "?weekStart=$weekStart"
        : "";
    final res = await http.get(
      Uri.parse("${fitnessApiBase()}/api/auth/weeklyWorkoutPlan$q"),
      headers: {"Authorization": "Bearer $token"},
    );
    if (res.statusCode != 200) return null;
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }

  static Future<Map<String, dynamic>?> fetchExercise(
    String token,
    int exerciseId,
  ) async {
    final res = await http.get(
      Uri.parse("${fitnessApiBase()}/api/auth/exercise/$exerciseId"),
      headers: {"Authorization": "Bearer $token"},
    );
    if (res.statusCode != 200) return null;
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }

  static Future<Map<String, dynamic>?> fetchChallenges(String token) async {
    final res = await http.get(
      Uri.parse("${fitnessApiBase()}/api/auth/challenges"),
      headers: {"Authorization": "Bearer $token"},
    );
    if (res.statusCode != 200) return null;
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }

  static Future<bool> joinChallenge(String token, int challengeId) async {
    final res = await http.post(
      Uri.parse("${fitnessApiBase()}/api/auth/joinChallenge"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"challenge_id": challengeId}),
    );
    return res.statusCode == 200;
  }

  static Future<bool> leaveChallenge(String token, int challengeId) async {
    final res = await http.post(
      Uri.parse("${fitnessApiBase()}/api/auth/leaveChallenge"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"challenge_id": challengeId}),
    );
    return res.statusCode == 200;
  }

  static Future<Map<String, dynamic>?> checkInChallenge(
    String token,
    int challengeId,
  ) async {
    final res = await http.post(
      Uri.parse("${fitnessApiBase()}/api/auth/challengeCheckIn"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"challenge_id": challengeId}),
    );
    if (res.statusCode != 200) return null;
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }
}
