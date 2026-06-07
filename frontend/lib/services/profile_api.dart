import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

String _profileApiBase() =>
    kIsWeb ? "http://localhost:5000" : "http://192.168.88.10:5000";

class ProfileApi {
  static Future<Map<String, dynamic>?> fetchUser(String token) async {
    final res = await http.get(
      Uri.parse("${_profileApiBase()}/api/auth/getUserData"),
      headers: {"Authorization": "Bearer $token"},
    );
    if (res.statusCode != 200) return null;
    return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
  }

  /// [dataUrl] should be `data:image/jpeg;base64,...` or empty string to remove.
  static Future<bool> updateName(String token, String name) async {
    final res = await http.post(
      Uri.parse("${_profileApiBase()}/api/auth/updateName"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"name": name.trim()}),
    );
    if (res.statusCode != 200) return false;
    try {
      final body = jsonDecode(res.body);
      if (body is Map && body["success"] == true) return true;
    } catch (_) {}
    return res.statusCode == 200;
  }

  static Future<bool> updateProfileImage(String token, String dataUrl) async {
    final res = await http.post(
      Uri.parse("${_profileApiBase()}/api/auth/profileImage"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"profile_image": dataUrl}),
    );
    return res.statusCode == 200;
  }
}
