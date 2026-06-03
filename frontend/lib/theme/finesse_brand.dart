import 'package:flutter/material.dart';

/// Shared Finesse visuals — navy base + teal accent (splash, auth, marketing).
class FinesseBrand {
  FinesseBrand._();

  static const Color navy950 = Color(0xFF020617);
  static const Color navy900 = Color(0xFF0B1220);
  static const Color slate = Color(0xFF0F172A);
  static const Color slateLight = Color(0xFF1E293B);

  /// Splash / sign-in canvas and elevated card (login screen).
  static const Color authCanvas = Color(0xFF0A1628);
  static const Color authCard = Color(0xFF111F35);

  /// Primary CTA / brand accent (matches splash hero).
  static const Color teal = Color(0xFF14B8A6);
  static const Color tealDeep = Color(0xFF0F766E);
  static const Color accent = teal;

  /// Secondary accents (feature chips, onboarding variety).
  static const Color sky = Color(0xFF7DD3FC);
  static const Color skyBorder = Color(0xFF0369A1);
  static const Color violet = Color(0xFFC4B5FD);
  static const Color violetBorder = Color(0xFF5B21B6);

  /// Legacy “fitness green” — prefer [accent] for new UI; kept for charts/mint fills.
  static const Color emerald = Color(0xFF22C55E);
  static const Color emeraldDeep = Color(0xFF15803D);
  static const Color indigo = Color(0xFF6366F1);
  static const Color surface = Color(0xFFF8FAFC);
  static const Color surfaceAlt = Color(0xFFF3F6FB);
  static const Color mintSoft = Color(0xFFEFFDF4);

  /// Auth cards, workout headers — deep navy into teal.
  static const LinearGradient gradientHero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy950, slate, tealDeep],
    stops: [0.0, 0.48, 1.0],
  );

  /// Splash / full-screen intro (same language as [gradientHero], vertical wash).
  static const LinearGradient gradientSplash = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [navy950, navy900, slate, Color(0xFF0C1927)],
    stops: [0.0, 0.35, 0.72, 1.0],
  );

  /// Onboarding — soft teal / sky / violet wash over light surfaces.
  static const LinearGradient gradientOnboarding = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE6FFFA), surface, Color(0xFFE0F2FE), Color(0xFFF5F3FF)],
    stops: [0.0, 0.36, 0.7, 1.0],
  );
}

/// Persisted after user finishes or skips onboarding.
const String kOnboardingCompleteKey = 'finesse_onboarding_complete';
