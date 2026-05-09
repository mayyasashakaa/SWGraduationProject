import 'package:flutter/material.dart';

import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';

/// Subtle grid overlay (same language as [SplashScreen]).
class FinesseGridPainter extends CustomPainter {
  const FinesseGridPainter({this.light = false});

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
  bool shouldRepaint(covariant FinesseGridPainter oldDelegate) =>
      oldDelegate.light != light;
}

/// Full-screen navy canvas + grid + soft emerald / blue glows (splash / sign-in).
class FinesseNavyBackdrop extends StatelessWidget {
  const FinesseNavyBackdrop({
    super.key,
    this.showGrid = true,
    this.canvasColor,
  });

  final bool showGrid;

  /// When null, uses [FinesseTheme.pageCanvas] so light/dark matches the app.
  final Color? canvasColor;

  @override
  Widget build(BuildContext context) {
    final light = !FinesseTheme.isDark(context);
    final bg = canvasColor ?? FinesseTheme.pageCanvas(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: bg),
        if (showGrid) CustomPaint(painter: FinesseGridPainter(light: light)),
        Positioned(
          top: -80,
          right: -80,
          child: Container(
            width: 280,
            height: 280,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0x2510B981), Colors.transparent],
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
                colors: [Color(0x1E3B82F6), Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
