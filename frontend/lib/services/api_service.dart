import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = "http://192.168.88.10:5000/api";

  // ======================
  // REGISTER
  // ======================

  static Future register(String name, String email, String password) async {
    final response = await http.post(
      Uri.parse("$baseUrl/auth/register"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"name": name, "email": email, "password": password}),
    );

    return jsonDecode(response.body);
  }

  // ======================
  // LOGIN
  // ======================

  static Future login(String email, String password) async {
    final response = await http.post(
      Uri.parse("$baseUrl/auth/login"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"email": email, "password": password}),
    );

    return jsonDecode(response.body);
  }

  // ======================
  // SAVE PROFILE
  // ======================

  static Future saveProfile(
    int userId,
    int age,
    double height,
    double weight,
    String gender,
    String activityLevel,
    String goal,
  ) async {
    final response = await http.post(
      Uri.parse("$baseUrl/auth/profile"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "user_id": userId,
        "age": age,
        "height": height,
        "weight": weight,
        "gender": gender,
        "activity_level": activityLevel,
        "goal": goal,
      }),
    );

    return jsonDecode(response.body);
  }
}
