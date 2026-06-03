import 'package:flutter/material.dart';

import 'finesse_brand.dart';

/// Theme-aware surfaces so dark mode applies across the app (avoid hardcoded
/// [FinesseBrand.surface] / [Colors.white] on scaffolds and cards).
class FinesseTheme {
  FinesseTheme._();

  static const Color _glowTeal = Color(0xFF2DD4BF);
  static const Color _glowCyan = Color(0xFF22D3EE);

  /// Dark palette: navy base + teal primary (aligned with splash / auth hero).
  static ColorScheme finesseDarkColorScheme() {
    final base = ColorScheme.fromSeed(
      seedColor: FinesseBrand.accent,
      brightness: Brightness.dark,
    );
    return base.copyWith(
      surface: FinesseBrand.navy950,
      onSurface: const Color(0xFFF0FDFA),
      onSurfaceVariant: const Color(0xFF94A3B8),
      surfaceContainerLowest: const Color(0xFF020617),
      surfaceContainerLow: FinesseBrand.navy900,
      surfaceContainer: const Color(0xFF121C28),
      surfaceContainerHigh: FinesseBrand.slateLight,
      surfaceContainerHighest: const Color(0xFF1E3040),
      primary: FinesseBrand.accent,
      onPrimary: const Color(0xFF042F2E),
      primaryContainer: FinesseBrand.tealDeep,
      onPrimaryContainer: const Color(0xFFCCFBF1),
      secondary: _glowTeal,
      onSecondary: const Color(0xFF042F2E),
      tertiary: FinesseBrand.violet,
      onTertiary: const Color(0xFF1E1B4B),
      outline: _glowTeal.withValues(alpha: 0.38),
      outlineVariant: _glowCyan.withValues(alpha: 0.22),
      shadow: Colors.black,
      scrim: const Color(0xCC000000),
    );
  }

  /// Card / panel shadow: soft dual-tone glow in dark mode.
  static List<BoxShadow> cardAmbientShadow(BuildContext context) {
    if (!isDark(context)) {
      return [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ];
    }
    return [
      BoxShadow(
        color: _glowTeal.withValues(alpha: 0.16),
        blurRadius: 18,
        spreadRadius: -6,
        offset: const Offset(0, 8),
      ),
      BoxShadow(
        color: _glowCyan.withValues(alpha: 0.08),
        blurRadius: 22,
        spreadRadius: -10,
        offset: const Offset(0, 10),
      ),
    ];
  }

  static Border cardAmbientBorder(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Border.all(
      color: s.outline.withValues(alpha: isDark(context) ? 0.55 : 0.14),
      width: 1,
    );
  }

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Page canvas — always matches active light/dark [ColorScheme] (no fixed navy).
  static Color pageCanvas(BuildContext context) =>
      Theme.of(context).colorScheme.surface;

  static Color scaffoldBg(BuildContext context) =>
      Theme.of(context).scaffoldBackgroundColor;

  static Color cardSurface(BuildContext context) =>
      Theme.of(context).colorScheme.surfaceContainerLow;

  static Color cardElevated(BuildContext context) =>
      Theme.of(context).colorScheme.surfaceContainerHigh;

  static Color inputFill(BuildContext context) =>
      Theme.of(context).colorScheme.surfaceContainerHighest;

  static Color dividerSoft(BuildContext context) =>
      Theme.of(context).colorScheme.outline.withValues(alpha: 0.22);

  static List<Color> homeGradient(BuildContext context) {
    if (!isDark(context)) {
      final s = Theme.of(context).colorScheme;
      return [
        s.surface,
        Color.lerp(s.surface, s.primaryContainer, 0.35)!,
        Color.lerp(s.surface, s.tertiaryContainer, 0.22)!,
        s.surfaceContainerLow,
      ];
    }
    return const [
      FinesseBrand.authCanvas,
      FinesseBrand.navy900,
      Color(0xFF0C1927),
      FinesseBrand.slate,
    ];
  }

  static List<Color> mealPlanGradient(BuildContext context) {
    if (!isDark(context)) {
      final s = Theme.of(context).colorScheme;
      return [
        s.surface,
        Color.lerp(s.surface, s.secondaryContainer, 0.28)!,
        s.surfaceContainerLow,
      ];
    }
    return const [
      FinesseBrand.authCanvas,
      Color(0xFF0C1927),
      FinesseBrand.slate,
    ];
  }

  static List<Color> waterGradient(BuildContext context) {
    if (!isDark(context)) {
      final s = Theme.of(context).colorScheme;
      return [
        Color.lerp(s.surface, const Color(0xFF38BDF8), 0.45)!,
        Color.lerp(s.surface, const Color(0xFF0EA5E9), 0.35)!,
        Color.lerp(s.surfaceContainerLow, const Color(0xFF0369A1), 0.2)!,
        s.surface,
      ];
    }
    return const [
      Color(0xFF042F4A),
      Color(0xFF0B3D5C),
      Color(0xFF0C1520),
      FinesseBrand.authCanvas,
    ];
  }

  static List<Color> weightProgressGradient(BuildContext context) {
    if (!isDark(context)) {
      final s = Theme.of(context).colorScheme;
      return [
        Color.lerp(s.surface, s.primaryContainer, 0.4)!,
        s.surfaceContainerLow,
      ];
    }
    return const [Color(0xFF12102A), FinesseBrand.authCanvas];
  }
}

/// Surfaces for login / signup so they follow app brightness.
class AuthFormTokens {
  const AuthFormTokens._({
    required this.canvas,
    required this.card,
    required this.border,
    required this.fieldBg,
    required this.fieldActive,
    required this.text,
    required this.textMuted,
    required this.textHint,
    required this.fieldBorderIdle,
    required this.dividerLine,
    required this.socialButtonFill,
    required this.socialButtonBorder,
    required this.socialButtonFg,
  });

  final Color canvas;
  final Color card;
  final Color border;
  final Color fieldBg;
  final Color fieldActive;
  final Color text;
  final Color textMuted;
  final Color textHint;
  final Color fieldBorderIdle;
  final Color dividerLine;
  final Color socialButtonFill;
  final Color socialButtonBorder;
  final Color socialButtonFg;

  factory AuthFormTokens.of(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (!FinesseTheme.isDark(context)) {
      return AuthFormTokens._(
        canvas: scheme.surface,
        card: scheme.surfaceContainerLow,
        border: scheme.outline.withValues(alpha: 0.22),
        fieldBg: scheme.surfaceContainerHighest.withValues(alpha: 0.75),
        fieldActive: scheme.primary.withValues(alpha: 0.12),
        text: scheme.onSurface,
        textMuted: scheme.onSurfaceVariant,
        textHint: scheme.onSurfaceVariant.withValues(alpha: 0.72),
        fieldBorderIdle: scheme.outline.withValues(alpha: 0.35),
        dividerLine: scheme.outline.withValues(alpha: 0.28),
        socialButtonFill: scheme.surfaceContainerHighest.withValues(
          alpha: 0.65,
        ),
        socialButtonBorder: scheme.outline.withValues(alpha: 0.35),
        socialButtonFg: scheme.onSurfaceVariant,
      );
    }
    return AuthFormTokens._(
      canvas: FinesseBrand.authCanvas,
      card: FinesseBrand.authCard,
      border: const Color(0x0FFFFFFF),
      fieldBg: const Color(0x0DFFFFFF),
      fieldActive: const Color(0x0D10B981),
      text: Colors.white,
      textMuted: const Color(0x66FFFFFF),
      textHint: const Color(0x40FFFFFF),
      fieldBorderIdle: Colors.white.withValues(alpha: 0.10),
      dividerLine: Colors.white.withValues(alpha: 0.08),
      socialButtonFill: const Color(0x0DFFFFFF),
      socialButtonBorder: Colors.white.withValues(alpha: 0.10),
      socialButtonFg: Colors.white.withValues(alpha: 0.7),
    );
  }
}
