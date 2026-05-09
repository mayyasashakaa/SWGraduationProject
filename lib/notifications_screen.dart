import 'package:flutter/material.dart';

import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';
import '../widgets/finesse_screen_chrome.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  final List<Map<String, dynamic>> notifications = const [
    {
      "title": "Workout Reminder",
      "body": "Don't forget your 30 min Full Body Burn today!",
      "time": "1h ago",
      "icon": Icons.fitness_center_rounded,
      "color": Colors.orange,
    },
    {
      "title": "New Meal Plan",
      "body": "Your new meal plan for this week is ready.",
      "time": "3h ago",
      "icon": Icons.restaurant_menu_rounded,
      "color": Colors.teal,
    },
    {
      "title": "Achievement Unlocked",
      "body": "You reached 8,000 steps today! Keep it up 💪",
      "time": "Yesterday",
      "icon": Icons.emoji_events_rounded,
      "color": Colors.amber,
    },
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: FinesseTheme.scaffoldBg(context),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Elegant Header
          SliverAppBar(
            expandedHeight: 140,
            pinned: true,
            stretch: true,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              centerTitle: false,
              titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
              title: const Text(
                "Notifications",
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                  shadows: [Shadow(color: Colors.black26, blurRadius: 10)],
                ),
              ),
              background: DecoratedBox(
                decoration: FinesseScreenChrome.heroAppBarDecoration(context),
              ),
            ),
          ),

          // Notifications List
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final item = notifications[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _notificationCard(
                    context,
                    item["title"]!,
                    item["body"]!,
                    item["time"]!,
                    item["icon"] as IconData,
                    item["color"] as Color,
                  ),
                );
              }, childCount: notifications.length),
            ),
          ),
        ],
      ),
    );
  }

  Widget _notificationCard(
    BuildContext context,
    String title,
    String body,
    String time,
    IconData icon,
    Color accentColor,
  ) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () {}, // Interaction handler
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Stylized Icon Box
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: accentColor, size: 26),
                ),
                const SizedBox(width: 16),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            time,
                            style: TextStyle(
                              color: scheme.onSurface.withOpacity(0.4),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        body,
                        style: TextStyle(
                          color: scheme.onSurface.withOpacity(0.65),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
