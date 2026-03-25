import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'dart:convert' show jsonEncode;
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

final String baseUrl = kIsWeb
    ? "http://localhost:5000"
    : "http://10.0.2.2:5000";

class UserInfoScreen extends StatefulWidget {
  final String email;
  final String token;

  const UserInfoScreen({super.key, required this.email, required this.token});

  @override
  State<UserInfoScreen> createState() => _UserInfoScreenState();
}

class _UserInfoScreenState extends State<UserInfoScreen> {
  final ageController = TextEditingController();
  final heightController = TextEditingController();
  final weightController = TextEditingController();

  String gender = "male";
  String goal = "lose_weight";
  bool isLoading = false;

  void saveInfo() async {
    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/api/auth/updateInfo"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${widget.token}",
        },
        body: jsonEncode({
          "email": widget.email,
          "age": int.tryParse(ageController.text),
          "height": double.tryParse(heightController.text),
          "weight": double.tryParse(weightController.text),
          "gender": gender,
          "goal": goal,
        }),
      );

      print("Save Info Response: ${response.body}"); // Debug

      if (response.statusCode == 200) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomeScreen(token: widget.token)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to save info"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print("Save Info Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Something went wrong"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE6F9ED), Color(0xFFF4FFF7)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.15),
                        blurRadius: 30,
                        offset: const Offset(0, 20),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person,
                        size: 55,
                        color: Color(0xFF27AE60),
                      ),
                      const SizedBox(height: 15),
                      const Text(
                        "Tell us about yourself",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildField(ageController, "Age", TextInputType.number),
                      const SizedBox(height: 16),
                      _buildField(
                        heightController,
                        "Height (cm)",
                        TextInputType.number,
                      ),
                      const SizedBox(height: 16),
                      _buildField(
                        weightController,
                        "Weight (kg)",
                        TextInputType.number,
                      ),
                      const SizedBox(height: 20),
                      _radioGroup("Gender", ["male", "female"], (val) {
                        setState(() => gender = val);
                      }, gender),
                      const SizedBox(height: 16),
                      _radioGroup(
                        "Goal",
                        ["lose_weight", "gain_weight", "maintain"],
                        (val) {
                          setState(() => goal = val);
                        },
                        goal,
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : saveInfo,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF27AE60),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            elevation: 6,
                          ),
                          child: isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text(
                                  "SAVE",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller,
    String label,
    TextInputType type,
  ) {
    return TextField(
      controller: controller,
      keyboardType: type,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(Icons.edit, color: const Color(0xFF27AE60)),
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _radioGroup(
    String title,
    List<String> options,
    Function(String) onSelect,
    String selected,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        Row(
          children: options
              .map(
                (opt) => Expanded(
                  child: RadioListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(opt),
                    value: opt,
                    groupValue: selected,
                    onChanged: (val) => onSelect(val!),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
