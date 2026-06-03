import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const String _baseUrl = kIsWeb
    ? 'http://localhost:3000/api'
    : 'http://10.0.2.2:3000/api';
String _profileApiBase() =>
    kIsWeb ? "http://localhost:5000" : "http://10.0.2.2:5000";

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

  static Future<bool> updateName(String token, String name) async {
    try {
      final res = await http.patch(
        Uri.parse('${_profileApiBase()}/api/auth/updateName'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'name': name}),
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
