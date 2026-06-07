import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Same host logic as [HomeScreen] dashboard calls.
String mealIntakeBaseUrl() =>
    kIsWeb ? "http://localhost:5000" : "http://192.168.88.10:5000";

class MealIntakeService {
  static Future<bool> log({
    required String token,
    int? mealId,
    required int calories,
    String? note,
  }) async {
    final body = <String, dynamic>{"calories": calories};
    if (mealId != null) body["meal_id"] = mealId;
    if (note != null && note.trim().isNotEmpty) {
      body["note"] = note.trim();
    }
    final res = await http.post(
      Uri.parse("${mealIntakeBaseUrl()}/api/auth/logMealIntake"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode(body),
    );
    return res.statusCode == 200;
  }

  static Future<bool> deleteEntry({
    required String token,
    required int intakeId,
  }) async {
    final res = await http.delete(
      Uri.parse("${mealIntakeBaseUrl()}/api/auth/mealIntake/$intakeId"),
      headers: {"Authorization": "Bearer $token"},
    );
    return res.statusCode == 200;
  }
}
