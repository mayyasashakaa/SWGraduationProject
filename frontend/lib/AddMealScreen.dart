import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// ── توحيد الألوان مع واجهة الأدمن ──
class FC {
  static const bgAlt = Color(0xFFF3F6FB);
  static const border = Color(0xFFE5E7EB);
  static const txtPri = Color(0xFF111827);
  static const txtMuted = Color(0xFF6B7280);
  static const green = Color(0xFF22C55E);
  static const greenDark = Color(0xFF16A34A);
  static const greenLight = Color(0xFFDCFCE7);
}

class AddMealScreen extends StatefulWidget {
  const AddMealScreen({super.key});

  @override
  State<AddMealScreen> createState() => _AddMealScreenState();
}

class _AddMealScreenState extends State<AddMealScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController descController = TextEditingController();
  final TextEditingController calController = TextEditingController();
  final TextEditingController proteinController = TextEditingController();
  final TextEditingController carbsController = TextEditingController();
  final TextEditingController fatsController = TextEditingController();

  String selectedType = 'breakfast';
  bool isSaving = false;

  Future<void> saveMeal() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isSaving = true);

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');

      final response = await http.post(
        Uri.parse('http://192.168.88.10:5000/api/admin/addMeal'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${token?.trim()}',
        },
        body: jsonEncode({
          "name": nameController.text,
          "description": descController.text,
          "image_url": "https://via.placeholder.com/150",
          "calories": int.parse(calController.text),
          "protein": double.parse(proteinController.text),
          "carbs": double.parse(carbsController.text),
          "fats": double.parse(fatsController.text),
          "meal_type": selectedType,
        }),
      );

      if (response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("✅ Meal Added Successfully!"),
            backgroundColor: FC.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("❌ Error saving meal"),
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
          "New Meal",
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
            constraints: const BoxConstraints(
              maxWidth: 800,
            ), // محاذاة عرضية مريحة للعين
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle("Meal Information"),
                  _buildTextField(
                    nameController,
                    "Meal Name",
                    Icons.restaurant_outlined,
                  ),
                  _buildTextField(
                    descController,
                    "Description",
                    Icons.notes_rounded,
                    maxLines: 3,
                  ),
                  _buildTypeDropdown(),

                  const SizedBox(height: 32),
                  _buildSectionTitle("Nutritional Values"),
                  _buildTextField(
                    calController,
                    "Total Calories",
                    Icons.local_fire_department_rounded,
                    isNumber: true,
                  ),

                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          proteinController,
                          "Protein (g)",
                          Icons.fitness_center_rounded,
                          isNumber: true,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildTextField(
                          carbsController,
                          "Carbs (g)",
                          Icons.bakery_dining_rounded,
                          isNumber: true,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildTextField(
                          fatsController,
                          "Fats (g)",
                          Icons.water_drop_rounded,
                          isNumber: true,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 48),

                  // ── زر الحفظ بتصميم Landing Page ──
                  Center(
                    child: GestureDetector(
                      onTap: isSaving ? null : saveMeal,
                      child: Container(
                        height: 56,
                        width: double
                            .infinity, // كامل العرض داخل الـ ConstrainedBox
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
                              : const Text(
                                  "Create Meal",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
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
    int maxLines = 1,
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
        maxLines: maxLines,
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

  Widget _buildTypeDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FC.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedType,
          isExpanded: true,
          icon: const Icon(Icons.expand_more_rounded, color: FC.txtMuted),
          style: const TextStyle(
            color: FC.txtPri,
            fontWeight: FontWeight.w600,
            fontFamily: 'Sora',
          ),
          items: ['breakfast', 'lunch', 'dinner', 'snack'].map((String val) {
            return DropdownMenuItem<String>(
              value: val,
              child: Text(
                val[0].toUpperCase() + val.substring(1),
              ), // تحسين شكل الكلمة
            );
          }).toList(),
          onChanged: (val) => setState(() => selectedType = val!),
        ),
      ),
    );
  }
}
