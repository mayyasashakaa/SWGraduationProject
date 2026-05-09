import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';
import '../widgets/finesse_navy_backdrop.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  static const _pages = <_OnboardPage>[
    _OnboardPage(
      icon: Icons.monitor_weight_outlined,
      accent: FinesseBrand.indigo,
      softBg: Color(0xFF1E293B),
      title: "Track your weight",
      body:
          "Log weigh-ins, see trends on a chart, and set a target that matches your goal.",
    ),
    _OnboardPage(
      icon: Icons.restaurant_menu_rounded,
      accent: FinesseBrand.skyBorder,
      softBg: Color(0xFF162536),
      title: "Nutrition that fits you",
      body:
          "Meal plans aligned with your goal — plus quick logging so calories stay honest.",
    ),
    _OnboardPage(
      icon: Icons.bolt_rounded,
      accent: FinesseBrand.teal,
      softBg: Color(0xFF132A28),
      title: "Workouts & hydration",
      body:
          "Goal-based sessions, water tracking, and reminders so habits actually stick.",
    ),
    _OnboardPage(
      icon: Icons.smart_toy_outlined,
      accent: FinesseBrand.violetBorder,
      softBg: Color(0xFF1A1B33),
      title: "AI coach in your pocket",
      body:
          "Ask Finesse about meals, training, or motivation — answers tuned to your profile.",
    ),
  ];

  Future<void> _finishOnboarding() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(kOnboardingCompleteKey, true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _next() {
    if (_page < _pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  Future<void> _skip() async {
    await _finishOnboarding();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _pages.length - 1;
    final scheme = Theme.of(context).colorScheme;
    final dark = FinesseTheme.isDark(context);

    return Scaffold(
      backgroundColor: FinesseTheme.pageCanvas(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const FinesseNavyBackdrop(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12, top: 4),
                        child: TextButton(
                          onPressed: _skip,
                          child: Text(
                            "Skip",
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: dark
                                  ? Colors.white.withValues(alpha: 0.55)
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _pages.length,
                        onPageChanged: (i) => setState(() => _page = i),
                        itemBuilder: (context, index) {
                          final p = _pages[index];
                          final circleBg = dark
                              ? p.softBg
                              : scheme.surfaceContainerHighest;
                          final titleColor = dark
                              ? Colors.white
                              : scheme.onSurface;
                          final bodyColor = dark
                              ? Colors.white.withValues(alpha: 0.68)
                              : scheme.onSurfaceVariant;
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 200,
                                  height: 200,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: circleBg,
                                    border: Border.all(
                                      color: p.accent.withValues(alpha: 0.35),
                                      width: 1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: p.accent.withValues(alpha: 0.2),
                                        blurRadius: 32,
                                        offset: const Offset(0, 16),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    p.icon,
                                    size: 88,
                                    color: p.accent,
                                  ),
                                ),
                                const SizedBox(height: 40),
                                Text(
                                  p.title,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                    color: titleColor,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  p.body,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16,
                                    height: 1.55,
                                    color: bodyColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _pages.length,
                          (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: _page == i ? 28 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: _page == i
                                  ? FinesseBrand.accent
                                  : (dark
                                        ? Colors.white.withValues(alpha: 0.22)
                                        : scheme.outline.withValues(
                                            alpha: 0.45,
                                          )),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                      child: Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: FilledButton(
                              onPressed: _next,
                              style: FilledButton.styleFrom(
                                backgroundColor: FinesseBrand.accent,
                                foregroundColor: const Color(0xFF042F2E),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: Text(
                                isLast ? "Get started" : "Continue",
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardPage {
  final IconData icon;
  final Color accent;
  final Color softBg;
  final String title;
  final String body;

  const _OnboardPage({
    required this.icon,
    required this.accent,
    required this.softBg,
    required this.title,
    required this.body,
  });
}
