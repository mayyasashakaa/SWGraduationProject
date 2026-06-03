// lib/screens/paywall_screen.dart
// ─────────────────────────────────────────────────────────────
// Shown when user's trial expires and they try to use a Pro feature
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'services/SubscriptionService.dart';

// ── Your Stripe price ID (from Stripe Dashboard) ──────────────
// Replace with your actual price ID
const _stripePriceId = "price_1TcMxEHrVAFr5mmsLBPEw5O6";
const _monthlyPrice = "\$9.99"; // or whatever you charge

class PaywallScreen extends StatefulWidget {
  final String token;
  final String? blockedFeature; // optional: which feature was blocked
  final VoidCallback? onSuccess; // called after successful upgrade

  const PaywallScreen({
    super.key,
    required this.token,
    this.blockedFeature,
    this.onSuccess,
  });

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  bool _loading = false;

  static const _accent = Color(0xFF7C6EFA);

  final _proFeatures = const [
    _Feature(
      Icons.chat_bubble_rounded,
      "Unlimited AI Coach Chat",
      "Ask anything, anytime — no limits.",
    ),
    _Feature(
      Icons.videocam_rounded,
      "Video Calls",
      "Live sessions with your coach.",
    ),
    _Feature(
      Icons.insights_rounded,
      "Advanced Analytics",
      "Deep progress charts & trends.",
    ),
    _Feature(
      Icons.restaurant_menu_rounded,
      "Custom Meal Plans",
      "Personalized weekly plans.",
    ),
    _Feature(
      Icons.emoji_events_rounded,
      "All Challenges",
      "Unlock every challenge available.",
    ),
    _Feature(
      Icons.notifications_active,
      "Smart Reminders",
      "AI-powered workout & meal nudges.",
    ),
  ];

  Future<void> _onUpgrade() async {
    setState(() => _loading = true);
    final session = await SubscriptionService.createCheckoutSession(
      token: widget.token,
      priceId: _stripePriceId,
    );
    final url = session?["url"] as String?;
    if (!mounted) return;
    setState(() => _loading = false);

    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not open checkout. Try again.")),
      );
      return;
    }

    // Open Stripe checkout in browser
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      await Future.delayed(const Duration(seconds: 8));
      final sessionId = Uri.parse(url).queryParameters['session_id'] ?? '';

      await Future.delayed(const Duration(seconds: 3));
      await SubscriptionService.verifyPayment(
        token: widget.token,
        sessionId: sessionId,
      );
      widget.onSuccess?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F14),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ── Close button ────────────────────────────────
              Align(
                alignment: Alignment.topRight,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white54,
                      size: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // ── Crown icon ──────────────────────────────────
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7C6EFA), Color(0xFF9B6EFA)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: _accent.withOpacity(0.4),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 20),

              // ── Headline ────────────────────────────────────
              const Text(
                "Upgrade to Pro",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.blockedFeature != null
                    ? '"${widget.blockedFeature}" is a Pro feature.'
                    : "Your free trial has ended.",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54, fontSize: 14),
              ),
              const SizedBox(height: 32),

              // ── Feature list ────────────────────────────────
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _accent.withOpacity(0.25)),
                ),
                child: Column(
                  children: _proFeatures
                      .map((f) => _FeatureTile(feature: f))
                      .toList(),
                ),
              ),
              const SizedBox(height: 28),

              // ── Price badge ─────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _monthlyPrice,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    "/month",
                    style: TextStyle(color: Colors.white38, fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                "Cancel anytime",
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
              const SizedBox(height: 24),

              // ── CTA button ──────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 56,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7C6EFA), Color(0xFF9B6EFA)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: _accent.withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _loading ? null : _onUpgrade,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _loading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          )
                        : const Text(
                            "Start Pro — $_monthlyPrice/mo",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "Secure payment via Stripe • Cancel anytime",
                style: TextStyle(color: Colors.white24, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Feature row ───────────────────────────────────────────────
class _Feature {
  final IconData icon;
  final String title, subtitle;
  const _Feature(this.icon, this.title, this.subtitle);
}

class _FeatureTile extends StatelessWidget {
  final _Feature feature;
  const _FeatureTile({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF7C6EFA).withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(feature.icon, color: const Color(0xFF7C6EFA), size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feature.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  feature.subtitle,
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.check_circle_rounded,
            color: Color(0xFF7C6EFA),
            size: 20,
          ),
        ],
      ),
    );
  }
}
