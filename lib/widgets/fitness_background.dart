import 'dart:math' as math;
import 'package:flutter/material.dart';

// ─── Accent (matches settings_screen) ────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Fitness icon positions ───────────────────────────────────────────────────
class _FitnessIcon {
  final double x; // 0..1 relative to width
  final double y; // 0..1 relative to height
  final double size;
  final double opacity;
  final double rotation; // radians
  final IconData icon;

  const _FitnessIcon({
    required this.x,
    required this.y,
    required this.size,
    required this.opacity,
    required this.rotation,
    required this.icon,
  });
}

// ─── Painter ──────────────────────────────────────────────────────────────────
class _FitnessBgPainter extends CustomPainter {
  final bool isDark;
  final double animValue; // 0..1 for subtle float animation

  static const _icons = [
    _FitnessIcon(
      x: 0.08,
      y: 0.12,
      size: 28,
      opacity: 0.07,
      rotation: -0.3,
      icon: Icons.fitness_center_rounded,
    ),
    _FitnessIcon(
      x: 0.88,
      y: 0.08,
      size: 22,
      opacity: 0.06,
      rotation: 0.2,
      icon: Icons.directions_run_rounded,
    ),
    _FitnessIcon(
      x: 0.92,
      y: 0.38,
      size: 18,
      opacity: 0.05,
      rotation: 0.4,
      icon: Icons.monitor_heart_outlined,
    ),
    _FitnessIcon(
      x: 0.05,
      y: 0.42,
      size: 20,
      opacity: 0.06,
      rotation: -0.15,
      icon: Icons.local_fire_department_rounded,
    ),
    _FitnessIcon(
      x: 0.15,
      y: 0.72,
      size: 24,
      opacity: 0.055,
      rotation: 0.25,
      icon: Icons.restaurant_menu_rounded,
    ),
    _FitnessIcon(
      x: 0.85,
      y: 0.68,
      size: 20,
      opacity: 0.06,
      rotation: -0.2,
      icon: Icons.water_drop_outlined,
    ),
    _FitnessIcon(
      x: 0.50,
      y: 0.06,
      size: 16,
      opacity: 0.045,
      rotation: 0.1,
      icon: Icons.bolt_rounded,
    ),
    _FitnessIcon(
      x: 0.75,
      y: 0.88,
      size: 22,
      opacity: 0.055,
      rotation: -0.35,
      icon: Icons.sports_gymnastics,
    ),
    _FitnessIcon(
      x: 0.30,
      y: 0.90,
      size: 18,
      opacity: 0.05,
      rotation: 0.3,
      icon: Icons.trending_up_rounded,
    ),
    _FitnessIcon(
      x: 0.95,
      y: 0.55,
      size: 16,
      opacity: 0.045,
      rotation: -0.1,
      icon: Icons.timer_outlined,
    ),
    _FitnessIcon(
      x: 0.02,
      y: 0.60,
      size: 14,
      opacity: 0.04,
      rotation: 0.5,
      icon: Icons.self_improvement_rounded,
    ),
    _FitnessIcon(
      x: 0.60,
      y: 0.94,
      size: 16,
      opacity: 0.045,
      rotation: -0.4,
      icon: Icons.sports_score_rounded,
    ),
  ];

  _FitnessBgPainter({required this.isDark, required this.animValue});

  @override
  void paint(Canvas canvas, Size size) {
    final baseColor = isDark
        ? Colors.white.withValues(alpha: 1.0)
        : _accentStart.withValues(alpha: 1.0);

    for (int i = 0; i < _icons.length; i++) {
      final fi = _icons[i];

      // Subtle float: each icon moves slightly on its own phase
      final phase = (i / _icons.length) * math.pi * 2;
      final floatY = math.sin(animValue * math.pi * 2 + phase) * 4.0;

      final x = size.width * fi.x;
      final y = size.height * fi.y + floatY;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(fi.rotation);

      // Draw icon as text (Material Icons font)
      final tp = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(fi.icon.codePoint),
          style: TextStyle(
            fontSize: fi.size,
            fontFamily: fi.icon.fontFamily,
            package: fi.icon.fontPackage,
            color: baseColor.withValues(alpha: fi.opacity),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // ── Subtle grid ──────────────────────────────────────────────────────
    final gridPaint = Paint()
      ..color = _accentStart.withValues(alpha: isDark ? 0.04 : 0.03)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(_FitnessBgPainter old) =>
      old.animValue != animValue || old.isDark != isDark;
}

// ─── Public Widget ────────────────────────────────────────────────────────────
/// Drop this anywhere as the bottom-most layer in a Stack.
/// It floats the fitness icons gently and draws a subtle grid.
///
/// Usage:
/// ```dart
/// Stack(
///   fit: StackFit.expand,
///   children: [
///     ColoredBox(color: p.scaffold),
///     const FitnessBackground(),
///     // ... rest of your UI
///   ],
/// )
/// ```
class FitnessBackground extends StatefulWidget {
  final bool animate;
  const FitnessBackground({super.key, this.animate = true});

  @override
  State<FitnessBackground> createState() => _FitnessBackgroundState();
}

class _FitnessBackgroundState extends State<FitnessBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
    if (widget.animate) _ctrl.repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => CustomPaint(
        painter: _FitnessBgPainter(
          isDark: isDark,
          animValue: widget.animate ? _ctrl.value : 0,
        ),
        size: Size.infinite,
      ),
    );
  }
}

// ─── Glow blobs (reusable) ────────────────────────────────────────────────────
class FitnessGlows extends StatelessWidget {
  const FitnessGlows({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: -100,
          right: -100,
          child: Container(
            width: 320,
            height: 320,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0x287C6EFA), Colors.transparent],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -80,
          left: -80,
          child: Container(
            width: 280,
            height: 280,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0x1E9B6EFA), Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
