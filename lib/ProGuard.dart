// lib/widgets/pro_guard.dart
// ─────────────────────────────────────────────────────────────
// Wrap any widget/button with ProGuard to block it after trial
//
// Usage:
//   ProGuard(
//     token: widget.token,
//     subscription: _subscription,   // SubscriptionStatus
//     featureName: "AI Chat",
//     child: YourWidget(),
//   )
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'paywallScreen.dart';
import '../services/SubscriptionService.dart';

class ProGuard extends StatelessWidget {
  final String token;
  final SubscriptionStatus subscription;
  final String featureName;
  final Widget child;
  final VoidCallback? onUnlocked; // called after successful upgrade

  const ProGuard({
    super.key,
    required this.token,
    required this.subscription,
    required this.featureName,
    required this.child,
    this.onUnlocked,
  });

  void _showPaywall(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaywallScreen(
          token: token,
          blockedFeature: featureName,
          onSuccess: onUnlocked,
        ),
        fullscreenDialog: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // User has full access (trial or pro) → show normally
    if (subscription.hasFullAccess) return child;

    // Trial expired → show locked overlay
    return GestureDetector(
      onTap: () => _showPaywall(context),
      behavior: HitTestBehavior.opaque,
      child: Stack(
        children: [
          // Dim the original widget
          Opacity(opacity: 0.35, child: IgnorePointer(child: child)),

          // Lock badge overlay
          Positioned.fill(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C6EFA),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7C6EFA).withOpacity(0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.workspace_premium_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    Text(
                      "Pro Feature",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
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

// ── Simpler helper: proAction ─────────────────────────────────
// Use when you need to guard a tap/button (not a visible widget)
//
// Example:
//   onTap: proAction(
//     context: context,
//     token: token,
//     subscription: _sub,
//     featureName: "Video Call",
//     action: () => Navigator.push(...),
//   ),

VoidCallback proAction({
  required BuildContext context,
  required String token,
  required SubscriptionStatus subscription,
  required String featureName,
  required VoidCallback action,
  VoidCallback? onUnlocked,
}) {
  return () {
    if (subscription.hasFullAccess) {
      action();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaywallScreen(
            token: token,
            blockedFeature: featureName,
            onSuccess: onUnlocked,
          ),
          fullscreenDialog: true,
        ),
      );
    }
  };
}
