import 'package:flutter/material.dart';

import '../../theme/finesse_brand.dart';
import '../../theme/finesse_theme.dart';
import '../../widgets/finesse_screen_chrome.dart';

bool finesseStaffHubEligible(String? role) {
  final r = (role ?? "").trim().toLowerCase();
  return r == "admin" || r == "coach" || r == "nutritionist";
}

String finesseStaffRoleLabel(String? role) {
  switch ((role ?? "").trim().toLowerCase()) {
    case "admin":
      return "Admin";
    case "coach":
      return "Coach";
    case "nutritionist":
      return "Nutritionist";
    default:
      return "User";
  }
}

/// Human-readable labels for DB table keys in admin overview.
String prettyTableLabel(String key) {
  const map = {
    "users": "Users",
    "role": "Roles",
    "meals": "Meals (catalog)",
    "exercises": "Exercises (catalog)",
    "challenges": "Challenges",
    "meal_plans": "Meal plans",
    "workout_plans": "Workout plans",
    "meal_plan_details": "Meal plan lines",
    "workout_plan_details": "Workout plan lines",
    "meal_intake": "Logged meal intake",
    "workout_log": "Workout minutes log",
    "water_tracking": "Water entries",
    "daily_steps": "Daily steps rows",
    "progress": "Body progress",
    "user_challenges": "User ↔ challenge",
    "user_calories": "Calorie snapshots",
    "food_categories": "Food categories",
    "ai_chat_history": "AI chat messages",
    "support_threads": "Support tickets",
    "support_messages": "Support messages",
  };
  return map[key] ?? key.replaceAll("_", " ");
}

Widget adminSectionHeader(
  BuildContext context, {
  required String title,
  String? subtitle,
  IconData? icon,
}) {
  final scheme = Theme.of(context).colorScheme;
  return Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: FinesseBrand.accent),
              const SizedBox(width: 8),
            ],
            Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
        if (subtitle != null && subtitle.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              subtitle,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    ),
  );
}

Widget adminKpiCard(
  BuildContext context, {
  required IconData icon,
  required String value,
  required String title,
  required String hint,
}) {
  final scheme = Theme.of(context).colorScheme;
  return Card(
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.45)),
    ),
    color: scheme.surfaceContainerLow,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: FinesseBrand.accent, size: 24),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: scheme.onSurface,
            ),
          ),
          Text(
            hint,
            style: TextStyle(
              fontSize: 11,
              height: 1.25,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Soft panel used across admin screens.
Decoration adminPanelDecoration(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return BoxDecoration(
    color: scheme.surfaceContainerLow,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.4)),
  );
}

Color adminScaffoldBg(BuildContext context) => FinesseTheme.scaffoldBg(context);

String staffHubSubtitle(String role) {
  switch (role.trim().toLowerCase()) {
    case 'admin':
      return 'Overview, members & full catalog';
    case 'coach':
      return 'Members & exercise library';
    case 'nutritionist':
      return 'Members, meals & food categories';
    default:
      return 'Staff workspace';
  }
}

/// Gradient app bar shared by admin / coach / nutritionist hubs.
PreferredSizeWidget staffHubAppBar(
  BuildContext context, {
  required String viewerRole,
  List<Widget>? actions,
}) {
  final label = finesseStaffRoleLabel(viewerRole);
  return AppBar(
    elevation: 0,
    scrolledUnderElevation: 0,
    backgroundColor: Colors.transparent,
    foregroundColor: Colors.white,
    flexibleSpace: Container(
      decoration: FinesseScreenChrome.heroAppBarDecoration(context),
    ),
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label workspace',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            letterSpacing: -0.3,
          ),
        ),
        Text(
          staffHubSubtitle(viewerRole),
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.78),
          ),
        ),
      ],
    ),
    actions: actions,
  );
}

/// Inner tab hero (Overview, Members, …) — matches home / auth chrome.
SliverAppBar staffPaneSliverAppBar(
  BuildContext context, {
  required String title,
  List<Widget>? actions,
  bool pinned = true,
}) {
  return SliverAppBar(
    pinned: pinned,
    elevation: 0,
    scrolledUnderElevation: 0,
    backgroundColor: Colors.transparent,
    foregroundColor: Colors.white,
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    flexibleSpace: Container(
      decoration: FinesseScreenChrome.heroAppBarDecoration(context),
    ),
    actions: actions,
  );
}
