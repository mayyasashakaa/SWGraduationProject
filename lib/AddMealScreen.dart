import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AddMealScreen extends StatefulWidget {
  const AddMealScreen({super.key});

  @override
  State<AddMealScreen> createState() => _AddMealScreenState();
}

class _AddMealScreenState extends State<AddMealScreen> {
  final _formKey = GlobalKey<FormState>();

  // المتحكمات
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
        Uri.parse(
          'http://localhost:5000/api/admin/addMeal',
        ), // تأكدي من المسار في الباكيند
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
            backgroundColor: Colors.green,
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
      backgroundColor: const Color(0xFFF8FAFC), // نفس خلفية صفحة التمارين
      appBar: AppBar(
        title: const Text(
          "New Meal",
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
              _buildSectionTitle("Meal Information"),
              _buildTextField(nameController, "Meal Name", Icons.restaurant),
              _buildTextField(descController, "Description", Icons.description),
              _buildTypeDropdown(), // دروب داون منسق

              const SizedBox(height: 25),
              _buildSectionTitle("Nutritional Values"),
              _buildTextField(
                calController,
                "Total Calories",
                Icons.local_fire_department,
                isNumber: true,
              ),

              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      proteinController,
                      "Protein (g)",
                      Icons.fitness_center,
                      isNumber: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTextField(
                      carbsController,
                      "Carbs (g)",
                      Icons.bakery_dining,
                      isNumber: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTextField(
                      fatsController,
                      "Fats (g)",
                      Icons.water_drop,
                      isNumber: true,
                    ),
                  ),
                ],
              ),

              // 🔹 زر الحفظ المعدل بتصميم عصري (Gradient + Soft Shadow)
              const SizedBox(height: 45), // مسافة إضافية للأناقة
              Center(
                child: GestureDetector(
                  onTap: isSaving ? null : saveMeal,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width:
                        MediaQuery.of(context).size.width *
                        0.7, // عرض أنيق (ليس كاملاً)
                    height: 55,
                    decoration: BoxDecoration(
                      // 1. تدرج لوني عصري (من الأخضر الفاتح إلى الأخضر الغامق قليلاً)
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF22C55E), // الأخضر الأصلي
                          const Color(0xFF16A34A), // أخضر أغمق قليلاً للعمق
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      // 2. زوايا دائرية ناعمة (ليست حادة)
                      borderRadius: BorderRadius.circular(30),
                      // 3. ظل ناعم ومتطابق مع لون الزر (يُعطي شعوراً بالطفو)
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF22C55E).withOpacity(0.35),
                          blurRadius: 20,
                          offset: const Offset(0, 10), // الظل للأسفل فقط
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
                                  Icons.check_circle_outline,
                                  color: Colors.white,
                                  size: 20,
                                ), // أيقونة صغيرة للأناقة
                                SizedBox(width: 10),
                                Text(
                                  "Save Meal",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing:
                                        0.5, // مسافة بسيطة بين الحروف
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

  // --- Widgets مساعدة للديزاين الموحد ---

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
          prefixIcon: Icon(icon, color: const Color(0xFF64748B), size: 20),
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

  Widget _buildTypeDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedType,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF64748B)),
          items: ['breakfast', 'lunch', 'dinner', 'snack'].map((String val) {
            return DropdownMenuItem<String>(value: val, child: Text(val));
          }).toList(),
          onChanged: (val) => setState(() => selectedType = val!),
        ),
      ),
    );
  }
}
