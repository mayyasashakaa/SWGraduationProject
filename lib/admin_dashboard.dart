import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'AddMealScreen.dart';
import 'AddExerciseScreen.dart';
import 'ManageUsersScreen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  // متغيرات الإحصائيات
  int usersCount = 0;
  int mealsCount = 0;
  int exercisesCount = 0;
  int challengesCount = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchAllStats(); // جلب كل البيانات عند فتح الصفحة
  }

  // دالة لجلب جميع الإحصائيات من الباكيند
  Future<void> fetchAllStats() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');

      if (token == null || token.isEmpty) {
        print("❌ No token found");
        return;
      }

      final String jwtToken = token.trim();
      final Map<String, String> headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $jwtToken',
      };

      // 1. جلب عدد المستخدمين
      final userRes = await http.get(
        Uri.parse('http://localhost:5000/api/admin/getUsersCount'),
        headers: headers,
      );

      // 2. جلب عدد الوجبات
      final mealRes = await http.get(
        Uri.parse('http://localhost:5000/api/meals/count'),
        headers: headers,
      );

      // 3. جلب عدد التمارين (تأكدي من وجود هذا المسار في الباكيند)
      final exRes = await http.get(
        Uri.parse('http://localhost:5000/api/admin/getExercisesCount'),
        headers: headers,
      );

      // 4. جلب عدد التحديات
      final chalRes = await http.get(
        Uri.parse('http://localhost:5000/api/admin/getChallengesCount'),
        headers: headers,
      );

      setState(() {
        if (userRes.statusCode == 200)
          usersCount = jsonDecode(userRes.body)['count'];
        if (mealRes.statusCode == 200)
          mealsCount = jsonDecode(mealRes.body)['count'];
        if (exRes.statusCode == 200)
          exercisesCount = jsonDecode(exRes.body)['count'];
        if (chalRes.statusCode == 200)
          challengesCount = jsonDecode(chalRes.body)['count'];
        isLoading = false;
      });
    } catch (e) {
      print("❌ Connection Error: $e");
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FB),
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        backgroundColor: const Color(0xFF0F172A),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: fetchAllStats, // زر لتحديث البيانات يدوياً
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // 🔹 الصف الأول من البطاقات
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      DashboardCard(
                        title: "Users",
                        count: usersCount.toString(),
                      ),
                      DashboardCard(
                        title: "Meals",
                        count: mealsCount.toString(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // 🔹 الصف الثاني من البطاقات
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      DashboardCard(
                        title: "Exercises",
                        count: exercisesCount.toString(),
                      ),
                      DashboardCard(
                        title: "Challenges",
                        count: challengesCount.toString(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  // 🔹 أزرار العمليات (Actions)
                  Expanded(
                    child: ListView(
                      children: [
                        AdminButton(
                          title: "Add Meal",
                          icon: Icons.restaurant,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AddMealScreen(),
                              ),
                            ).then(
                              (value) => fetchAllStats(),
                            ); // لتحديث الأرقام عند العودة
                          },
                        ),
                        AdminButton(
                          title: "Add Exercise",
                          icon: Icons.fitness_center,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AddExerciseScreen(),
                              ),
                            ).then(
                              (value) => fetchAllStats(),
                            ); // لتحديث العداد فور العودة
                          },
                        ),
                        AdminButton(
                          title: "Manage Users",
                          icon: Icons.people,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ManageUsersScreen(),
                              ),
                            ).then(
                              (value) => fetchAllStats(),
                            ); // لتحديث الإحصائيات إذا تم حذف مستخدم
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

// --- ويدجت البطاقة الإحصائية ---
class DashboardCard extends StatelessWidget {
  final String title;
  final String count;

  const DashboardCard({super.key, required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.43, // لجعل العرض متناسق
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        children: [
          Text(
            count,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// --- ويدجت أزرار الأدمن ---
class AdminButton extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const AdminButton({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF22C55E).withOpacity(0.1),
          child: Icon(icon, color: const Color(0xFF22C55E)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
