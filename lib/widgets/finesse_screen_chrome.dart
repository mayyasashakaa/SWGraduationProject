import 'package:flutter/material.dart';

import '../theme/finesse_brand.dart';

/// Shared hero bars / backgrounds so feature screens match Home & auth.
abstract final class FinesseScreenChrome {
  /// Indigo → teal hero (home header family). [context] reserved for future
  /// theme tweaks; titles stay light-on-gradient in both modes.
  static BoxDecoration heroAppBarDecoration(BuildContext context) {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF0A0F1F),
          Color(0xFF1E1B4B),
          FinesseBrand.tealDeep,
          FinesseBrand.accent,
        ],
        stops: [0.0, 0.28, 0.62, 1.0],
      ),
      boxShadow: [
        BoxShadow(
          color: FinesseBrand.accent.withValues(alpha: 0.28),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  /// Warm strip for meal-related screens.
  static BoxDecoration mealAppBarDecoration(BuildContext context) {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFF9F59), Color(0xFFEA580C), Color(0xFF9A3412)],
        stops: [0.0, 0.48, 1.0],
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFFEA580C).withValues(alpha: 0.35),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }
}
