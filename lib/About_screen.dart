import 'package:flutter/material.dart';

import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';
import '../widgets/finesse_navy_backdrop.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: FinesseTheme.pageCanvas(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const FinesseNavyBackdrop(),
          CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: scheme.surface.withValues(alpha: 0.94),
                surfaceTintColor: Colors.transparent,
                leading: IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: scheme.onSurface,
                    size: 20,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                title: Text(
                  "About Finesse AI",
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: scheme.onSurface,
                  ),
                ),
                centerTitle: true,
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Text(
                      "Your Smart\nFitness Companion",
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: scheme.onSurface,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Finesse is an AI-powered health and fitness application designed to help users achieve their goals through personalized nutrition and workouts.",
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.6,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 40),
                    Text(
                      "How It Works",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 25),
                    _buildStep(
                      context,
                      "Enter your body data",
                      "Height, weight, and activity level.",
                    ),
                    _buildStep(
                      context,
                      "AI calculates calories",
                      "Smart analysis of your daily needs.",
                    ),
                    _buildStep(
                      context,
                      "Personal plan generated",
                      "Custom workouts and meal plans.",
                    ),
                    _buildStep(
                      context,
                      "Track progress weekly",
                      "Monitor your results and adapt.",
                      isLast: true,
                    ),
                    const SizedBox(height: 40),
                    Text(
                      "Core Features",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _feature(
                      context,
                      Icons.restaurant_rounded,
                      "Meal Plans",
                      "Personalized nutrition",
                    ),
                    _feature(
                      context,
                      Icons.fitness_center_rounded,
                      "Workouts",
                      "Smart training plans",
                    ),
                    _feature(
                      context,
                      Icons.auto_graph_rounded,
                      "Progress",
                      "Track your growth",
                    ),
                    const SizedBox(height: 30),
                    Text(
                      "Technologies",
                      style: TextStyle(
                        fontSize: 14,
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Flutter • Node.js • MySQL • AI API",
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ]),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep(
    BuildContext context,
    String title,
    String sub, {
    bool isLast = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                color: FinesseBrand.accent,
                shape: BoxShape.circle,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 50,
                color: scheme.outline.withValues(alpha: 0.35),
              ),
          ],
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                sub,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }

  Widget _feature(
    BuildContext context,
    IconData icon,
    String title,
    String desc,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, color: FinesseBrand.accent, size: 28),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
              Text(
                desc,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
