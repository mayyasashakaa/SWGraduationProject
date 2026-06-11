import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'WearDashboardData.dart';
import 'WearSharedConfig.dart';

// نفس FinesseAPI في Swift بالضبط — ObservableObject = ChangeNotifier
class FinesseWearAPI extends ChangeNotifier {
  WearDashboardData? dashboard;
  String coachTip = 'Loading...';
  bool isLoading = false;
  String? errorMessage;

  Future<String> get _baseURL async {
    final base = await WearSharedConfig.apiBaseURL;
    return '$base/api';
  }

  Future<Map<String, String>> get _headers async {
    final token = await WearSharedConfig.authToken;
    return {
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  // نفس fetchDashboard() في Swift
  Future<void> fetchDashboard() async {
    isLoading = true;
    notifyListeners();

    try {
      final base = await _baseURL;
      final headers = await _headers;
      final token = await WearSharedConfig.authToken;

      final response = await http
          .get(Uri.parse('$base/watch/dashboard'), headers: headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        dashboard = WearDashboardData.fromJson(json);
        errorMessage = null;
      } else {
        if (response.statusCode == 401 || token.isEmpty) {
          errorMessage = 'Sign in on phone first'; // نفس رسالة Swift
        }
        dashboard = WearDashboardData.demo();
      }
    } catch (_) {
      dashboard = WearDashboardData.demo();
    }

    isLoading = false;
    notifyListeners();
  }

  // نفس fetchCoachTip() في Swift
  Future<void> fetchCoachTip() async {
    try {
      final base = await _baseURL;
      final headers = await _headers;

      final response = await http
          .get(Uri.parse('$base/watch/coach-tip'), headers: headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        coachTip = json['text'] ?? coachTip;
      } else {
        coachTip = "Keep it up! You're doing great today.";
      }
    } catch (_) {
      coachTip = "Keep it up! You're doing great today.";
    }

    notifyListeners();
  }

  // نفس addWater() في Swift
  Future<void> addWater() async {
    try {
      final base = await _baseURL;
      final headers = await _headers;

      await http.post(
        Uri.parse('$base/auth/addWater'),
        headers: headers,
        body: jsonEncode({'amount_ml': 250}),
      );
    } catch (_) {}

    await fetchDashboard();
  }
}
