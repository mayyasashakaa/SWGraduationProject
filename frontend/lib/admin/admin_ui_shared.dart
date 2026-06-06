import 'package:flutter/material.dart';

import '../../theme/finesse_brand.dart';
import '../../theme/finesse_theme.dart';
import '../../widgets/finesse_screen_chrome.dart';

// ─── Accent ───────────────────────────────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);

// ─── Palette (shared across all admin screens) ────────────────────────────────
class AdminPalette {
  final Color scaffold, appBar, card, divider, iconBg;
  final Color textPrimary, textSecondary, textCaption;
  final bool isDark;

  const AdminPalette({
    required this.scaffold,
    required this.appBar,
    required this.card,
    required this.divider,
    required this.iconBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.textCaption,
    required this.isDark,
  });

  factory AdminPalette.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? AdminPalette._dark() : AdminPalette._light();
  }

  factory AdminPalette._dark() => const AdminPalette(
    scaffold: Color(0xFF0F0F14),
    appBar: Color(0xFF0F0F14),
    card: Color(0xFF1E1E2E),
    divider: Color(0x0FFFFFFF),
    iconBg: Color(0xFF252535),
    textPrimary: Color(0xDEFFFFFF),
    textSecondary: Color(0x99FFFFFF),
    textCaption: Color(0x55FFFFFF),
    isDark: true,
  );

  factory AdminPalette._light() => const AdminPalette(
    scaffold: Color(0xFFF5F5F7),
    appBar: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    divider: Color(0x14000000),
    iconBg: Color(0xFFF0F0F5),
    textPrimary: Color(0xFF111111),
    textSecondary: Color(0x99000000),
    textCaption: Color(0x55000000),
    isDark: false,
  );
}

// ─── Role helpers ─────────────────────────────────────────────────────────────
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

/// Human-readable labels for DB table keys.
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

// ─── Scaffold background ──────────────────────────────────────────────────────
Color adminScaffoldBg(BuildContext context) =>
    AdminPalette.of(context).scaffold;

// ─── Section header ───────────────────────────────────────────────────────────
/// Shared section header used across all admin panes — matches the new design system.
Widget adminSectionHeader(
  BuildContext context, {
  required String title,
  String? subtitle,
  IconData? icon,
  Color? iconColor,
}) {
  final p = AdminPalette.of(context);
  final color = iconColor ?? _accentStart;
  return Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: color),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: p.textPrimary,
                ),
              ),
            ),
          ],
        ),
        if (subtitle != null && subtitle.isNotEmpty) ...[
          const SizedBox(height: 4),
          Padding(
            padding: EdgeInsets.only(left: icon != null ? 35 : 0),
            child: Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                height: 1.35,
                color: p.textCaption,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

// ─── KPI card ─────────────────────────────────────────────────────────────────
Widget adminKpiCard(
  BuildContext context, {
  required IconData icon,
  required String value,
  required String title,
  required String hint,
  Color? accent,
}) {
  final p = AdminPalette.of(context);
  final color = accent ?? _accentStart;
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: p.card,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: color.withValues(alpha: 0.22)),
      boxShadow: p.isDark
          ? null
          : [
              BoxShadow(
                color: color.withValues(alpha: 0.09),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(height: 12),
        Text(
          value,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: p.textPrimary,
            letterSpacing: -0.8,
            height: 1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: p.textPrimary,
          ),
        ),
        Text(
          hint,
          style: TextStyle(fontSize: 11, height: 1.25, color: p.textCaption),
        ),
      ],
    ),
  );
}

// ─── Panel decoration ─────────────────────────────────────────────────────────
Decoration adminPanelDecoration(BuildContext context, {Color? accentBorder}) {
  final p = AdminPalette.of(context);
  return BoxDecoration(
    color: p.card,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(
      color: accentBorder?.withValues(alpha: 0.22) ?? p.divider,
      width: 0.5,
    ),
    boxShadow: p.isDark
        ? null
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
  );
}

// ─── Staff role helpers (role labels + subtitle) ──────────────────────────────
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

// ─── Staff hub app bar (kept for backward compatibility) ──────────────────────
/// Returns a custom PreferredSizeWidget matching the new design palette.
PreferredSizeWidget staffHubAppBar(
  BuildContext context, {
  required String viewerRole,
  List<Widget>? actions,
}) {
  final p = AdminPalette.of(context);
  final label = finesseStaffRoleLabel(viewerRole);

  Color roleAccent;
  IconData roleIcon;
  switch (viewerRole.trim().toLowerCase()) {
    case 'coach':
      roleAccent = const Color(0xFFF59E0B);
      roleIcon = Icons.fitness_center_rounded;
      break;
    case 'nutritionist':
      roleAccent = const Color(0xFF10B981);
      roleIcon = Icons.restaurant_menu_rounded;
      break;
    default:
      roleAccent = _accentStart;
      roleIcon = Icons.admin_panel_settings_rounded;
  }

  return PreferredSize(
    preferredSize: const Size.fromHeight(64),
    child: Container(
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [roleAccent, roleAccent.withValues(alpha: 0.75)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: roleAccent.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(roleIcon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$label workspace',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      staffHubSubtitle(viewerRole),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: p.textCaption,
                      ),
                    ),
                  ],
                ),
              ),
              if (actions != null) ...actions,
            ],
          ),
        ),
      ),
    ),
  );
}

/// Inner pane sliver app bar — kept for any screen still using it.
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
