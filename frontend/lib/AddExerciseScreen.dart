import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// ── توحيد الهوية البصرية ──
class FC {
  static const bgAlt = Color(0xFFF3F6FB);
  static const border = Color(0xFFE5E7EB);
  static const txtPri = Color(0xFF111827);
  static const txtMuted = Color(0xFF6B7280);
  static const green = Color(0xFF22C55E);
  static const greenDark = Color(0xFF16A34A);
}

class AddExerciseScreen extends StatefulWidget {
  const AddExerciseScreen({super.key});

  @override
  State<AddExerciseScreen> createState() => _AddExerciseScreenState();
}

class _AddExerciseScreenState extends State<AddExerciseScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController muscleController = TextEditingController();
  final TextEditingController caloriesController = TextEditingController();
  final TextEditingController equipmentController = TextEditingController();

  String selectedDifficulty = 'Beginner';
  bool isSaving = false;

  Future<void> saveExercise() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isSaving = true);

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');

      final response = await http.post(
        Uri.parse('http://192.168.88.10:5000/api/admin/addExercise'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${token?.trim()}',
        },
        body: jsonEncode({
          "name": nameController.text,
          "target_muscle": muscleController.text,
          "difficulty": selectedDifficulty,
          "calories_burn": int.parse(caloriesController.text),
          "equipment": equipmentController.text,
        }),
      );

      if (response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("✅ Exercise Added Successfully!"),
            backgroundColor: FC.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("❌ Error connecting to server"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FC.bgAlt,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: FC.txtPri,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "New Exercise",
          style: TextStyle(
            color: FC.txtPri,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            fontFamily: 'Sora',
          ),
        ),
        shape: const Border(bottom: BorderSide(color: FC.border, width: 1)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle("General Information"),
                  _buildTextField(
                    nameController,
                    "Exercise Name",
                    Icons.fitness_center_rounded,
                  ),
                  _buildTextField(
                    muscleController,
                    "Target Muscle (e.g. Chest)",
                    Icons.accessibility_new_rounded,
                  ),

                  const SizedBox(height: 32),
                  _buildSectionTitle("Intensity & Equipment"),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          caloriesController,
                          "Calories/Hr",
                          Icons.local_fire_department_rounded,
                          isNumber: true,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: _buildDifficultyDropdown()),
                    ],
                  ),
                  _buildTextField(
                    equipmentController,
                    "Equipment Needed",
                    Icons.handyman_rounded,
                  ),

                  const SizedBox(height: 48),

                  // ── زر الحفظ بتصميم "Finesse" ──
                  Center(
                    child: GestureDetector(
                      onTap: isSaving ? null : saveExercise,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 56,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: FC.green,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: FC.green.withOpacity(0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Center(
                          child: isSaving
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.bolt,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                    SizedBox(width: 10),
                                    Text(
                                      "Create Exercise",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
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
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: FC.txtMuted,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isNumber = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FC.border),
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: const TextStyle(color: FC.txtPri, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: FC.txtMuted, fontSize: 14),
          prefixIcon: Icon(icon, color: FC.green, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
        validator: (value) => value!.isEmpty ? "Required" : null,
      ),
    );
  }

  Widget _buildDifficultyDropdown() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FC.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedDifficulty,
          isExpanded: true,
          icon: const Icon(Icons.expand_more_rounded, color: FC.txtMuted),
          style: const TextStyle(
            color: FC.txtPri,
            fontWeight: FontWeight.w600,
            fontFamily: 'Sora',
          ),
          items: ['Beginner', 'Intermediate', 'Advanced'].map((String val) {
            return DropdownMenuItem<String>(value: val, child: Text(val));
          }).toList(),
          onChanged: (val) => setState(() => selectedDifficulty = val!),
        ),
      ),
    );
  }
}
