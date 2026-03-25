import 'package:flutter/material.dart';
import 'dart:convert' show jsonDecode;
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'user_info_screen.dart';

final String baseUrl = kIsWeb
    ? "http://localhost:5000"
    : "http://10.0.2.2:5000";

class HomeScreen extends StatefulWidget {
  final String token;

  const HomeScreen({super.key, required this.token});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool isLoading = true;
  String? error;

  Map<String, dynamic>? dashboard;

  @override
  void initState() {
    super.initState();
    _fetchDashboard();
  }

  Future<void> _fetchDashboard() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final response = await http.get(
        Uri.parse("$baseUrl/api/auth/dashboard"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${widget.token}",
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        setState(() {
          dashboard = data;
        });
      } else {
        final data = jsonDecode(response.body);
        setState(() {
          error = data["message"] ?? "Failed to load dashboard";
        });
      }
    } catch (e) {
      setState(() {
        error = "Could not connect to server.";
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = dashboard?["user"] as Map<String, dynamic>?;
    final meals = (dashboard?["todayMeals"] as List<dynamic>?) ?? [];
    final water = dashboard?["water"] as Map<String, dynamic>? ?? {};
    final challenges = (dashboard?["activeChallenges"] as List<dynamic>?) ?? [];

    final String userName = user?["name"] ?? "Athlete";
    final String userGoal = _goalToReadable(user?["goal"]);
    final int waterToday =
        int.tryParse((water["today_ml"] ?? 0).toString()) ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FB),
      body: SafeArea(
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0F172A), Color(0xFF22C55E)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              // Top app bar style header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 18,
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 22,
                      backgroundColor: Color(0xFFEFFDF4),
                      child: Icon(
                        Icons.fitness_center,
                        color: Color(0xFF22C55E),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Hi, $userName",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            userGoal.isEmpty
                                ? "Welcome to Finesse"
                                : "Goal: $userGoal",
                            style: const TextStyle(
                              color: Color(0xFFCBD5F5),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      onPressed: _fetchDashboard,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFFF3F6FB),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    child: isLoading
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.only(top: 80),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : error != null
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: Colors.red,
                                  size: 32,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFF4B5563),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _greetingCard(userName, userGoal),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  Expanded(
                                    child: _statCard(
                                      title: "Water",
                                      value: "${waterToday} ml",
                                      icon: Icons.local_drink,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _statCard(
                                      title: "Challenges",
                                      value: "${challenges.length} active",
                                      icon: Icons.emoji_events_outlined,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              _sectionHeader("Today's meals", onSeeAll: () {}),
                              const SizedBox(height: 8),
                              if (meals.isEmpty)
                                const Text(
                                  "No meals planned for today yet.",
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                )
                              else
                                Column(
                                  children: meals
                                      .take(3)
                                      .map(
                                        (m) => _mealTile(
                                          mealType: (m["meal_type"] ?? "")
                                              .toString(),
                                          name: (m["name"] ?? "").toString(),
                                          calories: (m["calories"] ?? 0) as int,
                                        ),
                                      )
                                      .toList(),
                                ),
                              const SizedBox(height: 24),
                              _sectionHeader(
                                "Active challenge",
                                onSeeAll: () {},
                              ),
                              const SizedBox(height: 8),
                              if (challenges.isEmpty)
                                const Text(
                                  "No active challenges. Start one to stay motivated!",
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                )
                              else
                                _challengeCard(challenges.first),
                              const SizedBox(height: 24),
                              _sectionHeader(
                                "Finesse Assistant",
                                onSeeAll: () {},
                              ),
                              const SizedBox(height: 8),
                              _assistantCard(),
                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                      color: Color(0xFF22C55E),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  onPressed: user == null
                                      ? null
                                      : () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  UserInfoScreen(
                                                    email: user["email"],
                                                    token: widget.token,
                                                  ),
                                            ),
                                          );
                                        },
                                  icon: const Icon(
                                    Icons.person_outline,
                                    color: Color(0xFF22C55E),
                                  ),
                                  label: const Text(
                                    "Update your body info",
                                    style: TextStyle(
                                      color: Color(0xFF22C55E),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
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

  String _goalToReadable(dynamic goal) {
    switch (goal) {
      case "lose_weight":
        return "Lose weight";
      case "gain_weight":
        return "Gain weight";
      case "maintain":
        return "Maintain weight";
      default:
        return "";
    }
  }

  Widget _greetingCard(String name, String goal) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.timeline, color: Color(0xFF22C55E), size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Welcome back, $name",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  goal.isEmpty
                      ? "Track your meals, workouts and water in one place."
                      : "You're on a $goal journey. Let's make today count.",
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF22C55E), size: 22),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, {VoidCallback? onSeeAll}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF111827),
          ),
        ),
        if (onSeeAll != null)
          TextButton(
            onPressed: onSeeAll,
            child: const Text(
              "See all",
              style: TextStyle(fontSize: 12, color: Color(0xFF22C55E)),
            ),
          ),
      ],
    );
  }

  Widget _mealTile({
    required String mealType,
    required String name,
    required int calories,
  }) {
    final icon = _mealIconForType(mealType);
    final typeLabel = mealType.isEmpty
        ? "Meal"
        : mealType[0].toUpperCase() + mealType.substring(1);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF22C55E), size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  typeLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF111827),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            "$calories kcal",
            style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
          ),
        ],
      ),
    );
  }

  IconData _mealIconForType(String type) {
    switch (type) {
      case "breakfast":
        return Icons.free_breakfast_outlined;
      case "lunch":
        return Icons.lunch_dining;
      case "dinner":
        return Icons.dinner_dining;
      case "snack":
        return Icons.cookie_outlined;
      default:
        return Icons.restaurant_outlined;
    }
  }

  Widget _challengeCard(dynamic challenge) {
    final title = (challenge["title"] ?? "").toString();
    final int progress =
        int.tryParse((challenge["progress_percentage"] ?? 0).toString()) ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events_outlined, color: Color(0xFF22C55E)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF111827),
                  ),
                ),
              ),
              Text(
                "$progress%",
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress.clamp(0, 100) / 100.0,
              backgroundColor: const Color(0xFFE5E7EB),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF22C55E),
              ),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _assistantCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 22,
            backgroundColor: Color(0xFFEFFDF4),
            child: Icon(Icons.smart_toy_outlined, color: Color(0xFF22C55E)),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              "Ask Finesse AI for healthy recipes, workout ideas, or tips tailored to your goal.",
              style: TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF22C55E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            onPressed: () {
              // Hook to AI chat screen when implemented
            },
            child: const Text(
              "Chat",
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
