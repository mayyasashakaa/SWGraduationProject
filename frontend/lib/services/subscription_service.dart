import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'auth_prefs.dart';

class SubscriptionInfo {
  final String tier;
  final bool isPro;
  final String reason;
  final int? daysRemaining;
  final int trialDaysTotal;
  final String priceMonthly;
  final String currency;
  final String paymentInstructions;
  final String proFeaturesLabel;
  final DateTime? trialEndsAt;
  final DateTime? proExpiresAt;

  const SubscriptionInfo({
    required this.tier,
    required this.isPro,
    required this.reason,
    this.daysRemaining,
    this.trialDaysTotal = 30,
    this.priceMonthly = '9.99',
    this.currency = 'USD',
    this.paymentInstructions = '',
    this.proFeaturesLabel = '',
    this.trialEndsAt,
    this.proExpiresAt,
  });

  factory SubscriptionInfo.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const SubscriptionInfo(tier: 'free', isPro: false, reason: 'free');
    }
    DateTime? parseDt(dynamic v) {
      if (v == null) return null;
      return DateTime.tryParse(v.toString());
    }

    return SubscriptionInfo(
      tier: json['tier']?.toString() ?? 'free',
      isPro: json['isPro'] == true,
      reason: json['reason']?.toString() ?? 'free',
      daysRemaining: json['daysRemaining'] is num
          ? (json['daysRemaining'] as num).toInt()
          : int.tryParse(json['daysRemaining']?.toString() ?? ''),
      trialDaysTotal:
          int.tryParse(json['trialDaysTotal']?.toString() ?? '') ?? 30,
      priceMonthly: json['priceMonthly']?.toString() ?? '9.99',
      currency: json['currency']?.toString() ?? 'USD',
      paymentInstructions: json['paymentInstructions']?.toString() ?? '',
      proFeaturesLabel: json['proFeaturesLabel']?.toString() ?? '',
      trialEndsAt: parseDt(json['trialEndsAt']),
      proExpiresAt: parseDt(json['proExpiresAt']),
    );
  }

  bool get needsUpgrade =>
      !isPro &&
      (reason == 'trial_expired' ||
          reason == 'paid_expired' ||
          reason == 'expired' ||
          reason == 'free');

  String get statusLabelAr {
    if (isPro && reason == 'trial') return 'Free Pro Trial';
    if (isPro && reason == 'paid') return 'Pro Paid';
    if (isPro && reason == 'admin_grant') return 'Pro (Admin Grant)';
    if (isPro && reason == 'staff') return 'Staff Access';
    if (reason == 'trial_expired') return 'Free Trial Expired';
    if (reason == 'paid_expired') return 'Subscription Expired';
    if (needsUpgrade) return 'Pro Subscription Required';
    return 'Free';
  }

  double get monthlyPrice =>
      double.tryParse(priceMonthly.replaceAll(',', '')) ?? 9.99;

  String totalForMonths(int months) =>
      (monthlyPrice * months).toStringAsFixed(2);
}

class SubscriptionStatusResponse {
  final SubscriptionInfo subscription;
  final bool stripeEnabled;
  final bool paymentDemoEnabled;

  const SubscriptionStatusResponse({
    required this.subscription,
    this.stripeEnabled = false,
    this.paymentDemoEnabled = false,
  });
}

class CheckoutSessionResult {
  final String checkoutUrl;
  final String sessionId;
  final int months;
  final String amount;
  final String currency;

  CheckoutSessionResult({
    required this.checkoutUrl,
    required this.sessionId,
    required this.months,
    required this.amount,
    required this.currency,
  });
}

class SubscriptionService {
  static String get _base => '${finesseApiBase()}/api/auth/subscription';

  static Map<String, String> _headers(String token) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  static SubscriptionInfo? fromUserMap(Map<String, dynamic>? user) {
    final sub = user?['subscription'];
    if (sub is Map) {
      return SubscriptionInfo.fromJson(Map<String, dynamic>.from(sub));
    }
    return null;
  }

  static SubscriptionInfo? fromDashboard(Map<String, dynamic>? dash) {
    final sub = dash?['subscription'];
    if (sub is Map) {
      return SubscriptionInfo.fromJson(Map<String, dynamic>.from(sub));
    }
    return null;
  }

  static Future<SubscriptionStatusResponse> fetchStatus(String token) async {
    final res = await http.get(
      Uri.parse('$_base/status'),
      headers: _headers(token),
    );
    final body = jsonDecode(res.body);
    if (res.statusCode != 200) {
      final msg = body is Map && body['message'] != null
          ? body['message'].toString()
          : 'Could not load subscription';
      throw Exception(msg);
    }
    final map = Map<String, dynamic>.from(body as Map);
    final settings = Map<String, dynamic>.from(map['settings'] as Map? ?? {});
    return SubscriptionStatusResponse(
      subscription: SubscriptionInfo.fromJson(
        Map<String, dynamic>.from(map['subscription'] as Map),
      ),
      stripeEnabled: settings['stripe_enabled']?.toString() == 'true',
      paymentDemoEnabled:
          settings['payment_demo_enabled']?.toString().toLowerCase() == 'true',
    );
  }

  static Future<CheckoutSessionResult> startCheckout(
    String token, {
    int months = 1,
  }) async {
    final res = await http.post(
      Uri.parse('$_base/checkout'),
      headers: _headers(token),
      body: jsonEncode({'months': months}),
    );
    final body = jsonDecode(res.body);
    if (res.statusCode != 200) {
      final msg = body is Map && body['message'] != null
          ? body['message'].toString()
          : 'Checkout failed';
      throw Exception(msg);
    }
    final m = Map<String, dynamic>.from(body as Map);
    return CheckoutSessionResult(
      checkoutUrl: m['checkoutUrl']?.toString() ?? '',
      sessionId: m['sessionId']?.toString() ?? '',
      months: int.tryParse(m['months']?.toString() ?? '') ?? months,
      amount: m['amount']?.toString() ?? '',
      currency: m['currency']?.toString() ?? 'USD',
    );
  }

  static Future<SubscriptionInfo> verifyCheckout(
    String token,
    String sessionId,
  ) async {
    final res = await http.get(
      Uri.parse(
        '$_base/verify',
      ).replace(queryParameters: {'session_id': sessionId}),
      headers: _headers(token),
    );
    final body = jsonDecode(res.body);
    if (res.statusCode != 200) {
      final msg = body is Map && body['message'] != null
          ? body['message'].toString()
          : 'Verification failed';
      throw Exception(msg);
    }
    final sub = (body as Map)['subscription'];
    return SubscriptionInfo.fromJson(Map<String, dynamic>.from(sub as Map));
  }

  static Future<bool> openCheckoutUrl(String url) async {
    if (url.isEmpty) return false;
    final uri = Uri.parse(url);
    if (kIsWeb) {
      return launchUrl(uri, webOnlyWindowName: '_self');
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<SubscriptionInfo> subscribe(
    String token, {
    int months = 1,
  }) async {
    final res = await http.post(
      Uri.parse('$_base/subscribe'),
      headers: _headers(token),
      body: jsonEncode({'months': months}),
    );
    final body = jsonDecode(res.body);
    if (res.statusCode == 402) {
      throw SubscriptionPaymentRequired(
        body is Map ? Map<String, dynamic>.from(body) : {},
      );
    }
    if (res.statusCode != 200) {
      final msg = body is Map && body['message'] != null
          ? body['message'].toString()
          : 'Subscription failed';
      throw Exception(msg);
    }
    final sub = (body as Map)['subscription'];
    return SubscriptionInfo.fromJson(Map<String, dynamic>.from(sub as Map));
  }

  /// After Stripe redirect on web (?subscription=success&session_id=...)
  static Future<SubscriptionInfo?> handleReturnFromStripe(String token) async {
    if (!kIsWeb) return null;
    final qp = Uri.base.queryParameters;
    if (qp['subscription'] != 'success') return null;
    final sessionId = qp['session_id']?.trim();
    if (sessionId == null || sessionId.isEmpty) return null;
    return verifyCheckout(token, sessionId);
  }
}

class SubscriptionPaymentRequired implements Exception {
  final Map<String, dynamic> payload;
  SubscriptionPaymentRequired(this.payload);

  String get instructions => payload['payment_instructions']?.toString() ?? '';
}
