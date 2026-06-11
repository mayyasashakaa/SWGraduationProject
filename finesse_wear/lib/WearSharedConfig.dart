import 'package:shared_preferences/shared_preferences.dart';

// نفس WatchSharedConfig في Swift بالضبط
class WearSharedConfig {
  static const String _tokenKey = 'finesse_auth_token';
  static const String _apiBaseKey = 'finesse_api_base_url';
  static const String _fallbackUrl = 'http://127.0.0.1:5000';

  // نفس authToken في Swift
  static Future<String> get authToken async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey) ?? '';
  }

  // نفس apiBaseURL في Swift
  static Future<String> get apiBaseURL async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_apiBaseKey) ?? '';
    return stored.isNotEmpty ? stored : _fallbackUrl;
  }
}
