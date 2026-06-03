// lib/services/subscription_service.dart
// ─────────────────────────────────────────────────────────────
// Fetches & caches subscription status from backend
// ─────────────────────────────────────────────────────────────

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

final String _baseUrl = kIsWeb
    ? "http://localhost:5000"
    : "http://10.0.2.2:5000";

// ── Data model ────────────────────────────────────────────────
class SubscriptionStatus {
  final String plan; // "trial" | "pro" | "free"
  final bool isPro;
  final bool isTrial;
  final bool isExpired;
  final int? daysLeft;
  final DateTime? trialEnd;
  final List<String> proFeatures;

  const SubscriptionStatus({
    required this.plan,
    required this.isPro,
    required this.isTrial,
    required this.isExpired,
    required this.proFeatures,
    this.daysLeft,
    this.trialEnd,
  });

  // Shorthand: can access ALL features (either on trial or pro)
  bool get hasFullAccess => isPro || isTrial;

  factory SubscriptionStatus.fromJson(Map<String, dynamic> j) {
    return SubscriptionStatus(
      plan: j["plan"] ?? "free",
      isPro: j["isPro"] == true,
      isTrial: j["isTrial"] == true,
      isExpired: j["isExpired"] == true,
      daysLeft: j["daysLeft"] as int?,
      trialEnd: j["trialEnd"] != null ? DateTime.tryParse(j["trialEnd"]) : null,
      proFeatures: (j["proFeatures"] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  // Fallback when offline
  factory SubscriptionStatus.defaultTrial() => const SubscriptionStatus(
    plan: "free",
    isPro: false,
    isTrial: false,
    isExpired: true,
    proFeatures: [],
  );
}

// ── Service ───────────────────────────────────────────────────
class SubscriptionService {
  static const _cacheKey = "cached_subscription";

  /// Fetch from backend, cache locally
  static Future<SubscriptionStatus> fetch(String token) async {
    try {
      final res = await http
          .get(
            Uri.parse("$_baseUrl/api/subscription/status"),
            headers: {
              "Authorization": "Bearer $token",
              "Content-Type": "application/json",
            },
          )
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final status = SubscriptionStatus.fromJson(data);

        // Cache for offline
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, jsonEncode(data));

        return status;
      }
    } catch (_) {
      // Network error — try cache
    }

    // Fallback to cached
    try {
      final res = await http
          .get(
            Uri.parse("$_baseUrl/api/subscription/status"),
            headers: {
              "Authorization": "Bearer $token",
              "Content-Type": "application/json",
            },
          )
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return SubscriptionStatus.fromJson(data);
      }
    } catch (_) {}
    return SubscriptionStatus.defaultTrial();
  }

  /// Create Stripe checkout session → returns Map with url and sessionId
  static Future<Map<String, dynamic>?> createCheckoutSession({
    required String token,
    required String priceId,
  }) async {
    try {
      final res = await http.post(
        Uri.parse("$_baseUrl/api/subscription/create-checkout"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"priceId": priceId}),
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint("createCheckoutSession: $e");
    }
    return null;
  }

  static Future<bool> verifyPayment({
    required String sessionId,
    required String token,
  }) async {
    try {
      final res = await http.get(
        Uri.parse("$_baseUrl/api/subscription/verify-payment?session_id=$sessionId"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data["success"] == true;
      }
    } catch (e) {
      debugPrint("verifyPayment: $e");
    }
    return false;
  }

  /// Cancel subscription
  static Future<bool> cancel(String token) async {
    try {
      final res = await http.post(
        Uri.parse("$_baseUrl/api/subscription/cancel"),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
