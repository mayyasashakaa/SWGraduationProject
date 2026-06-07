import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';
import '../widgets/fitness_background.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

// ─── Accent ───────────────────────────────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Palette ──────────────────────────────────────────────────────────────────
class _Palette {
  final Color scaffold;
  final Color card;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textCaption;
  final bool isDark;

  const _Palette({
    required this.scaffold,
    required this.card,
    required this.divider,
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
    textPrimary: Color(0xDEFFFFFF),
    textSecondary: Color(0x99FFFFFF),
    textCaption: Color(0x55FFFFFF),
    isDark: true,
  );

  factory _Palette._light() => const _Palette(
    scaffold: Color(0xFFF5F5F7),
    card: Color(0xFFFFFFFF),
    divider: Color(0x14000000),
    textPrimary: Color(0xFF111111),
    textSecondary: Color(0x99000000),
    textCaption: Color(0x55000000),
    isDark: false,
  );
}

// ─── Feature pill data ────────────────────────────────────────────────────────
class _PillData {
  final String label;
  final Color color;
  final Color textColor;
  const _PillData(this.label, this.color, this.textColor);
}

// ─── Splash Screen ────────────────────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoCtrl;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;

  late AnimationController _textCtrl;
  late Animation<double> _nameOpacity;
  late Animation<Offset> _nameSlide;
  late Animation<double> _taglineOpacity;
  late Animation<Offset> _taglineSlide;

  late AnimationController _pillsCtrl;
  late Animation<double> _pillsOpacity;
  late Animation<Offset> _pillsSlide;

  late AnimationController _barCtrl;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseScale;

  late AnimationController _shimmerCtrl;
  late Animation<double> _shimmerAnim;

  static const _pills = [
    _PillData('Workouts', _accentStart, Color(0xFFBDB4FF)),
    _PillData('Nutrition', Color(0xFF06B6D4), Color(0xFF67E8F9)),
    _PillData('Progress', Color(0xFF10B981), Color(0xFF6EE7B7)),
  ];

  @override
  void initState() {
    super.initState();

    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoScale = Tween<double>(
      begin: 0.6,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut));
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoCtrl,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _textCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _nameOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _textCtrl,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );
    _nameSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _textCtrl,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
          ),
        );
    _taglineOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _textCtrl,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
      ),
    );
    _taglineSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _textCtrl,
            curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
          ),
        );

    _pillsCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _pillsOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _pillsCtrl, curve: Curves.easeOut));
    _pillsSlide = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _pillsCtrl, curve: Curves.easeOut));

    _barCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 7000),
    );

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
    _pulseScale = Tween<double>(
      begin: 1.0,
      end: 1.06,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _shimmerAnim = Tween<double>(
      begin: -1.0,
      end: 2.0,
    ).animate(CurvedAnimation(parent: _shimmerCtrl, curve: Curves.linear));

    _logoCtrl.forward().whenComplete(() {
      if (!mounted) return;
      _textCtrl.forward().whenComplete(() {
        if (!mounted) return;
        _pillsCtrl.forward();
        _barCtrl.forward();
      });
    });

    Timer(const Duration(milliseconds: 8000), _goNext);
  }

  Future<void> _goNext() async {
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    // Forcing 'done' to false so the Onboarding screen always appears for testing.
    final done = false; // prefs.getBool(kOnboardingCompleteKey) ?? false;
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => done ? const LoginScreen() : const OnboardingScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    _textCtrl.dispose();
    _pillsCtrl.dispose();
    _barCtrl.dispose();
    _pulseCtrl.dispose();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  Widget _buildLogo(_Palette p) {
    return AnimatedBuilder(
      animation: _logoCtrl,
      builder: (_, _) => Opacity(
        opacity: _logoOpacity.value,
        child: Transform.scale(
          scale: _logoScale.value,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Pulse rings
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, child) =>
                    Transform.scale(scale: _pulseScale.value, child: child),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _accentStart.withValues(alpha: 0.12),
                          width: 1,
                        ),
                      ),
                    ),
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _accentStart.withValues(alpha: 0.20),
                          width: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Logo circle
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_accentStart, _accentEnd],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _accentStart.withValues(alpha: 0.40),
                      blurRadius: 40,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.fitness_center_rounded,
                  color: Colors.white,
                  size: 44,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerText(_Palette p, String text, TextStyle style) {
    return AnimatedBuilder(
      animation: _shimmerAnim,
      builder: (_, _) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: [
            (_shimmerAnim.value - 0.3).clamp(0.0, 1.0),
            _shimmerAnim.value.clamp(0.0, 1.0),
            (_shimmerAnim.value + 0.3).clamp(0.0, 1.0),
          ],
          colors: p.isDark
              ? const [Color(0xDEFFFFFF), Color(0xFFBDB4FF), Color(0xDEFFFFFF)]
              : const [Color(0xFF111111), _accentStart, Color(0xFF111111)],
        ).createShader(bounds),
        child: Text(text, style: style),
      ),
    );
  }

  Widget _buildTextSection(_Palette p) {
    return AnimatedBuilder(
      animation: _textCtrl,
      builder: (_, _) => Column(
        children: [
          FadeTransition(
            opacity: _nameOpacity,
            child: SlideTransition(
              position: _nameSlide,
              child: _buildShimmerText(
                p,
                'Finesse',
                TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.0,
                  color: p.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          FadeTransition(
            opacity: _taglineOpacity,
            child: SlideTransition(
              position: _taglineSlide,
              child: Text(
                'Train smarter. Eat clearer. Stay consistent.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.55,
                  color: p.textSecondary,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPills(_Palette p) {
    return AnimatedBuilder(
      animation: _pillsCtrl,
      builder: (_, _) => FadeTransition(
        opacity: _pillsOpacity,
        child: SlideTransition(
          position: _pillsSlide,
          child: Wrap(
            alignment: WrapAlignment.center,
            runSpacing: 8.0,
            children: _pills
                .map(
                  (pill) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: pill.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: pill.color.withValues(alpha: 0.25),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        pill.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: pill.textColor,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBar(_Palette p) {
    return AnimatedBuilder(
      animation: _barCtrl,
      builder: (_, _) => Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: _barCtrl.value,
              minHeight: 3,
              backgroundColor: p.divider,
              valueColor: const AlwaysStoppedAnimation<Color>(_accentStart),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'LOADING…',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: p.textCaption,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Scaffold(
      backgroundColor: p.scaffold,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Base color ────────────────────────────────────────────────
          ColoredBox(color: p.scaffold),

          // ── Fitness icons + grid background ───────────────────────────
          const FitnessBackground(),

          // ── Glows ─────────────────────────────────────────────────────
          const FitnessGlows(),

          // ── Content ───────────────────────────────────────────────────
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLogo(p),
                    const SizedBox(height: 32),
                    _buildTextSection(p),
                    const SizedBox(height: 32),
                    _buildPills(p),
                    const SizedBox(height: 52),
                    _buildProgressBar(p),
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
