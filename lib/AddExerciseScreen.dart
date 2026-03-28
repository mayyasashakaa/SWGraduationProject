import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AddExerciseScreen extends StatefulWidget {
  const AddExerciseScreen({super.key});

  @override
  State<AddExerciseScreen> createState() => _AddExerciseScreenState();
}

class _AddExerciseScreenState extends State<AddExerciseScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController muscleController = TextEditingController();
  final TextEditingController caloriesController = TextEditingController();
  final TextEditingController equipmentController = TextEditingController();

  String selectedDifficulty = 'Beginner'; // القيمة الافتراضية
  bool isSaving = false;

  Future<void> saveExercise() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isSaving = true);

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');

      final response = await http.post(
        Uri.parse(
          'http://localhost:5000/api/admin/addExercise',
        ), // تأكدي من المسار في الباكيند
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
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      } else {
        throw Exception("Failed to save");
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
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          "New Exercise",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle("General Information"),
              _buildTextField(
                nameController,
                "Exercise Name",
                Icons.fitness_center,
              ),
              _buildTextField(
                muscleController,
                "Target Muscle (e.g. Chest)",
                Icons.accessibility_new,
              ),

              const SizedBox(height: 20),
              _buildSectionTitle("Intensity & Equipment"),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      caloriesController,
                      "Calories/Hr",
                      Icons.local_fire_department,
                      isNumber: true,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(child: _buildDifficultyDropdown()),
                ],
              ),
              _buildTextField(
                equipmentController,
                "Equipment Needed",
                Icons.handyman,
              ),

              // 🔹 زر حفظ التمرين بتصميم عصري ورياضي (Gradient + Elevation Effect)
              const SizedBox(height: 45),
              Center(
                child: GestureDetector(
                  onTap: isSaving ? null : saveExercise,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width:
                        MediaQuery.of(context).size.width *
                        0.75, // عرض متوازن وأنيق
                    height: 55,
                    decoration: BoxDecoration(
                      // 1. تدرج لوني يعطي إيحاء بالحيوية والنشاط
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF22C55E), // أخضر زاهي
                          Color(0xFF15803D), // أخضر غامق للعمق
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      // 2. حواف دائرية انسيابية
                      borderRadius: BorderRadius.circular(30),
                      // 3. ظل ناعم ملون (Soft Glow)
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF22C55E).withOpacity(0.4),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Center(
                      child: isSaving
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(
                                  Icons.bolt,
                                  color: Colors.white,
                                  size: 22,
                                ), // أيقونة تعبر عن الطاقة
                                SizedBox(width: 10),
                                Text(
                                  "Save Exercise",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                    color: Colors.white,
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
    );
  }

  // --- Helpers لعمل ديزاين مرتب ---

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.blueGrey[800],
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
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: const Color(0xFF64748B)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        validator: (value) => value!.isEmpty ? "Required" : null,
      ),
    );
  }

  Widget _buildDifficultyDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedDifficulty,
          isExpanded: true,
          items: ['Beginner', 'Intermediate', 'Advanced'].map((String val) {
            return DropdownMenuItem<String>(value: val, child: Text(val));
          }).toList(),
          onChanged: (val) => setState(() => selectedDifficulty = val!),
        ),
      ),
    );
  }
}
