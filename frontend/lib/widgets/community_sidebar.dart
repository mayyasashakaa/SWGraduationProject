import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);
const _colorTeal = Color(0xFF06B6D4);

class CommunitySidebar extends StatelessWidget {
  final Map<String, dynamic>? widgets;
  final String token; // ← أضف هذا
  final Color cardColor;
  final Color dividerColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color textCaption;
  final Color iconBg;

  const CommunitySidebar({
    super.key,
    required this.widgets,
    required this.token, // ← أضف هذا
    required this.cardColor,
    required this.dividerColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.textCaption,
    required this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    final weather = widgets?['weather'] as Map<String, dynamic>?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Weather card ───────────────────────────────────────────────
        _SidebarCard(
          cardColor: cardColor,
          dividerColor: dividerColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _colorTeal.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.wb_sunny_rounded,
                      color: _colorTeal,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          weather?['city']?.toString() ?? 'Nablus',
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          weather?['region']?.toString() ?? 'Palestine',
                          style: TextStyle(color: textCaption, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${weather?['temp_c'] ?? '--'}°',
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                weather?['description']?.toString() ?? '—',
                style: TextStyle(color: textSecondary, fontSize: 12),
              ),
              if (weather?['humidity'] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Humidity ${weather!['humidity']}%',
                    style: TextStyle(color: textCaption, fontSize: 11),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Invite Friend card ─────────────────────────────────────────
        _InviteFriendCard(
          token: token,
          cardColor: cardColor,
          dividerColor: dividerColor,
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          textCaption: textCaption,
          iconBg: iconBg,
        ),
        const SizedBox(height: 12),

        // ── Tip card ───────────────────────────────────────────────────
        _SidebarCard(
          cardColor: cardColor,
          dividerColor: dividerColor,
          child: Row(
            children: [
              Icon(
                Icons.tips_and_updates_rounded,
                color: _accentStart.withValues(alpha: 0.8),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Share your progress, comment, and follow friends to earn XP and level up!',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Invite Friend Card ───────────────────────────────────────────────────────
class _InviteFriendCard extends StatelessWidget {
  final String token;
  final Color cardColor;
  final Color dividerColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color textCaption;
  final Color iconBg;

  const _InviteFriendCard({
    required this.token,
    required this.cardColor,
    required this.dividerColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.textCaption,
    required this.iconBg,
  });

  String _getReferralCode() {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return 'FINESSE';
      final payload = parts[1];
      final padded = payload.padRight(
        payload.length + (4 - payload.length % 4) % 4,
        '=',
      );
      final decoded = utf8.decode(base64Url.decode(padded));
      final map = jsonDecode(decoded) as Map<String, dynamic>;
      final userId = map['userId'] ?? map['user_id'] ?? map['id'] ?? map['sub'];
      if (userId != null) return 'FINESSE${userId.toString()}';
    } catch (_) {}
    return 'FINESSE';
  }

  void _share(BuildContext context, String code) {
    Share.share(
      'Join me on Finesse — the best app to track your health and fitness! 💪\n'
      'Use my code when you sign up: $code\n'
      'Download the app now: https://finesse.app',
      subject: 'Invite to Finesse',
    );
  }

  void _copyCode(BuildContext context, String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Code copied!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final code = _getReferralCode();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _accentStart.withValues(alpha: 0.25),
          width: 1,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _accentStart.withValues(alpha: 0.08),
            _accentEnd.withValues(alpha: 0.03),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _accentStart.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.card_giftcard_rounded,
                    color: _accentStart,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Invite a Friend',
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Share the app with your friends',
                        style: TextStyle(color: textSecondary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Code box — اضغط لنسخ
            GestureDetector(
              onTap: () => _copyCode(context, code),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _accentStart.withValues(alpha: 0.20),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        code,
                        style: const TextStyle(
                          color: _accentStart,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.copy_rounded,
                      color: _accentStart,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Share button
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _share(context, code),
                icon: const Icon(Icons.share_rounded, size: 16),
                label: const Text(
                  'Share with a friend',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _accentStart,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Sidebar Card ─────────────────────────────────────────────────────────────
class _SidebarCard extends StatelessWidget {
  final Color cardColor;
  final Color dividerColor;
  final Widget child;

  const _SidebarCard({
    required this.cardColor,
    required this.dividerColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: dividerColor, width: 0.5),
      ),
      child: child,
    );
  }
}
