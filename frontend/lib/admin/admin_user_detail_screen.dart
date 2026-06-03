import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/admin_api_service.dart';
import '../../theme/finesse_brand.dart';
import 'admin_ui_shared.dart';

// ─── Accent (matches HomeScreen) ─────────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Palette (identical to HomeScreen) ───────────────────────────────────────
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

// ─── Hover-aware tap widget (identical to HomeScreen) ────────────────────────
class _Tappable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final Color? hoverColor;

  const _Tappable({
    required this.child,
    this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    this.hoverColor,
  });

  @override
  State<_Tappable> createState() => _TappableState();
}

class _TappableState extends State<_Tappable>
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

// ─── Shared card decoration ───────────────────────────────────────────────────
BoxDecoration _cardDeco(BuildContext context) {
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

// ─── Section header (matches HomeScreen _SectionHeader) ──────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color iconColor;

  const _SectionHeader({
    required this.title,
    this.subtitle,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.3,
                      color: p.textCaption,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Filled button (matches HomeScreen _FilledBtn) ────────────────────────────
class _FilledBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool compact;

  const _FilledBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) => _Tappable(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    hoverColor: color.withValues(alpha: 0.15),
    child: Container(
      padding: EdgeInsets.symmetric(
        vertical: compact ? 9 : 11,
        horizontal: compact ? 14 : 16,
      ),
      decoration: BoxDecoration(
        color: color,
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

// ─── Outline button ───────────────────────────────────────────────────────────
class _OutlineBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _OutlineBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => _Tappable(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    hoverColor: color.withValues(alpha: 0.08),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    ),
  );
}

// ─── Styled text field ────────────────────────────────────────────────────────
class _StyledField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool readOnly;
  final TextInputType keyboardType;
  final IconData? prefixIcon;

  const _StyledField({
    required this.controller,
    required this.label,
    this.readOnly = false,
    this.keyboardType = TextInputType.text,
    this.prefixIcon,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: p.iconBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.divider),
      ),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        keyboardType: keyboardType,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: readOnly ? p.textCaption : p.textPrimary,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: p.textCaption,
          ),
          prefixIcon: prefixIcon != null
              ? Icon(prefixIcon, size: 18, color: p.textCaption)
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}

// ─── Stat chip (for data footprint) ──────────────────────────────────────────
class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final bool missing;

  const _StatChip({
    required this.label,
    required this.value,
    this.missing = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final accent = missing ? const Color(0xFFEF4444) : _accentStart;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: missing ? const Color(0xFFEF4444) : p.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: p.textCaption,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Role badge ───────────────────────────────────────────────────────────────
class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    switch (role) {
      case 'admin':
        color = _accentStart;
        icon = Icons.shield_rounded;
        break;
      case 'coach':
        color = const Color(0xFFF59E0B);
        icon = Icons.fitness_center_rounded;
        break;
      case 'nutritionist':
        color = const Color(0xFF10B981);
        icon = Icons.restaurant_menu_rounded;
        break;
      default:
        color = const Color(0xFF06B6D4);
        icon = Icons.person_rounded;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            finesseStaffRoleLabel(role),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// MAIN SCREEN
// ═══════════════════════════════════════════════════════════════════════════════

class AdminUserDetailScreen extends StatefulWidget {
  final String token;
  final int userId;
  final String viewerRole;

  const AdminUserDetailScreen({
    super.key,
    required this.token,
    required this.userId,
    this.viewerRole = 'admin',
  });

  @override
  State<AdminUserDetailScreen> createState() => _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends State<AdminUserDetailScreen> {
  Map<String, dynamic>? _summary;
  Map<String, dynamic>? _userRow;
  String _role = "user";
  bool _loading = true;
  String? _err;

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _goal = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _goal.dispose();
    super.dispose();
  }

  // ── Data ──────────────────────────────────────────────────────────────────
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final r = await AdminApiService.fetchUser(widget.token, widget.userId);
      if (!mounted) return;
      final u = Map<String, dynamic>.from(r["user"] as Map);
      _userRow = u;
      _summary = Map<String, dynamic>.from(r["summary"] as Map? ?? {});
      _name.text = u["name"]?.toString() ?? "";
      _email.text = u["email"]?.toString() ?? "";
      _age.text = u["age"]?.toString() ?? "";
      _height.text = u["height"]?.toString() ?? "";
      _weight.text = u["weight"]?.toString() ?? "";
      _goal.text = u["goal"]?.toString() ?? "";
      _role = (u["role"] ?? u["user_role"] ?? "user").toString().toLowerCase();
      setState(() => _loading = false);
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    try {
      await AdminApiService.patchUser(widget.token, widget.userId, {
        "name": _name.text.trim(),
        "email": _email.text.trim(),
        if (int.tryParse(_age.text.trim()) != null)
          "age": int.parse(_age.text.trim()),
        if (double.tryParse(_height.text.trim()) != null)
          "height": double.parse(_height.text.trim()),
        if (double.tryParse(_weight.text.trim()) != null)
          "weight": double.parse(_weight.text.trim()),
        "goal": _goal.text.trim(),
      });
      if (!mounted) return;
      _showSnack("Profile saved ✓");
      _load();
    } on AdminApiException catch (e) {
      if (mounted) _showSnack(e.message, error: true);
    }
  }

  Future<void> _resetTracking() async {
    final ok = await _confirm(
      title: "Clear tracking data?",
      body:
          "Removes logs, water, steps, progress, calories, AI chat and challenges. "
          "Keeps meal/workout plan rows.",
      destructive: false,
      confirmLabel: "Clear",
    );
    if (ok != true) return;
    try {
      final out = await AdminApiService.resetUserData(
        widget.token,
        widget.userId,
        scopes: const [
          "meal_intake",
          "workout_log",
          "water_tracking",
          "daily_steps",
          "progress",
          "user_calories",
          "ai_chat_history",
          "user_challenges",
        ],
      );
      if (!mounted) return;
      _showSnack("${out["message"]}");
      _load();
    } on AdminApiException catch (e) {
      if (mounted) _showSnack(e.message, error: true);
    }
  }

  Future<void> _resetAll() async {
    final ok = await _confirm(
      title: "Full data reset?",
      body:
          "Deletes tracking AND generated meal/workout plans. "
          "Catalog meals and exercises are not removed.",
      destructive: true,
      confirmLabel: "Reset everything",
    );
    if (ok != true) return;
    try {
      await AdminApiService.resetUserData(
        widget.token,
        widget.userId,
        all: true,
      );
      if (!mounted) return;
      _showSnack("Full reset done ✓");
      _load();
    } on AdminApiException catch (e) {
      if (mounted) _showSnack(e.message, error: true);
    }
  }

  Future<void> _deleteUser() async {
    final ok = await _confirm(
      title: "Delete user permanently?",
      body: "User #${widget.userId} — all related rows will be removed.",
      destructive: true,
      confirmLabel: "Delete",
    );
    if (ok != true || !mounted) return;
    try {
      await AdminApiService.deleteUser(widget.token, widget.userId);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on AdminApiException catch (e) {
      if (mounted) _showSnack(e.message, error: true);
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  void _showSnack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: error
            ? const Color(0xFFEF4444)
            : const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<bool?> _confirm({
    required String title,
    required String body,
    required bool destructive,
    required String confirmLabel,
  }) {
    final p = _Palette.of(context);
    final dangerColor = const Color(0xFFEF4444);
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: p.textPrimary,
            fontSize: 16,
          ),
        ),
        content: Text(
          body,
          style: TextStyle(fontSize: 13, height: 1.4, color: p.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              "Cancel",
              style: TextStyle(
                color: p.textCaption,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _Tappable(
            onTap: () => Navigator.pop(ctx, true),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: destructive ? dangerColor : _accentStart,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                confirmLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final isAdmin = widget.viewerRole.trim().toLowerCase() == 'admin';

    return Scaffold(
      backgroundColor: p.scaffold,
      body: Column(
        children: [
          // ── Top bar ──────────────────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              color: p.appBar,
              border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    _Tappable(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: p.iconBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 16,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "User #${widget.userId}",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: p.textPrimary,
                              letterSpacing: -0.4,
                            ),
                          ),
                          Text(
                            "Admin · User Detail",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: p.textCaption,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _Tappable(
                      onTap: _load,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: p.iconBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Body ──────────────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? _buildLoading(p)
                : _err != null
                ? _buildError(p)
                : _buildContent(p, isAdmin),
          ),
        ],
      ),
    );
  }

  // ── Loading ───────────────────────────────────────────────────────────────
  Widget _buildLoading(_Palette p) => Center(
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
          "Loading user data…",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: p.textSecondary,
          ),
        ),
      ],
    ),
  );

  // ── Error ─────────────────────────────────────────────────────────────────
  Widget _buildError(_Palette p) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: p.iconBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              Icons.cloud_off_rounded,
              color: p.textCaption,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _err!,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 20),
          _FilledBtn(
            label: "Retry",
            icon: Icons.refresh_rounded,
            color: _accentStart,
            onTap: _load,
          ),
        ],
      ),
    ),
  );

  // ── Main content ──────────────────────────────────────────────────────────
  Widget _buildContent(_Palette p, bool isAdmin) {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : "?";
    final gender = _userRow?["gender"]?.toString();
    final roleId = _userRow?["role_id"];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        // ── Hero card ──────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _cardDeco(context),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_accentStart, _accentEnd],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: _accentStart.withValues(alpha: 0.30),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 26,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? "—" : name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: p.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Email row
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            email.isEmpty ? "—" : email,
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (email.isNotEmpty)
                          _Tappable(
                            onTap: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              await Clipboard.setData(
                                ClipboardData(text: email),
                              );
                              if (!mounted) return;
                              messenger.showSnackBar(
                                SnackBar(
                                  content: const Text("Email copied"),
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: const Color(0xFF10B981),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  margin: const EdgeInsets.all(16),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.copy_rounded,
                                size: 16,
                                color: _accentStart,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Badges
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _RoleBadge(role: _role),
                        if (roleId != null)
                          _BadgeChip(
                            label: "role_id ${roleId.toString()}",
                            color: p.textCaption,
                          ),
                        if (gender != null && gender.isNotEmpty)
                          _BadgeChip(
                            label: gender,
                            color: const Color(0xFF06B6D4),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Data footprint ─────────────────────────────────────────────────
        if (_summary != null && _summary!.isNotEmpty) ...[
          _SectionHeader(
            title: "Data footprint",
            subtitle: "Row counts for this user across app tables",
            icon: Icons.pie_chart_outline_rounded,
            iconColor: const Color(0xFF8B5CF6),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: _cardDeco(context),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _summary!.entries.map((e) {
                final raw = e.value;
                final missing = raw == null;
                final val = raw == null ? "—" : raw.toString();
                return _StatChip(
                  label: prettyTableLabel(e.key),
                  value: val,
                  missing: missing,
                );
              }).toList(),
            ),
          ),
        ],

        // ── Access / role ──────────────────────────────────────────────────
        if (isAdmin) ...[
          _SectionHeader(
            title: "Access",
            subtitle:
                "Maps to the role table · cannot demote your own admin here",
            icon: Icons.lock_outline_rounded,
            iconColor: _accentStart,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: _cardDeco(context),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _accentStart.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.manage_accounts_rounded,
                    size: 18,
                    color: _accentStart,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "App role",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.iconBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.divider),
                  ),
                  child: DropdownButton<String>(
                    value:
                        const {
                          "admin",
                          "user",
                          "coach",
                          "nutritionist",
                        }.contains(_role)
                        ? _role
                        : "user",
                    underline: const SizedBox.shrink(),
                    isDense: true,
                    dropdownColor: p.card,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                    items: const [
                      DropdownMenuItem(value: "user", child: Text("user")),
                      DropdownMenuItem(value: "coach", child: Text("coach")),
                      DropdownMenuItem(
                        value: "nutritionist",
                        child: Text("nutritionist"),
                      ),
                      DropdownMenuItem(value: "admin", child: Text("admin")),
                    ],
                    onChanged: (v) async {
                      if (v == null || v == _role) return;
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await AdminApiService.setUserRole(
                          widget.token,
                          widget.userId,
                          v,
                        );
                        if (!mounted) return;
                        setState(() => _role = v);
                        _showSnack("Role set to $v ✓");
                        _load();
                      } on AdminApiException catch (e) {
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(content: Text(e.message)),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],

        // ── Profile ────────────────────────────────────────────────────────
        _SectionHeader(
          title: "Profile",
          subtitle: isAdmin
              ? "Saved to users row · invalid numbers are skipped on save"
              : "Read-only for coaches & nutritionists",
          icon: Icons.badge_outlined,
          iconColor: const Color(0xFF06B6D4),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDeco(context),
          child: Column(
            children: [
              _StyledField(
                controller: _name,
                label: "Name",
                readOnly: !isAdmin,
                prefixIcon: Icons.person_outline_rounded,
              ),
              _StyledField(
                controller: _email,
                label: "Email",
                readOnly: !isAdmin,
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              Row(
                children: [
                  Expanded(
                    child: _StyledField(
                      controller: _age,
                      label: "Age",
                      readOnly: !isAdmin,
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.cake_outlined,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StyledField(
                      controller: _height,
                      label: "Height (cm)",
                      readOnly: !isAdmin,
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.height_rounded,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: _StyledField(
                      controller: _weight,
                      label: "Weight (kg)",
                      readOnly: !isAdmin,
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.monitor_weight_outlined,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StyledField(
                      controller: _goal,
                      label: "Goal key",
                      readOnly: !isAdmin,
                      prefixIcon: Icons.flag_outlined,
                    ),
                  ),
                ],
              ),
              if (isAdmin) ...[
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: _FilledBtn(
                    label: "Save profile",
                    icon: Icons.save_outlined,
                    color: _accentStart,
                    onTap: _saveProfile,
                  ),
                ),
              ],
            ],
          ),
        ),

        // ── Data maintenance ───────────────────────────────────────────────
        if (isAdmin) ...[
          _SectionHeader(
            title: "Data maintenance",
            subtitle:
                "Clears logs and generated plans — confirm dialogs list scopes",
            icon: Icons.healing_outlined,
            iconColor: const Color(0xFFF59E0B),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _cardDeco(context),
            child: Column(
              children: [
                _OutlineBtn(
                  label: "Clear logs & tracking",
                  icon: Icons.cleaning_services_outlined,
                  color: const Color(0xFFF59E0B),
                  onTap: _resetTracking,
                ),
                const SizedBox(height: 10),
                _OutlineBtn(
                  label: "Full reset (+ meal/workout plans)",
                  icon: Icons.warning_amber_rounded,
                  color: const Color(0xFFF97316),
                  onTap: _resetAll,
                ),
              ],
            ),
          ),

          // ── Danger zone ────────────────────────────────────────────────
          _SectionHeader(
            title: "Danger zone",
            subtitle: "Permanent delete cascades all related rows",
            icon: Icons.warning_rounded,
            iconColor: const Color(0xFFEF4444),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(
                0xFFEF4444,
              ).withValues(alpha: p.isDark ? 0.08 : 0.04),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFFEF4444).withValues(alpha: 0.30),
              ),
            ),
            child: _OutlineBtn(
              label: "Delete user permanently",
              icon: Icons.delete_forever_outlined,
              color: const Color(0xFFEF4444),
              onTap: _deleteUser,
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Small badge chip ─────────────────────────────────────────────────────────
class _BadgeChip extends StatelessWidget {
  final String label;
  final Color color;
  const _BadgeChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: 0.22)),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
    ),
  );
}
