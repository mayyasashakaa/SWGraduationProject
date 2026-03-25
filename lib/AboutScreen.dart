import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Color(0xFF111827),
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "About Finesse AI",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.black,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Your Smart\nFitness Companion",
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1E293B),
                height: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Finesse is an AI-powered health and fitness application designed to help users achieve their goals through personalized nutrition and workouts.",
              style: TextStyle(
                fontSize: 15,
                height: 1.6,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 40),

            const Text(
              "How It Works",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 25),

            // قسم الخطوات الراقي (Steppers)
            _buildStep(
              "Enter your body data",
              "Height, weight, and activity level.",
              isFirst: true,
            ),
            _buildStep(
              "AI calculates calories",
              "Smart analysis of your daily needs.",
              isMiddle: true,
            ),
            _buildStep(
              "Personal plan generated",
              "Custom workouts and meal plans.",
              isMiddle: true,
            ),
            _buildStep(
              "Track progress weekly",
              "Monitor your results and adapt.",
              isLast: true,
            ),

            const SizedBox(height: 40),
            const Text(
              "Core Features",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            _feature(
              Icons.restaurant_rounded,
              "Meal Plans",
              "Personalized nutrition",
            ),
            _feature(
              Icons.fitness_center_rounded,
              "Workouts",
              "Smart training plans",
            ),
            _feature(Icons.auto_graph_rounded, "Progress", "Track your growth"),

            const SizedBox(height: 30),
            const Text(
              "Technologies",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Flutter • Node.js • MySQL • AI API",
              style: TextStyle(fontSize: 13, color: Colors.blueGrey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(
    String title,
    String sub, {
    bool isFirst = false,
    bool isMiddle = false,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                color: Color(0xFF22C55E),
                shape: BoxShape.circle,
              ),
            ),
            if (!isLast)
              Container(width: 2, height: 50, color: const Color(0xFFE2E8F0)),
          ],
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                sub,
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }

  Widget _feature(IconData icon, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF22C55E), size: 28),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(
                desc,
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
