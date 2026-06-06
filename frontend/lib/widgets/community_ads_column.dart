import 'package:flutter/material.dart';

const _accentStart = Color(0xFF7C6EFA);
const _accentSoft = Color(0xFFEEEAFF);

class CommunityAdsColumn extends StatelessWidget {
  final Color cardColor;
  final Color dividerColor;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback? onProTap;
  final VoidCallback? onChallengesTap;
  final VoidCallback? onWaterTap;

  const CommunityAdsColumn({
    super.key,
    required this.cardColor,
    required this.dividerColor,
    required this.textPrimary,
    required this.textSecondary,
    this.onProTap,
    this.onChallengesTap,
    this.onWaterTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SoftAdCard(
          cardColor: cardColor,
          dividerColor: dividerColor,
          accent: _accentStart,
          accentBg: _accentSoft,
          icon: Icons.workspace_premium_rounded,
          title: 'Finesse Pro',
          subtitle: 'Smart meal plans, AI coach, and advanced tracking',
          cta: 'Upgrade',
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          onTap: onProTap,
        ),
        const SizedBox(height: 12),
        _SoftAdCard(
          cardColor: cardColor,
          dividerColor: dividerColor,
          accent: const Color(0xFF5B9A8B),
          accentBg: const Color(0xFFE8F5F1),
          icon: Icons.emoji_events_rounded,
          title: 'Weekly Challenges',
          subtitle: 'Compete with the community and earn bonus XP',
          cta: 'Join',
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          onTap: onChallengesTap,
        ),
        const SizedBox(height: 12),
        _SoftAdCard(
          cardColor: cardColor,
          dividerColor: dividerColor,
          accent: const Color(0xFF8B7BA8),
          accentBg: const Color(0xFFF3EFF8),
          icon: Icons.water_drop_rounded,
          title: 'Water Tracking',
          subtitle: 'Tap to open your daily water tracker',
          cta: 'Open',
          textPrimary: textPrimary,
          textSecondary: textSecondary,
          onTap: onWaterTap,
        ),
      ],
    );
  }
}

class _SoftAdCard extends StatelessWidget {
  final Color cardColor;
  final Color dividerColor;
  final Color accent;
  final Color accentBg;
  final IconData icon;
  final String title;
  final String subtitle;
  final String cta;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback? onTap;

  const _SoftAdCard({
    required this.cardColor,
    required this.dividerColor,
    required this.accent,
    required this.accentBg,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.textPrimary,
    required this.textSecondary,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: dividerColor, width: 0.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accentBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: accent, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: textSecondary,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        cta,
                        style: TextStyle(
                          color: accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
