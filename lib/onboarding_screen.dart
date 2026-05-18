import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';
import 'login_screen.dart';

// ─── Accent (matches settings_screen) ────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Palette (same factory pattern as settings_screen) ────────────────────────
class _Palette {
  final Color scaffold;
  final Color card;
  final Color divider;
  final Color iconBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color textCaption;
  final bool isDark;

  const _Palette({
    required this.scaffold,
    required this.card,
    required this.divider,
    required this.iconBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.textCaption,
    required this.isDark,
  });

  factory _Palette.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? _Palette._dark() : _Palette._light();
  }

  factory _Palette._dark() => const _Palette(
    scaffold: Color(0xFF0F0F14),
    card: Color(0xFF1E1E2E),
    divider: Color(0x0FFFFFFF),
    iconBg: Color(0xFF252535),
    textPrimary: Color(0xDEFFFFFF),
    textSecondary: Color(0x99FFFFFF),
    textCaption: Color(0x55FFFFFF),
    isDark: true,
  );

  factory _Palette._light() => const _Palette(
    scaffold: Color(0xFFF5F5F7),
    card: Color(0xFFFFFFFF),
    divider: Color(0x14000000),
    iconBg: Color(0xFFF0F0F5),
    textPrimary: Color(0xFF111111),
    textSecondary: Color(0x99000000),
    textCaption: Color(0x55000000),
    isDark: false,
  );
}

// ─── Page data ────────────────────────────────────────────────────────────────
class _OnboardPage {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;

  const _OnboardPage({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
  });
}

// ─── Onboarding Screen ────────────────────────────────────────────────────────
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
      iconColor: _accentStart,
      title: 'Track your weight',
      body:
          'Log weigh-ins, see trends on a chart, and set a target that matches your goal.',
    ),
    _OnboardPage(
      icon: Icons.restaurant_menu_rounded,
      iconColor: Color(0xFF06B6D4),
      title: 'Nutrition that fits you',
      body:
          'Meal plans aligned with your goal — plus quick logging so calories stay honest.',
    ),
    _OnboardPage(
      icon: Icons.bolt_rounded,
      iconColor: Color(0xFF10B981),
      title: 'Workouts & hydration',
      body:
          'Goal-based sessions, water tracking, and reminders so habits actually stick.',
    ),
    _OnboardPage(
      icon: Icons.smart_toy_outlined,
      iconColor: _accentEnd,
      title: 'AI coach in your pocket',
      body:
          'Ask Finesse about meals, training, or motivation — answers tuned to your profile.',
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

  Future<void> _skip() async => _finishOnboarding();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final isLast = _page == _pages.length - 1;

    return Scaffold(
      backgroundColor: p.scaffold,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Background glows ──────────────────────────────────────────────
          Positioned(
            top: -80,
            right: -80,
            child: Container(
              width: 280,
              height: 280,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x2E7C6EFA), Colors.transparent],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -60,
            left: -60,
            child: Container(
              width: 240,
              height: 240,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x1E9B6EFA), Colors.transparent],
                ),
              ),
            ),
          ),

          // ── Content ───────────────────────────────────────────────────────
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    // Skip button
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 16, top: 8),
                        child: GestureDetector(
                          onTap: _skip,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: p.iconBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: p.divider, width: 0.5),
                            ),
                            child: Text(
                              'Skip',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Pages
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _pages.length,
                        onPageChanged: (i) => setState(() => _page = i),
                        itemBuilder: (context, index) {
                          final pg = _pages[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Icon card — same style as settings _SettingsCard
                                Container(
                                  width: 160,
                                  height: 160,
                                  decoration: BoxDecoration(
                                    color: p.card,
                                    borderRadius: BorderRadius.circular(40),
                                    border: Border.all(
                                      color: pg.iconColor.withValues(
                                        alpha: 0.25,
                                      ),
                                      width: 0.5,
                                    ),
                                    boxShadow: p.isDark
                                        ? [
                                            BoxShadow(
                                              color: pg.iconColor.withValues(
                                                alpha: 0.15,
                                              ),
                                              blurRadius: 40,
                                              offset: const Offset(0, 12),
                                            ),
                                          ]
                                        : [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.06,
                                              ),
                                              blurRadius: 20,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                  ),
                                  child: Center(
                                    child: Container(
                                      width: 80,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        // Same _IconChip style
                                        color: pg.iconColor.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(24),
                                      ),
                                      child: Icon(
                                        pg.icon,
                                        size: 40,
                                        color: pg.iconColor,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 40),

                                // Title
                                Text(
                                  pg.title,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                    color: p.textPrimary,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // Body
                                Text(
                                  pg.body,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    height: 1.6,
                                    color: p.textSecondary,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    // Dot indicators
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
                              // Active dot uses accent gradient color
                              color: _page == i
                                  ? _accentStart
                                  : p.isDark
                                  ? const Color(0x33FFFFFF)
                                  : const Color(0x33000000),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // CTA button
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                      child: SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: const LinearGradient(
                              colors: [_accentStart, _accentEnd],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _accentStart.withValues(alpha: 0.35),
                                blurRadius: 20,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: _next,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              isLast ? 'Get started' : 'Continue',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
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
        ],
      ),
    );
  }
}
