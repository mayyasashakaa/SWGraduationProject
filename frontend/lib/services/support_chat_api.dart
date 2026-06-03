import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_prefs.dart';

Map<String, String> _headers(String token) => {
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
  throw SupportChatApiException(res.statusCode, msg);
}

String _base() => "${finesseApiBase()}/api/auth/support";

class SupportChatApi {
  static Future<Map<String, dynamic>> fetchThreads(
    String token, {
    String? status,
  }) async {
    final qp = <String, String>{};
    if (status != null && status.trim().isNotEmpty) {
      qp["status"] = status.trim().toLowerCase();
    }
    final uri = Uri.parse(
      "${_base()}/threads",
    ).replace(queryParameters: qp.isEmpty ? null : qp);
    final res = await http.get(uri, headers: _headers(token));
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> createThread(
    String token, {
    required String targetRole,
    String? subject,
    required String message,
  }) async {
    final res = await http.post(
      Uri.parse("${_base()}/threads"),
      headers: _headers(token),
      body: jsonEncode({
        "target_role": targetRole,
        "subject": subject,
        "message": message,
      }),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<Map<String, dynamic>> fetchThreadMessages(
    String token,
    int threadId,
  ) async {
    final res = await http.get(
      Uri.parse("${_base()}/threads/$threadId/messages"),
      headers: _headers(token),
    );
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  static Future<void> sendThreadMessage(
    String token,
    int threadId,
    String message,
  ) async {
    final res = await http.post(
      Uri.parse("${_base()}/threads/$threadId/messages"),
      headers: _headers(token),
      body: jsonEncode({"message": message}),
    );
    _throwIfBad(res);
  }

  /// Creates (or reuses) a Jitsi video room and posts the join link in chat.
  static Future<Map<String, dynamic>> createVideoCall(
    String token,
    int threadId, {
    bool forceNew = false,
  }) async {
    final uri = Uri.parse(
      "${_base()}/threads/$threadId/video-call",
    ).replace(queryParameters: forceNew ? {'new': '1'} : null);
    final res = await http.post(uri, headers: _headers(token));
    _throwIfBad(res);
    return Map<String, dynamic>.from(_decode(res) as Map);
  }
}

class SupportChatApiException implements Exception {
  final int statusCode;
  final String message;
  SupportChatApiException(this.statusCode, this.message);
  @override
  String toString() => message;
}
