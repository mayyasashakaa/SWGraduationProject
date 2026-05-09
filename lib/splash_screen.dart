import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

// ─── Floating particle model ───────────────────────────────────────────────
class _Particle {
  final double x;
  final double y;
  final double size;
  final double opacity;
  final double duration; // seconds
  final double delay;

  const _Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.opacity,
    required this.duration,
    required this.delay,
  });
}

// ─── Particle painter ──────────────────────────────────────────────────────
class _ParticlePainter extends CustomPainter {
  final double progress; // 0..1 (animation value)
  final List<_Particle> particles;

  _ParticlePainter({required this.progress, required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      // Each particle floats up and fades in/out on its own cycle
      final t = ((progress + p.delay) % 1.0);
      final yOffset = math.sin(t * math.pi * 2) * 8.0;
      final alpha = (math.sin(t * math.pi) * p.opacity).clamp(0.0, 1.0);

      final paint = Paint()
        ..color = FinesseBrand.emerald.withValues(alpha: alpha)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(
        Offset(size.width * p.x, size.height * p.y + yOffset),
        p.size,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) => old.progress != progress;
}

// ─── Grid painter ──────────────────────────────────────────────────────────
class _GridPainter extends CustomPainter {
  _GridPainter({this.light = false});

  final bool light;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (light ? const Color(0xFF0F172A) : FinesseBrand.emerald)
          .withValues(alpha: light ? 0.06 : 0.04)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter old) => old.light != light;
}

// ─── Feature pill data ─────────────────────────────────────────────────────
class _PillData {
  final String label;
  final Color color;
  final Color textColor;

  const _PillData(this.label, this.color, this.textColor);
}

// ─── Main splash screen ────────────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Logo entrance
  late AnimationController _logoCtrl;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;

  // Text stagger
  late AnimationController _textCtrl;
  late Animation<double> _nameOpacity;
  late Animation<Offset> _nameSlide;
  late Animation<double> _taglineOpacity;
  late Animation<Offset> _taglineSlide;

  // Feature pills
  late AnimationController _pillsCtrl;
  late Animation<double> _pillsOpacity;
  late Animation<Offset> _pillsSlide;

  // Loading bar
  late AnimationController _barCtrl;

  // Shimmer on logo rings
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseScale;

  // Particles
  late AnimationController _particleCtrl;

  // Shimmer animation value for text
  late AnimationController _shimmerCtrl;
  late Animation<double> _shimmerAnim;

  static const _particles = [
    _Particle(
      x: 0.15,
      y: 0.25,
      size: 2.5,
      opacity: 0.6,
      duration: 3.0,
      delay: 0.0,
    ),
    _Particle(
      x: 0.82,
      y: 0.32,
      size: 2.0,
      opacity: 0.4,
      duration: 4.0,
      delay: 0.3,
    ),
    _Particle(
      x: 0.25,
      y: 0.68,
      size: 1.8,
      opacity: 0.5,
      duration: 3.5,
      delay: 0.6,
    ),
    _Particle(
      x: 0.75,
      y: 0.72,
      size: 2.2,
      opacity: 0.35,
      duration: 4.5,
      delay: 0.1,
    ),
    _Particle(
      x: 0.50,
      y: 0.18,
      size: 1.5,
      opacity: 0.45,
      duration: 3.2,
      delay: 0.8,
    ),
  ];

  static const _pills = [
    _PillData('Workouts', Color(0xFF10b981), Color(0xFF6ee7b7)),
    _PillData('Nutrition', Color(0xFF3b82f6), Color(0xFF93c5fd)),
    _PillData('Progress', Color(0xFF8b5cf6), Color(0xFFc4b5fd)),
  ];

  @override
  void initState() {
    super.initState();

    // ── Logo ──────────────────────────────────────────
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

    // ── Text ──────────────────────────────────────────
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

    // ── Pills ─────────────────────────────────────────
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

    // ── Bar ───────────────────────────────────────────
    _barCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    // ── Pulse rings ───────────────────────────────────
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
    _pulseScale = Tween<double>(
      begin: 1.0,
      end: 1.06,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    // ── Particles ─────────────────────────────────────
    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    // ── Shimmer text ──────────────────────────────────
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _shimmerAnim = Tween<double>(
      begin: -1.0,
      end: 2.0,
    ).animate(CurvedAnimation(parent: _shimmerCtrl, curve: Curves.linear));

    // ── Sequence ──────────────────────────────────────
    _logoCtrl.forward().whenComplete(() {
      if (!mounted) return;
      _textCtrl.forward().whenComplete(() {
        if (!mounted) return;
        _pillsCtrl.forward();
        _barCtrl.forward();
      });
    });

    Timer(const Duration(milliseconds: 2800), _goNext);
  }

  Future<void> _goNext() async {
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final done = prefs.getBool(kOnboardingCompleteKey) ?? false;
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
    _particleCtrl.dispose();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  // ── Build helpers ──────────────────────────────────────────────────────

  Widget _buildBackground(BuildContext context) {
    final dark = FinesseTheme.isDark(context);
    final bg = FinesseTheme.pageCanvas(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: bg),

        // Grid
        CustomPaint(painter: _GridPainter(light: !dark)),

        // Glow top-right
        Positioned(
          top: -80,
          right: -80,
          child: Container(
            width: 280,
            height: 280,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0x2E10B981), Colors.transparent],
              ),
            ),
          ),
        ),

        // Glow bottom-left
        Positioned(
          bottom: -60,
          left: -60,
          child: Container(
            width: 240,
            height: 240,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0x1E3B82F6), Colors.transparent],
              ),
            ),
          ),
        ),

        // Particles
        AnimatedBuilder(
          animation: _particleCtrl,
          builder: (_, _) => CustomPaint(
            painter: _ParticlePainter(
              progress: _particleCtrl.value,
              particles: _particles,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRings() {
    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (_, child) =>
          Transform.scale(scale: _pulseScale.value, child: child),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer ring
          Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: FinesseBrand.emerald.withValues(alpha: 0.10),
                width: 1,
              ),
            ),
          ),
          // Middle ring
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: FinesseBrand.emerald.withValues(alpha: 0.16),
                width: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return AnimatedBuilder(
      animation: _logoCtrl,
      builder: (_, _) => Opacity(
        opacity: _logoOpacity.value,
        child: Transform.scale(
          scale: _logoScale.value,
          child: Stack(
            alignment: Alignment.center,
            children: [
              _buildRings(),
              // Logo circle
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [FinesseBrand.emerald, Color(0xFF34D399)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: FinesseBrand.emerald.withValues(alpha: 0.4),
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

  Widget _buildShimmerText(BuildContext context, String text, TextStyle style) {
    final scheme = Theme.of(context).colorScheme;
    final dark = FinesseTheme.isDark(context);
    return AnimatedBuilder(
      animation: _shimmerAnim,
      builder: (_, _) {
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            stops: [
              (_shimmerAnim.value - 0.3).clamp(0.0, 1.0),
              _shimmerAnim.value.clamp(0.0, 1.0),
              (_shimmerAnim.value + 0.3).clamp(0.0, 1.0),
            ],
            colors: dark
                ? const [Colors.white, Color(0xFFA7F3D0), Colors.white]
                : [scheme.onSurface, scheme.primary, scheme.onSurface],
          ).createShader(bounds),
          child: Text(text, style: style),
        );
      },
    );
  }

  Widget _buildTextSection(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = FinesseTheme.isDark(context);
    final taglineColor = dark
        ? Colors.white.withValues(alpha: 0.55)
        : scheme.onSurfaceVariant;
    return AnimatedBuilder(
      animation: _textCtrl,
      builder: (_, _) => Column(
        children: [
          // App name with shimmer
          FadeTransition(
            opacity: _nameOpacity,
            child: SlideTransition(
              position: _nameSlide,
              child: _buildShimmerText(
                context,
                'Finesse',
                TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.0,
                  color: dark ? Colors.white : scheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Tagline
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
                  fontWeight: FontWeight.w400,
                  color: taglineColor,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPills() {
    return AnimatedBuilder(
      animation: _pillsCtrl,
      builder: (_, _) => FadeTransition(
        opacity: _pillsOpacity,
        child: SlideTransition(
          position: _pillsSlide,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: _pills.map((p) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: p.color.withValues(alpha: 0.12),
                    border: Border.all(
                      color: p.color.withValues(alpha: 0.25),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    p.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textColor,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = FinesseTheme.isDark(context);
    final track = dark
        ? Colors.white.withValues(alpha: 0.08)
        : scheme.outline.withValues(alpha: 0.22);
    final label = dark
        ? Colors.white.withValues(alpha: 0.28)
        : scheme.onSurfaceVariant.withValues(alpha: 0.65);
    return AnimatedBuilder(
      animation: _barCtrl,
      builder: (_, _) => Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: _barCtrl.value,
              minHeight: 3,
              backgroundColor: track,
              valueColor: AlwaysStoppedAnimation<Color>(FinesseBrand.emerald),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'LOADING…',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: label,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildBackground(context),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLogo(),
                    const SizedBox(height: 32),
                    _buildTextSection(context),
                    const SizedBox(height: 32),
                    _buildPills(),
                    const SizedBox(height: 52),
                    _buildProgressBar(context),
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
