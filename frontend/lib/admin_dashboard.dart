import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// استيراد الشاشات الخاصة بك (تأكدي من صحة المسارات في مشروعك)
import 'AddMealScreen.dart';
import 'AddExerciseScreen.dart';
import 'ManageUsersScreen.dart';

// ── COLORS CLASS ──
class FC {
  static const bg = Color(0xFFFFFFFF);
  static const bgAlt = Color(0xFFF3F6FB);
  static const bgDark = Color(0xFF0F172A);
  static const border = Color(0xFFE5E7EB);
  static const txtPri = Color(0xFF111827);
  static const txtSec = Color(0xFF374151);
  static const txtMuted = Color(0xFF6B7280);
  static const green = Color(0xFF22C55E);
  static const greenDark = Color(0xFF16A34A);
  static const greenLight = Color(0xFFDCFCE7);
}

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int usersCount = 0;
  int mealsCount = 0;
  int exercisesCount = 0;
  int challengesCount = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchAllStats();
  }

  Future<void> fetchAllStats() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');
      if (token == null || token.isEmpty) return;

      final Map<String, String> headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${token.trim()}',
      };

      final responses = await Future.wait([
        http.get(
          Uri.parse('http://192.168.88.10:5000/api/admin/getUsersCount'),
          headers: headers,
        ),
        http.get(
          Uri.parse('http://192.168.88.10:5000/api/meals/count'),
          headers: headers,
        ),
        http.get(
          Uri.parse('http://192.168.88.10:5000/api/admin/getExercisesCount'),
          headers: headers,
        ),
        http.get(
          Uri.parse('http://192.168.88.10:5000/api/admin/getChallengesCount'),
          headers: headers,
        ),
      ]);

      setState(() {
        if (responses[0].statusCode == 200) {
          usersCount = jsonDecode(responses[0].body)['count'];
        }
        if (responses[1].statusCode == 200) {
          mealsCount = jsonDecode(responses[1].body)['count'];
        }
        if (responses[2].statusCode == 200) {
          exercisesCount = jsonDecode(responses[2].body)['count'];
        }
        if (responses[3].statusCode == 200) {
          challengesCount = jsonDecode(responses[3].body)['count'];
        }
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDesktop = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: FC.bgAlt,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: false,
        title: const Text(
          "Admin Central",
          style: TextStyle(
            color: FC.txtPri,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            fontFamily: 'Sora',
          ),
        ),
        shape: const Border(bottom: BorderSide(color: FC.border, width: 1)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: FC.green),
            onPressed: fetchAllStats,
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: FC.green))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: FC.greenLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          "OVERVIEW",
                          style: TextStyle(
                            color: FC.greenDark,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        "Platform Analytics",
                        style: TextStyle(
                          color: FC.txtPri,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // ── STATS GRID (Responsive) ──
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: isDesktop ? 4 : 2,
                        crossAxisSpacing: 20,
                        mainAxisSpacing: 20,
                        childAspectRatio: isDesktop ? 1.1 : 1.3,
                        children: [
                          _buildStatCard(
                            "Total Users",
                            usersCount.toString(),
                            Icons.people_outline,
                            FC.green,
                          ),
                          _buildStatCard(
                            "Active Meals",
                            mealsCount.toString(),
                            Icons.restaurant_menu,
                            const Color(0xFF3B82F6),
                          ),
                          _buildStatCard(
                            "Exercises",
                            exercisesCount.toString(),
                            Icons.fitness_center,
                            const Color(0xFF8B5CF6),
                          ),
                          _buildStatCard(
                            "Challenges",
                            challengesCount.toString(),
                            Icons.emoji_events_outlined,
                            const Color(0xFFF59E0B),
                          ),
                        ],
                      ),

                      const SizedBox(height: 40),
                      const Text(
                        "Quick Actions",
                        style: TextStyle(
                          color: FC.txtPri,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── ACTION BUTTONS (الروابط رجعت هون) ──
                      _buildActionButton(
                        title: "Add New Meal",
                        subtitle: "Update nutrition database",
                        icon: Icons.add_circle_outline,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AddMealScreen(),
                            ),
                          ).then((value) => fetchAllStats());
                        },
                      ),
                      _buildActionButton(
                        title: "Manage Exercises",
                        subtitle: "Edit or add workout routines",
                        icon: Icons.fitness_center_rounded,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AddExerciseScreen(),
                            ),
                          ).then((value) => fetchAllStats());
                        },
                      ),
                      _buildActionButton(
                        title: "User Management",
                        subtitle: "View and moderate accounts",
                        icon: Icons.admin_panel_settings_outlined,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ManageUsersScreen(),
                            ),
                          ).then((value) => fetchAllStats());
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard(
    String title,
    String count,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: FC.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 14),
          Text(
            count,
            style: const TextStyle(
              color: FC.txtPri,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              fontFamily: 'Sora',
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: FC.txtMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FC.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: FC.bgAlt,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: FC.txtPri),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: FC.txtPri,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: FC.txtMuted, fontSize: 12),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 14,
          color: FC.border,
        ),
        onTap: onTap,
      ),
    );
  }
}
