import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

String _adminBase() {
  final host = kIsWeb ? "http://localhost:5000" : "http://192.168.88.10:5000";
  return "$host/api/admin";
}

Map<String, String> _authHeaders(String token) => {
  "Content-Type": "application/json",
  "Authorization": "Bearer $token",
};

dynamic _decode(http.Response res) {
  try {
    return jsonDecode(res.body);
  } catch (_) {
    return {"message": res.body};
  }
}

void _throwIfBad(http.Response res) {
  if (res.statusCode >= 200 && res.statusCode < 300) return;
  final body = _decode(res);
  final msg = body is Map && body["message"] != null
      ? body["message"].toString()
      : "Request failed (${res.statusCode})";
  throw AdminApiException(res.statusCode, msg);
}

class AdminApiService {
  static Future<Map<String, dynamic>> fetchStats(String token) async {
    final res = await http.get(
      Uri.parse("${_adminBase()}/stats"),
      headers: _authHeaders(token),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> fetchUsers(
    String token, {
    int limit = 50,
    int offset = 0,
  }) async {
    final uri = Uri.parse("${_adminBase()}/users").replace(
      queryParameters: {"limit": limit.toString(), "offset": offset.toString()},
    );
    final res = await http.get(uri, headers: _authHeaders(token));
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> fetchUser(
    String token,
    int userId,
  ) async {
    final res = await http.get(
      Uri.parse("${_adminBase()}/users/$userId"),
      headers: _authHeaders(token),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> patchUser(
    String token,
    int userId,
    Map<String, dynamic> body,
  ) async {
    final res = await http.patch(
      Uri.parse("${_adminBase()}/users/$userId"),
      headers: _authHeaders(token),
      body: jsonEncode(body),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<void> deleteUser(String token, int userId) async {
    final res = await http.delete(
      Uri.parse("${_adminBase()}/users/$userId"),
      headers: _authHeaders(token),
    );
    _throwIfBad(res);
  }

  static Future<Map<String, dynamic>> resetUserData(
    String token,
    int userId, {
    bool all = false,
    List<String>? scopes,
  }) async {
    final res = await http.post(
      Uri.parse("${_adminBase()}/users/$userId/reset-data"),
      headers: _authHeaders(token),
      body: jsonEncode(all ? {"all": true} : {"scopes": scopes ?? []}),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<void> setUserRole(String token, int userId, String role) async {
    final res = await http.patch(
      Uri.parse("${_adminBase()}/users/$userId/role"),
      headers: _authHeaders(token),
      body: jsonEncode({"role": role}),
    );
    _throwIfBad(res);
  }

  static Future<Map<String, dynamic>> fetchSubscriptionSettings(
    String token,
  ) async {
    final res = await http.get(
      Uri.parse("${_adminBase()}/subscription/settings"),
      headers: _authHeaders(token),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> patchSubscriptionSettings(
    String token,
    Map<String, dynamic> body,
  ) async {
    final res = await http.patch(
      Uri.parse("${_adminBase()}/subscription/settings"),
      headers: _authHeaders(token),
      body: jsonEncode(body),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> patchUserSubscription(
    String token,
    int userId,
    Map<String, dynamic> body,
  ) async {
    final res = await http.patch(
      Uri.parse("${_adminBase()}/users/$userId/subscription"),
      headers: _authHeaders(token),
      body: jsonEncode(body),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> fetchMeals(
    String token, {
    int limit = 80,
    int offset = 0,
  }) async {
    final uri = Uri.parse("${_adminBase()}/catalog/meals").replace(
      queryParameters: {"limit": limit.toString(), "offset": offset.toString()},
    );
    final res = await http.get(uri, headers: _authHeaders(token));
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> createMeal(
    String token,
    Map<String, dynamic> body,
  ) async {
    final res = await http.post(
      Uri.parse("${_adminBase()}/catalog/meals"),
      headers: _authHeaders(token),
      body: jsonEncode(body),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> patchMeal(
    String token,
    int id,
    Map<String, dynamic> body,
  ) async {
    final res = await http.patch(
      Uri.parse("${_adminBase()}/catalog/meals/$id"),
      headers: _authHeaders(token),
      body: jsonEncode(body),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<void> deleteMeal(String token, int id) async {
    final res = await http.delete(
      Uri.parse("${_adminBase()}/catalog/meals/$id"),
      headers: _authHeaders(token),
    );
    _throwIfBad(res);
  }

  static Future<Map<String, dynamic>> fetchExercises(
    String token, {
    int limit = 80,
    int offset = 0,
  }) async {
    final uri = Uri.parse("${_adminBase()}/catalog/exercises").replace(
      queryParameters: {"limit": limit.toString(), "offset": offset.toString()},
    );
    final res = await http.get(uri, headers: _authHeaders(token));
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> createExercise(
    String token,
    Map<String, dynamic> body,
  ) async {
    final res = await http.post(
      Uri.parse("${_adminBase()}/catalog/exercises"),
      headers: _authHeaders(token),
      body: jsonEncode(body),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> patchExercise(
    String token,
    int id,
    Map<String, dynamic> body,
  ) async {
    final res = await http.patch(
      Uri.parse("${_adminBase()}/catalog/exercises/$id"),
      headers: _authHeaders(token),
      body: jsonEncode(body),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<void> deleteExercise(String token, int id) async {
    final res = await http.delete(
      Uri.parse("${_adminBase()}/catalog/exercises/$id"),
      headers: _authHeaders(token),
    );
    _throwIfBad(res);
  }

  static Future<Map<String, dynamic>> fetchChallenges(String token) async {
    final res = await http.get(
      Uri.parse("${_adminBase()}/catalog/challenges"),
      headers: _authHeaders(token),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> createChallenge(
    String token,
    Map<String, dynamic> body,
  ) async {
    final res = await http.post(
      Uri.parse("${_adminBase()}/catalog/challenges"),
      headers: _authHeaders(token),
      body: jsonEncode(body),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> patchChallenge(
    String token,
    int id,
    Map<String, dynamic> body,
  ) async {
    final res = await http.patch(
      Uri.parse("${_adminBase()}/catalog/challenges/$id"),
      headers: _authHeaders(token),
      body: jsonEncode(body),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<void> deleteChallenge(String token, int id) async {
    final res = await http.delete(
      Uri.parse("${_adminBase()}/catalog/challenges/$id"),
      headers: _authHeaders(token),
    );
    _throwIfBad(res);
  }

  static Future<Map<String, dynamic>> fetchFoodCategories(String token) async {
    final res = await http.get(
      Uri.parse("${_adminBase()}/catalog/food-categories"),
      headers: _authHeaders(token),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> createFoodCategory(
    String token,
    String categoryName,
  ) async {
    final res = await http.post(
      Uri.parse("${_adminBase()}/catalog/food-categories"),
      headers: _authHeaders(token),
      body: jsonEncode({"category_name": categoryName}),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> patchFoodCategory(
    String token,
    int id,
    String categoryName,
  ) async {
    final res = await http.patch(
      Uri.parse("${_adminBase()}/catalog/food-categories/$id"),
      headers: _authHeaders(token),
      body: jsonEncode({"category_name": categoryName}),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<void> deleteFoodCategory(String token, int id) async {
    final res = await http.delete(
      Uri.parse("${_adminBase()}/catalog/food-categories/$id"),
      headers: _authHeaders(token),
    );
    _throwIfBad(res);
  }

  static Future<Map<String, dynamic>> fetchUserChallenges(
    String token, {
    int? userId,
  }) async {
    final uri = Uri.parse("${_adminBase()}/user-challenges").replace(
      queryParameters: userId != null
          ? {"user_id": userId.toString()}
          : const {},
    );
    final res = await http.get(uri, headers: _authHeaders(token));
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<void> assignChallenge(
    String token, {
    required int userId,
    required int challengeId,
  }) async {
    final res = await http.post(
      Uri.parse("${_adminBase()}/user-challenges"),
      headers: _authHeaders(token),
      body: jsonEncode({"user_id": userId, "challenge_id": challengeId}),
    );
    _throwIfBad(res);
  }

  static Future<void> removeUserChallenge(
    String token,
    int userId,
    int challengeId,
  ) async {
    final res = await http.delete(
      Uri.parse("${_adminBase()}/user-challenges/$userId/$challengeId"),
      headers: _authHeaders(token),
    );
    _throwIfBad(res);
  }

  static Future<Map<String, dynamic>> fetchSupportThreads(
    String token, {
    String? targetRole,
    String? status,
  }) async {
    final qp = <String, String>{};
    if (targetRole != null && targetRole.trim().isNotEmpty) {
      qp["target_role"] = targetRole.trim().toLowerCase();
    }
    if (status != null && status.trim().isNotEmpty) {
      qp["status"] = status.trim().toLowerCase();
    }
    final uri = Uri.parse(
      "${_adminBase()}/support/threads",
    ).replace(queryParameters: qp.isEmpty ? null : qp);
    final res = await http.get(uri, headers: _authHeaders(token));
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> fetchSupportThreadMessages(
    String token,
    int threadId,
  ) async {
    final res = await http.get(
      Uri.parse("${_adminBase()}/support/threads/$threadId/messages"),
      headers: _authHeaders(token),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<void> sendSupportThreadMessage(
    String token,
    int threadId,
    String message,
  ) async {
    final res = await http.post(
      Uri.parse("${_adminBase()}/support/threads/$threadId/messages"),
      headers: _authHeaders(token),
      body: jsonEncode({"message": message}),
    );
    _throwIfBad(res);
  }

  static Future<Map<String, dynamic>> createSupportVideoCall(
    String token,
    int threadId, {
    bool forceNew = false,
  }) async {
    final uri = Uri.parse(
      "${_adminBase()}/support/threads/$threadId/video-call",
    ).replace(queryParameters: forceNew ? {'new': '1'} : null);
    final res = await http.post(uri, headers: _authHeaders(token));
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<void> setSupportThreadStatus(
    String token,
    int threadId,
    String status,
  ) async {
    final res = await http.patch(
      Uri.parse("${_adminBase()}/support/threads/$threadId/status"),
      headers: _authHeaders(token),
      body: jsonEncode({"status": status}),
    );
    _throwIfBad(res);
  }
}

class AdminApiException implements Exception {
  final int statusCode;
  final String message;
  AdminApiException(this.statusCode, this.message);
  @override
  String toString() => message;
}
