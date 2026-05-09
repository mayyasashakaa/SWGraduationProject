import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'package:http/http.dart' as http;

/// Reads today's step total from Apple Health (iOS) or Health Connect (Android).
/// Returns `null` if unavailable, denied, or on unsupported platforms (web/desktop).
class StepsHealthService {
  StepsHealthService._();

  static final Health _health = Health();
  static bool _configured = false;

  static Future<void> _configure() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  static Future<int?> readTodaySteps() async {
    if (kIsWeb) return null;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return null;
    }
    try {
      await _configure();
      const types = [HealthDataType.STEPS];
      const permissions = [HealthDataAccess.READ];
      final has = await _health.hasPermissions(types, permissions: permissions);
      if (has != true) {
        final granted = await _health.requestAuthorization(
          types,
          permissions: permissions,
        );
        if (!granted) return null;
      }
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      final total = await _health.getTotalStepsInInterval(
        start,
        now,
        includeManualEntry: true,
      );
      if (total == null || total < 0) return null;
      return total.floor();
    } catch (e) {
      debugPrint('StepsHealthService.readTodaySteps: $e');
      return null;
    }
  }

  static Future<bool> uploadTodaySteps({
    required String baseUrl,
    required String token,
    required int steps,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/auth/steps'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'steps': steps}),
      );
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('StepsHealthService.uploadTodaySteps: $e');
      return false;
    }
  }
}
