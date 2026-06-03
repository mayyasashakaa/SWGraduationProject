import 'package:flutter/material.dart';

// ─── Accent (matches HomeScreen) ─────────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Palette (identical to HomeScreen / SettingsScreen) ──────────────────────
class _Palette {
  final Color scaffold, appBar, card, divider, iconBg;
  final Color textPrimary, textSecondary, textCaption;
  final bool isDark;

  const _Palette({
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

  factory _Palette.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? _Palette._dark() : _Palette._light();
  }

  factory _Palette._dark() => const _Palette(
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

  factory _Palette._light() => const _Palette(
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

// ═══════════════════════════════════════════════════════════════════════════════
// PUBLIC HELPERS — role checks & labels (unchanged logic, same signatures)
// ═══════════════════════════════════════════════════════════════════════════════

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

// ═══════════════════════════════════════════════════════════════════════════════
// adminScaffoldBg — now uses _Palette directly
// ═══════════════════════════════════════════════════════════════════════════════

Color adminScaffoldBg(BuildContext context) => _Palette.of(context).scaffold;

// ═══════════════════════════════════════════════════════════════════════════════
// adminSectionHeader — redesigned to match _SectionHeader from HomeScreen
// ═══════════════════════════════════════════════════════════════════════════════

Widget adminSectionHeader(
  BuildContext context, {
  required String title,
  String? subtitle,
  IconData? icon,
  Color? iconColor,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final p = _Palette.of(context);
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
                child: Icon(icon, size: 16, color: color),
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
            if (actionLabel != null && onAction != null)
              _AdminTappable(
                onTap: onAction,
                borderRadius: BorderRadius.circular(8),
                hoverColor: color.withValues(alpha: 0.08),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Text(
                    actionLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (subtitle != null && subtitle.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: 4, left: icon != null ? 34 : 0),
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
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// adminKpiCard — redesigned to match _StatCard accent style from HomeScreen
// ═══════════════════════════════════════════════════════════════════════════════

Widget adminKpiCard(
  BuildContext context, {
  required IconData icon,
  required String value,
  required String title,
  required String hint,
  Color? accent,
}) {
  final p = _Palette.of(context);
  final accentColor = accent ?? _accentStart;

  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: p.card,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: accentColor.withValues(alpha: 0.22)),
      boxShadow: p.isDark
          ? null
          : [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.09),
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
            color: accentColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: accentColor),
        ),
        const SizedBox(height: 12),
        Text(
          value,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
            height: 1,
            color: p.textPrimary,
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
        const SizedBox(height: 2),
        Text(
          hint,
          style: TextStyle(fontSize: 11, height: 1.25, color: p.textCaption),
        ),
      ],
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// adminPanelDecoration — palette-aware card decoration
// ═══════════════════════════════════════════════════════════════════════════════

Decoration adminPanelDecoration(BuildContext context) {
  final p = _Palette.of(context);
  return BoxDecoration(
    color: p.card,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: p.divider, width: 0.5),
    boxShadow: p.isDark
        ? null
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// staffHubAppBar — palette-aware, replaces gradient-only version
// ═══════════════════════════════════════════════════════════════════════════════

PreferredSizeWidget staffHubAppBar(
  BuildContext context, {
  required String viewerRole,
  List<Widget>? actions,
}) {
  final p = _Palette.of(context);
  final label = finesseStaffRoleLabel(viewerRole);
  final roleAccent = _roleAccentColor(viewerRole);
  final roleIcon = _roleIconData(viewerRole);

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
              // Role icon badge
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
              // Extra actions
              if (actions != null)
                ...actions.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _wrapAction(context, a, p),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Wraps a raw IconButton action into the palette-aware icon button style.
Widget _wrapAction(BuildContext context, Widget action, _Palette p) {
  // If it's already wrapped, pass through; otherwise wrap naively.
  if (action is IconButton) {
    return _AdminTappable(
      onTap: action.onPressed,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: p.iconBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          (action.icon as Icon).icon,
          color: p.textSecondary,
          size: 18,
        ),
      ),
    );
  }
  return action;
}

// ═══════════════════════════════════════════════════════════════════════════════
// staffPaneSliverAppBar — palette-aware sliver app bar for inner panes
// ═══════════════════════════════════════════════════════════════════════════════

SliverAppBar staffPaneSliverAppBar(
  BuildContext context, {
  required String title,
  List<Widget>? actions,
  bool pinned = true,
}) {
  final p = _Palette.of(context);

  return SliverAppBar(
    pinned: pinned,
    elevation: 0,
    scrolledUnderElevation: 0,
    backgroundColor: p.appBar,
    foregroundColor: p.textPrimary,
    surfaceTintColor: Colors.transparent,
    title: Text(
      title,
      style: TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 17,
        letterSpacing: -0.3,
        color: p.textPrimary,
      ),
    ),
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(0.5),
      child: Container(height: 0.5, color: p.divider),
    ),
    actions: actions
        ?.map(
          (a) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _wrapAction(context, a, p),
          ),
        )
        .toList(),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// adminErrorBanner — palette-aware inline error widget
// ═══════════════════════════════════════════════════════════════════════════════

Widget adminErrorBanner(BuildContext context, String message) {
  final p = _Palette.of(context);
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFEF4444).withValues(alpha: p.isDark ? 0.12 : 0.07),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: const Color(0xFFEF4444).withValues(alpha: 0.30),
      ),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.error_outline_rounded,
          size: 18,
          color: Color(0xFFEF4444),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
            ),
          ),
        ),
      ],
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// adminLoadingView — palette-aware centered loading indicator
// ═══════════════════════════════════════════════════════════════════════════════

Widget adminLoadingView(BuildContext context, [String label = "Loading…"]) {
  final p = _Palette.of(context);
  return Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: p.iconBg,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: _accentStart,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: p.textSecondary,
          ),
        ),
      ],
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// adminEmptyHint — palette-aware empty state hint
// ═══════════════════════════════════════════════════════════════════════════════

Widget adminEmptyHint(BuildContext context, String text, {IconData? icon}) {
  final p = _Palette.of(context);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.iconBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              icon ?? Icons.inbox_rounded,
              size: 32,
              color: p.textCaption,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.4, color: p.textSecondary),
          ),
        ],
      ),
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// adminFilledBtn / adminOutlineBtn — palette-aware buttons
// ═══════════════════════════════════════════════════════════════════════════════

Widget adminFilledBtn(
  BuildContext context, {
  required String label,
  required IconData icon,
  required VoidCallback onTap,
  Color? color,
  bool compact = false,
}) {
  final c = color ?? _accentStart;
  return _AdminTappable(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    hoverColor: c.withValues(alpha: 0.15),
    child: Container(
      padding: EdgeInsets.symmetric(
        vertical: compact ? 9 : 11,
        horizontal: compact ? 14 : 16,
      ),
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 16 : 18, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget adminOutlineBtn(
  BuildContext context, {
  required String label,
  required IconData icon,
  required VoidCallback onTap,
  Color? color,
}) {
  final p = _Palette.of(context);
  final c =
      color ?? (p.isDark ? const Color(0x99FFFFFF) : const Color(0x99000000));
  return _AdminTappable(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    hoverColor: c.withValues(alpha: 0.08),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: c),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: c,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// adminAccentFab — gradient FAB matching home screen style
// ═══════════════════════════════════════════════════════════════════════════════

Widget adminAccentFab(
  BuildContext context, {
  required VoidCallback onPressed,
  required IconData icon,
  required String label,
  Color? color,
}) {
  final c = color ?? _accentStart;
  return _AdminTappable(
    onTap: onPressed,
    borderRadius: BorderRadius.circular(16),
    hoverColor: c.withValues(alpha: 0.15),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [c, c.withValues(alpha: 0.80)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: c.withValues(alpha: 0.40),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ],
      ),
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// adminConfirmDeleteDialog — palette-aware delete confirmation
// ═══════════════════════════════════════════════════════════════════════════════

Future<bool> adminConfirmDeleteDialog(
  BuildContext context, {
  required String title,
  required String content,
}) async {
  final p = _Palette.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFEF4444),
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  content,
                  style: TextStyle(fontSize: 13, color: p.textSecondary),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: adminOutlineBtn(
                        ctx,
                        label: "Cancel",
                        icon: Icons.close_rounded,
                        onTap: () => Navigator.pop(ctx, false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: adminFilledBtn(
                        ctx,
                        label: "Delete",
                        icon: Icons.delete_rounded,
                        onTap: () => Navigator.pop(ctx, true),
                        color: const Color(0xFFEF4444),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ) ??
      false;
}

// ═══════════════════════════════════════════════════════════════════════════════
// adminInputDialog — palette-aware multi-field input dialog
// ═══════════════════════════════════════════════════════════════════════════════

class AdminDialogField {
  final TextEditingController controller;
  final String label, hint;
  final TextInputType keyboardType;

  const AdminDialogField({
    required this.controller,
    required this.label,
    this.hint = "",
    this.keyboardType = TextInputType.text,
  });
}

Future<bool> adminInputDialog(
  BuildContext context, {
  required String title,
  required IconData icon,
  Color? iconColor,
  required List<AdminDialogField> fields,
  required String confirmLabel,
}) async {
  final p = _Palette.of(context);
  final color = iconColor ?? _accentStart;

  return await showDialog<bool>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: color, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Fields
                ...fields.map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          f.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.textCaption,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          decoration: BoxDecoration(
                            color: p.isDark
                                ? const Color(0xFF252535)
                                : const Color(0xFFF5F5F7),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: p.divider),
                          ),
                          child: TextField(
                            controller: f.controller,
                            keyboardType: f.keyboardType,
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              hintText: f.hint,
                              hintStyle: TextStyle(
                                color: p.textCaption,
                                fontSize: 13,
                              ),
                              border: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              enabledBorder: InputBorder.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                // Actions
                Row(
                  children: [
                    Expanded(
                      child: adminOutlineBtn(
                        ctx,
                        label: "Cancel",
                        icon: Icons.close_rounded,
                        onTap: () => Navigator.pop(ctx, false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: adminFilledBtn(
                        ctx,
                        label: confirmLabel,
                        icon: Icons.check_rounded,
                        onTap: () => Navigator.pop(ctx, true),
                        color: color,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ) ??
      false;
}

// ═══════════════════════════════════════════════════════════════════════════════
// _AdminTappable — internal hover + press widget (mirrors HomeScreen _Tappable)
// ═══════════════════════════════════════════════════════════════════════════════

class _AdminTappable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final Color? hoverColor;

  const _AdminTappable({
    required this.child,
    this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    this.hoverColor,
  });

  @override
  State<_AdminTappable> createState() => _AdminTappableState();
}

class _AdminTappableState extends State<_AdminTappable>
    with SingleTickerProviderStateMixin {
  bool _hovered = false;
  late final AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      lowerBound: 0.97,
      upperBound: 1.0,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hoverColor =
        widget.hoverColor ?? _accentStart.withValues(alpha: 0.06);
    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: ScaleTransition(
        scale: _pressCtrl,
        child: GestureDetector(
          onTapDown: (_) => _pressCtrl.reverse(),
          onTapUp: (_) {
            _pressCtrl.forward();
            widget.onTap?.call();
          },
          onTapCancel: () => _pressCtrl.forward(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: _hovered && widget.onTap != null
                  ? hoverColor
                  : Colors.transparent,
              borderRadius: widget.borderRadius,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Private role helpers
// ═══════════════════════════════════════════════════════════════════════════════

Color _roleAccentColor(String role) {
  switch (role.trim().toLowerCase()) {
    case 'coach':
      return const Color(0xFFF59E0B);
    case 'nutritionist':
      return const Color(0xFF10B981);
    default:
      return _accentStart;
  }
}

IconData _roleIconData(String role) {
  switch (role.trim().toLowerCase()) {
    case 'coach':
      return Icons.fitness_center_rounded;
    case 'nutritionist':
      return Icons.restaurant_menu_rounded;
    default:
      return Icons.admin_panel_settings_rounded;
  }
}
