import 'package:flutter/material.dart';

import '../../services/admin_api_service.dart';
import '../../theme/finesse_brand.dart';
import '../../widgets/finesse_screen_chrome.dart';
import 'admin_ui_shared.dart';
import 'admin_user_detail_screen.dart';
import 'staff_support_inbox_screen.dart';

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

// ─── Section header (mirrors HomeScreen's _SectionHeader) ────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _SectionHeader({
    required this.title,
    required this.icon,
    required this.iconColor,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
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
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: p.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null)
              _Tappable(
                onTap: onAction,
                borderRadius: BorderRadius.circular(8),
                hoverColor: iconColor.withValues(alpha: 0.08),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Text(
                    actionLabel!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: iconColor,
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 35),
            child: Text(
              subtitle!,
              style: TextStyle(
                fontSize: 11,
                height: 1.35,
                color: p.textCaption,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Filled button ────────────────────────────────────────────────────────────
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
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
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

// ─── Loading / Error views ────────────────────────────────────────────────────
class _LoadingView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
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
            "Loading…",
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
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(
          0xFFEF4444,
        ).withValues(alpha: p.isDark ? 0.12 : 0.07),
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
}

// ═══════════════════════════════════════════════════════════════════════════════
// ADMIN SHELL SCREEN
// ═══════════════════════════════════════════════════════════════════════════════

/// Staff hub: [viewerRole] `admin` = overview + members + full catalog;
/// `coach` = members + exercises; `nutritionist` = members + meals & food cats.
class AdminShellScreen extends StatefulWidget {
  final String token;
  final String viewerRole;

  const AdminShellScreen({
    super.key,
    required this.token,
    this.viewerRole = 'admin',
  });

  @override
  State<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends State<AdminShellScreen> {
  int _index = 0;

  String get _vr => widget.viewerRole.trim().toLowerCase();
  bool get _isAdmin => _vr == 'admin';
  bool get _isCoach => _vr == 'coach';

  // ── role label + accent ───────────────────────────────────────────────────
  String get _roleLabel {
    if (_isAdmin) return "Admin Panel";
    if (_isCoach) return "Coach Hub";
    return "Nutrition Hub";
  }

  Color get _roleAccent {
    if (_isAdmin) return _accentStart;
    if (_isCoach) return const Color(0xFFF59E0B);
    return const Color(0xFF10B981);
  }

  IconData get _roleIcon {
    if (_isAdmin) return Icons.admin_panel_settings_rounded;
    if (_isCoach) return Icons.fitness_center_rounded;
    return Icons.restaurant_menu_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);

    final stackChildren = _isAdmin
        ? <Widget>[
            _OverviewPane(token: widget.token),
            _MembersPane(token: widget.token, viewerRole: _vr),
            _LibraryPane(token: widget.token),
          ]
        : _isCoach
        ? <Widget>[
            _MembersPane(token: widget.token, viewerRole: _vr),
            _CoachCatalogPane(token: widget.token),
          ]
        : <Widget>[
            _MembersPane(token: widget.token, viewerRole: _vr),
            _NutritionCatalogPane(token: widget.token),
          ];

    final navItems = _isAdmin
        ? [
            _NavItem(
              Icons.insights_rounded,
              Icons.insights_outlined,
              "Overview",
            ),
            _NavItem(
              Icons.people_rounded,
              Icons.people_outline_rounded,
              "Members",
            ),
            _NavItem(
              Icons.inventory_2_rounded,
              Icons.inventory_2_outlined,
              "Catalog",
            ),
          ]
        : _isCoach
        ? [
            _NavItem(
              Icons.people_rounded,
              Icons.people_outline_rounded,
              "Members",
            ),
            _NavItem(
              Icons.fitness_center_rounded,
              Icons.fitness_center_outlined,
              "Training",
            ),
          ]
        : [
            _NavItem(
              Icons.people_rounded,
              Icons.people_outline_rounded,
              "Members",
            ),
            _NavItem(
              Icons.restaurant_menu_rounded,
              Icons.restaurant_menu_outlined,
              "Nutrition",
            ),
          ];

    return Scaffold(
      backgroundColor: p.scaffold,
      // ── Top app bar ──────────────────────────────────────────────────────
      appBar: PreferredSize(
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
                        colors: [
                          _roleAccent,
                          _roleAccent.withValues(alpha: 0.75),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: _roleAccent.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(_roleIcon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _roleLabel,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: p.textPrimary,
                          ),
                        ),
                        Text(
                          finesseStaffRoleLabel(_vr),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: p.textCaption,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Support inbox button
                  _Tappable(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StaffSupportInboxScreen(
                          token: widget.token,
                          viewerRole: _vr,
                        ),
                      ),
                    ),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFF06B6D4).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(
                            0xFF06B6D4,
                          ).withValues(alpha: 0.30),
                        ),
                      ),
                      child: const Icon(
                        Icons.support_agent_rounded,
                        color: Color(0xFF06B6D4),
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Back button
                  _Tappable(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.iconBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: p.textSecondary,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: IndexedStack(
        index: _index.clamp(0, stackChildren.length - 1),
        children: stackChildren,
      ),
      // ── Bottom nav ───────────────────────────────────────────────────────
      bottomNavigationBar: _AdminBottomNav(
        palette: p,
        items: navItems,
        selectedIndex: _index.clamp(0, navItems.length - 1),
        accentColor: _roleAccent,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

// ─── Bottom nav ───────────────────────────────────────────────────────────────
class _NavItem {
  final IconData selectedIcon, icon;
  final String label;
  const _NavItem(this.selectedIcon, this.icon, this.label);
}

class _AdminBottomNav extends StatelessWidget {
  final _Palette palette;
  final List<_NavItem> items;
  final int selectedIndex;
  final Color accentColor;
  final void Function(int) onTap;

  const _AdminBottomNav({
    required this.palette,
    required this.items,
    required this.selectedIndex,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(top: BorderSide(color: p.divider, width: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(items.length, (i) {
            final item = items[i];
            final sel = selectedIndex == i;
            return Expanded(
              child: _Tappable(
                onTap: () => onTap(i),
                borderRadius: BorderRadius.circular(0),
                hoverColor: accentColor.withValues(alpha: 0.05),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: sel
                              ? accentColor.withValues(alpha: 0.12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          sel ? item.selectedIcon : item.icon,
                          size: 22,
                          color: sel ? accentColor : p.textCaption,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: sel ? accentColor : p.textCaption,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// PANE WRAPPER — shared chrome for each pane's inner scroll view
// ═══════════════════════════════════════════════════════════════════════════════

class _PaneHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final List<Widget>? actions;

  const _PaneHeader({
    required this.title,
    required this.icon,
    required this.iconColor,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 14),
      decoration: BoxDecoration(
        color: p.scaffold,
        border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: p.textPrimary,
              ),
            ),
          ),
          if (actions != null) ...actions!,
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// OVERVIEW PANE
// ═══════════════════════════════════════════════════════════════════════════════

class _OverviewPane extends StatefulWidget {
  final String token;
  const _OverviewPane({required this.token});

  @override
  State<_OverviewPane> createState() => _OverviewPaneState();
}

class _OverviewPaneState extends State<_OverviewPane> {
  Map<String, dynamic>? _stats;
  String? _err;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final s = await AdminApiService.fetchStats(widget.token);
      if (!mounted) return;
      setState(() {
        _stats = s;
        _loading = false;
      });
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Column(
      children: [
        _PaneHeader(
          title: 'Overview',
          icon: Icons.insights_rounded,
          iconColor: _accentStart,
          actions: [
            _Tappable(
              onTap: _load,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.refresh_rounded,
                  color: p.textSecondary,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: RefreshIndicator(
            color: _accentStart,
            onRefresh: _load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      if (_err != null) ...[
                        _ErrorBanner(message: _err!),
                        const SizedBox(height: 16),
                      ],
                      if (_loading)
                        _LoadingView()
                      else if (_stats != null) ...[
                        _SectionHeader(
                          title: "Key metrics",
                          icon: Icons.speed_rounded,
                          iconColor: _accentStart,
                          subtitle:
                              "Totals from the live database · last 7 days for activity rows",
                        ),
                        const SizedBox(height: 14),
                        _KpiGrid(stats: _stats!),
                        const SizedBox(height: 22),
                        _SectionHeader(
                          title: "Table inventory",
                          icon: Icons.table_chart_rounded,
                          iconColor: const Color(0xFF6366F1),
                          subtitle:
                              "Row counts per table · em dash (—) if missing",
                        ),
                        const SizedBox(height: 12),
                        _TableCountCard(tableCounts: _stats!["tableCounts"]),
                      ],
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─── KPI grid ─────────────────────────────────────────────────────────────────
class _KpiGrid extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _KpiGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _KpiData(
        icon: Icons.people_alt_rounded,
        value: "${stats["users"]}",
        title: "Registered users",
        hint: "All accounts",
        accent: _accentStart,
      ),
      _KpiData(
        icon: Icons.verified_user_rounded,
        value: "${stats["admins"]}",
        title: "Admin seats",
        hint: "Admin-role accounts",
        accent: const Color(0xFF6366F1),
      ),
      _KpiData(
        icon: Icons.restaurant_menu_rounded,
        value: "${stats["mealIntakeRowsLast7Days"]}",
        title: "Meal logs",
        hint: "Last 7 days",
        accent: const Color(0xFFEA580C),
      ),
      _KpiData(
        icon: Icons.directions_walk_rounded,
        value: "${stats["dailyStepsRowsLast7Days"]}",
        title: "Steps rows",
        hint: "Last 7 days",
        accent: const Color(0xFF22C55E),
      ),
    ];

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final cols = constraints.maxWidth >= 440 ? 2 : 2;
        const gap = 12.0;
        final w = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: tiles
              .map(
                (t) => SizedBox(
                  width: w,
                  child: _KpiCard(data: t),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _KpiData {
  final IconData icon;
  final String value, title, hint;
  final Color accent;
  const _KpiData({
    required this.icon,
    required this.value,
    required this.title,
    required this.hint,
    required this.accent,
  });
}

class _KpiCard extends StatelessWidget {
  final _KpiData data;
  const _KpiCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: data.accent.withValues(alpha: 0.22)),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: data.accent.withValues(alpha: 0.09),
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
              color: data.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(data.icon, size: 18, color: data.accent),
          ),
          const SizedBox(height: 12),
          Text(
            data.value,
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
            data.title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(data.hint, style: TextStyle(fontSize: 11, color: p.textCaption)),
        ],
      ),
    );
  }
}

// ─── Table count card ─────────────────────────────────────────────────────────
class _TableCountCard extends StatefulWidget {
  final dynamic tableCounts;
  const _TableCountCard({required this.tableCounts});

  @override
  State<_TableCountCard> createState() => _TableCountCardState();
}

class _TableCountCardState extends State<_TableCountCard> {
  bool _expanded = false;

  List<MapEntry<dynamic, dynamic>> get _entries {
    if (widget.tableCounts is! Map) return [];
    final e = (widget.tableCounts as Map).entries.toList()
      ..sort((a, b) => a.key.toString().compareTo(b.key.toString()));
    return e;
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final entries = _entries;

    return Container(
      decoration: _cardDeco(context),
      child: Column(
        children: [
          _Tappable(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.table_rows_rounded,
                      size: 16,
                      color: Color(0xFF6366F1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "${entries.length} tables",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: p.textCaption,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            child: _expanded
                ? Column(
                    children: [
                      Divider(height: 1, color: p.divider),
                      ...entries.map((e) {
                        final key = e.key.toString();
                        final v = e.value;
                        final s = v == null ? "—" : v.toString();
                        final isMissing = v == null;
                        return _Tappable(
                          borderRadius: BorderRadius.circular(0),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        prettyTableLabel(key),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: p.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        key,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: p.textCaption,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isMissing
                                        ? const Color(
                                            0xFFEF4444,
                                          ).withValues(alpha: 0.12)
                                        : _accentStart.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    s,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: isMissing
                                          ? const Color(0xFFEF4444)
                                          : p.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// MEMBERS PANE
// ═══════════════════════════════════════════════════════════════════════════════

class _MembersPane extends StatefulWidget {
  final String token;
  final String viewerRole;
  const _MembersPane({required this.token, this.viewerRole = 'admin'});

  @override
  State<_MembersPane> createState() => _MembersPaneState();
}

class _MembersPaneState extends State<_MembersPane> {
  List<dynamic> _users = [];
  bool _loading = true;
  String? _err;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final u = await AdminApiService.fetchUsers(widget.token, limit: 100);
      if (!mounted) return;
      setState(() {
        _users = (u["users"] as List?) ?? [];
        _loading = false;
      });
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final q = _search.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _users
        : _users.where((u) {
            final row = Map<String, dynamic>.from(u as Map);
            final blob = [
              row["name"],
              row["email"],
              row["goal"],
              "${row["user_id"]}",
              row["role"],
            ].whereType<String>().join(" ").toLowerCase();
            return blob.contains(q);
          }).toList();

    return Column(
      children: [
        _PaneHeader(
          title: 'Members',
          icon: Icons.people_rounded,
          iconColor: const Color(0xFF6366F1),
          actions: [
            _Tappable(
              onTap: _load,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.refresh_rounded,
                  color: p.textSecondary,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: _loading
              ? _LoadingView()
              : Column(
                  children: [
                    // Search bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_err != null) ...[
                            _ErrorBanner(message: _err!),
                            const SizedBox(height: 12),
                          ],
                          _SectionHeader(
                            title: "Directory",
                            icon: Icons.manage_search_rounded,
                            iconColor: const Color(0xFF6366F1),
                            subtitle:
                                "Search by name, email, id, goal, or role · tap a row for full profile",
                          ),
                          const SizedBox(height: 12),
                          // Search field styled to match palette
                          Container(
                            decoration: BoxDecoration(
                              color: p.card,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: p.divider),
                              boxShadow: p.isDark
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.04,
                                        ),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                            ),
                            child: TextField(
                              controller: _search,
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 14,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                  horizontal: 16,
                                ),
                                hintText: "Search members…",
                                hintStyle: TextStyle(
                                  color: p.textCaption,
                                  fontSize: 14,
                                ),
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  color: p.textCaption,
                                  size: 20,
                                ),
                                suffixIcon: q.isEmpty
                                    ? null
                                    : _Tappable(
                                        onTap: _search.clear,
                                        borderRadius: BorderRadius.circular(8),
                                        child: Icon(
                                          Icons.close_rounded,
                                          color: p.textCaption,
                                          size: 18,
                                        ),
                                      ),
                                border: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                enabledBorder: InputBorder.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "${filtered.length} of ${_users.length} members",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: p.textCaption,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                    // List
                    Expanded(
                      child: RefreshIndicator(
                        color: _accentStart,
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          itemCount: filtered.length,
                          itemBuilder: (ctx, i) {
                            final row = Map<String, dynamic>.from(
                              filtered[i] as Map,
                            );
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _MemberTile(
                                row: row,
                                token: widget.token,
                                viewerRole: widget.viewerRole,
                                onRefresh: _load,
                              ),
                            );
                          },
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

// ─── Member tile ──────────────────────────────────────────────────────────────
class _MemberTile extends StatelessWidget {
  final Map<String, dynamic> row;
  final String token, viewerRole;
  final VoidCallback onRefresh;

  const _MemberTile({
    required this.row,
    required this.token,
    required this.viewerRole,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final id = (row["user_id"] as num?)?.toInt() ?? 0;
    final name = row["name"]?.toString() ?? "?";
    final email = row["email"]?.toString() ?? "";
    final role = (row["role"]?.toString() ?? "user").toLowerCase();
    final isAdmin = role == "admin";
    final isStaff = isAdmin || role == "coach" || role == "nutritionist";
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : "?";

    Color roleAccentColor = p.textCaption;
    Color roleBgColor = p.iconBg;
    IconData roleIcon = Icons.person_rounded;
    if (isAdmin) {
      roleAccentColor = _accentStart;
      roleBgColor = _accentStart.withValues(alpha: 0.12);
      roleIcon = Icons.shield_rounded;
    } else if (role == "coach") {
      roleAccentColor = const Color(0xFFF59E0B);
      roleBgColor = const Color(0xFFF59E0B).withValues(alpha: 0.12);
      roleIcon = Icons.fitness_center_rounded;
    } else if (role == "nutritionist") {
      roleAccentColor = const Color(0xFF10B981);
      roleBgColor = const Color(0xFF10B981).withValues(alpha: 0.12);
      roleIcon = Icons.restaurant_menu_rounded;
    }

    return _Tappable(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AdminUserDetailScreen(
              token: token,
              userId: id,
              viewerRole: viewerRole,
            ),
          ),
        );
        onRefresh();
      },
      borderRadius: BorderRadius.circular(18),
      hoverColor: _accentStart.withValues(alpha: 0.04),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.divider, width: 0.5),
          boxShadow: p.isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: _accentStart.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: _accentStart,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: p.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      // ID badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: p.iconBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          "ID $id",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: p.textCaption,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Role badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: roleBgColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(roleIcon, size: 11, color: roleAccentColor),
                            const SizedBox(width: 4),
                            Text(
                              finesseStaffRoleLabel(role),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: roleAccentColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: p.textCaption, size: 20),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// LIBRARY PANE (admin full catalog)
// ═══════════════════════════════════════════════════════════════════════════════

class _LibraryPane extends StatefulWidget {
  final String token;
  const _LibraryPane({required this.token});

  @override
  State<_LibraryPane> createState() => _LibraryPaneState();
}

class _LibraryPaneState extends State<_LibraryPane>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Column(
      children: [
        // Pane header with tabs
        Container(
          decoration: BoxDecoration(
            color: p.appBar,
            border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
          ),
          child: Column(
            children: [
              _PaneHeader(
                title: 'Content Library',
                icon: Icons.inventory_2_rounded,
                iconColor: _accentStart,
              ),
              TabBar(
                controller: _tab,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
                labelColor: _accentStart,
                unselectedLabelColor: p.isDark
                    ? const Color(0x66FFFFFF)
                    : const Color(0x66000000),
                indicatorColor: _accentStart,
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.label,
                splashBorderRadius: BorderRadius.circular(10),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                tabs: const [
                  Tab(text: "Meals"),
                  Tab(text: "Exercises"),
                  Tab(text: "Challenges"),
                  Tab(text: "Food cats"),
                  Tab(text: "Assign"),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: [
              _MealsListTab(token: widget.token),
              _ExercisesListTab(token: widget.token),
              _ChallengesListTab(token: widget.token),
              _FoodCatTab(token: widget.token),
              _AssignTab(token: widget.token),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// COACH CATALOG PANE
// ═══════════════════════════════════════════════════════════════════════════════

class _CoachCatalogPane extends StatelessWidget {
  final String token;
  const _CoachCatalogPane({required this.token});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _PaneHeader(
          title: 'Exercises',
          icon: Icons.fitness_center_rounded,
          iconColor: const Color(0xFFF59E0B),
        ),
        Expanded(child: _ExercisesListTab(token: token)),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// NUTRITION CATALOG PANE
// ═══════════════════════════════════════════════════════════════════════════════

class _NutritionCatalogPane extends StatefulWidget {
  final String token;
  const _NutritionCatalogPane({required this.token});

  @override
  State<_NutritionCatalogPane> createState() => _NutritionCatalogPaneState();
}

class _NutritionCatalogPaneState extends State<_NutritionCatalogPane>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: p.appBar,
            border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
          ),
          child: Column(
            children: [
              _PaneHeader(
                title: 'Nutrition Library',
                icon: Icons.restaurant_menu_rounded,
                iconColor: const Color(0xFF10B981),
              ),
              TabBar(
                controller: _tab,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
                labelColor: const Color(0xFF10B981),
                unselectedLabelColor: p.isDark
                    ? const Color(0x66FFFFFF)
                    : const Color(0x66000000),
                indicatorColor: const Color(0xFF10B981),
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.label,
                tabs: const [
                  Tab(text: 'Meals'),
                  Tab(text: 'Food cats'),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: [
              _MealsListTab(token: widget.token),
              _FoodCatTab(token: widget.token),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SHARED: catalog list template
// ═══════════════════════════════════════════════════════════════════════════════

/// Generic list item for catalog tabs — consistent card style.
class _CatalogTile extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onDelete;

  const _CatalogTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.divider, width: 0.5),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: p.textCaption),
                ),
              ],
            ),
          ),
          _Tappable(
            onTap: onDelete,
            borderRadius: BorderRadius.circular(8),
            hoverColor: const Color(0xFFEF4444).withValues(alpha: 0.08),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: Color(0xFFEF4444),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── FAB styled to match accent ───────────────────────────────────────────────
Widget _accentFab({
  required BuildContext context,
  required VoidCallback onPressed,
  required IconData icon,
  required String label,
  Color color = _accentStart,
}) {
  return _Tappable(
    onTap: onPressed,
    borderRadius: BorderRadius.circular(16),
    hoverColor: color.withValues(alpha: 0.15),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withValues(alpha: 0.80)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.40),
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

// ─── Confirm delete dialog ────────────────────────────────────────────────────
Future<bool> _confirmDelete(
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
            borderRadius: BorderRadius.circular(20),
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
                      child: _OutlineBtn(
                        label: "Cancel",
                        icon: Icons.close_rounded,
                        color: p.isDark
                            ? const Color(0x99FFFFFF)
                            : const Color(0x99000000),
                        onTap: () => Navigator.pop(ctx, false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FilledBtn(
                        label: "Delete",
                        icon: Icons.delete_rounded,
                        color: const Color(0xFFEF4444),
                        onTap: () => Navigator.pop(ctx, true),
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
// MEALS LIST TAB
// ═══════════════════════════════════════════════════════════════════════════════

class _MealsListTab extends StatefulWidget {
  final String token;
  const _MealsListTab({required this.token});

  @override
  State<_MealsListTab> createState() => _MealsListTabState();
}

class _MealsListTabState extends State<_MealsListTab> {
  List<dynamic> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await AdminApiService.fetchMeals(widget.token);
      if (!mounted) return;
      setState(() {
        _rows = (r["meals"] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final nameCtrl = TextEditingController();
    final calCtrl = TextEditingController(text: "300");
    final p = _Palette.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _InputDialog(
        palette: p,
        title: "New meal",
        icon: Icons.restaurant_menu_rounded,
        iconColor: const Color(0xFFEA580C),
        fields: [
          _DialogField(
            controller: nameCtrl,
            label: "Name",
            hint: "e.g. Grilled chicken",
          ),
          _DialogField(
            controller: calCtrl,
            label: "Calories",
            hint: "kcal",
            keyboardType: TextInputType.number,
          ),
        ],
        confirmLabel: "Create",
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AdminApiService.createMeal(widget.token, {
        "name": nameCtrl.text.trim(),
        "calories": int.tryParse(calCtrl.text) ?? 0,
      });
      _load();
    } on AdminApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _LoadingView();
    return Stack(
      children: [
        RefreshIndicator(
          color: _accentStart,
          onRefresh: _load,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: _rows.length,
            itemBuilder: (_, i) {
              final m = Map<String, dynamic>.from(_rows[i] as Map);
              final id = (m["meal_id"] as num?)?.toInt() ?? 0;
              final name = m["name"]?.toString() ?? "?";
              final cal = m["calories"]?.toString() ?? "0";
              return _CatalogTile(
                title: name,
                subtitle: "id $id · $cal kcal",
                icon: Icons.lunch_dining_rounded,
                accent: const Color(0xFFEA580C),
                onDelete: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final c = await _confirmDelete(
                    context,
                    title: "Delete meal?",
                    content: name,
                  );
                  if (c) {
                    try {
                      await AdminApiService.deleteMeal(widget.token, id);
                      _load();
                    } on AdminApiException catch (e) {
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
              );
            },
          ),
        ),
        Positioned(
          bottom: 20,
          right: 16,
          child: _accentFab(
            context: context,
            onPressed: _add,
            icon: Icons.add_rounded,
            label: "Add meal",
            color: const Color(0xFFEA580C),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// EXERCISES LIST TAB
// ═══════════════════════════════════════════════════════════════════════════════

class _ExercisesListTab extends StatefulWidget {
  final String token;
  const _ExercisesListTab({required this.token});

  @override
  State<_ExercisesListTab> createState() => _ExercisesListTabState();
}

class _ExercisesListTabState extends State<_ExercisesListTab> {
  List<dynamic> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await AdminApiService.fetchExercises(widget.token);
      if (!mounted) return;
      setState(() {
        _rows = (r["exercises"] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final nameCtrl = TextEditingController();
    final p = _Palette.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _InputDialog(
        palette: p,
        title: "New exercise",
        icon: Icons.fitness_center_rounded,
        iconColor: const Color(0xFFF59E0B),
        fields: [
          _DialogField(
            controller: nameCtrl,
            label: "Exercise name",
            hint: "e.g. Romanian deadlift",
          ),
        ],
        confirmLabel: "Create",
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AdminApiService.createExercise(widget.token, {
        "name": nameCtrl.text.trim(),
      });
      _load();
    } on AdminApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _LoadingView();
    return Stack(
      children: [
        RefreshIndicator(
          color: _accentStart,
          onRefresh: _load,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: _rows.length,
            itemBuilder: (_, i) {
              final m = Map<String, dynamic>.from(_rows[i] as Map);
              final id = (m["exercise_id"] as num?)?.toInt() ?? 0;
              final name =
                  m["name"]?.toString() ??
                  m["exercise_name"]?.toString() ??
                  "?";
              return _CatalogTile(
                title: name,
                subtitle: "id $id",
                icon: Icons.fitness_center_rounded,
                accent: const Color(0xFFF59E0B),
                onDelete: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final c = await _confirmDelete(
                    context,
                    title: "Delete exercise?",
                    content: name,
                  );
                  if (c) {
                    try {
                      await AdminApiService.deleteExercise(widget.token, id);
                      _load();
                    } on AdminApiException catch (e) {
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
              );
            },
          ),
        ),
        Positioned(
          bottom: 20,
          right: 16,
          child: _accentFab(
            context: context,
            onPressed: _add,
            icon: Icons.add_rounded,
            label: "Add exercise",
            color: const Color(0xFFF59E0B),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// CHALLENGES LIST TAB
// ═══════════════════════════════════════════════════════════════════════════════

class _ChallengesListTab extends StatefulWidget {
  final String token;
  const _ChallengesListTab({required this.token});

  @override
  State<_ChallengesListTab> createState() => _ChallengesListTabState();
}

class _ChallengesListTabState extends State<_ChallengesListTab> {
  List<dynamic> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await AdminApiService.fetchChallenges(widget.token);
      if (!mounted) return;
      setState(() {
        _rows = (r["challenges"] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final tCtrl = TextEditingController();
    final dCtrl = TextEditingController(text: "30");
    final p = _Palette.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _InputDialog(
        palette: p,
        title: "New challenge",
        icon: Icons.emoji_events_rounded,
        iconColor: const Color(0xFFEAB308),
        fields: [
          _DialogField(
            controller: tCtrl,
            label: "Title",
            hint: "e.g. 30-day streak",
          ),
          _DialogField(
            controller: dCtrl,
            label: "Duration (days)",
            hint: "30",
            keyboardType: TextInputType.number,
          ),
        ],
        confirmLabel: "Create",
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AdminApiService.createChallenge(widget.token, {
        "title": tCtrl.text.trim(),
        "duration_days": int.tryParse(dCtrl.text) ?? 30,
      });
      _load();
    } on AdminApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _LoadingView();
    return Stack(
      children: [
        RefreshIndicator(
          color: _accentStart,
          onRefresh: _load,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: _rows.length,
            itemBuilder: (_, i) {
              final m = Map<String, dynamic>.from(_rows[i] as Map);
              final id = (m["challenge_id"] as num?)?.toInt() ?? 0;
              final title = m["title"]?.toString() ?? "?";
              return _CatalogTile(
                title: title,
                subtitle: "id $id",
                icon: Icons.emoji_events_rounded,
                accent: const Color(0xFFEAB308),
                onDelete: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final c = await _confirmDelete(
                    context,
                    title: "Delete challenge?",
                    content: title,
                  );
                  if (c) {
                    try {
                      await AdminApiService.deleteChallenge(widget.token, id);
                      _load();
                    } on AdminApiException catch (e) {
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
              );
            },
          ),
        ),
        Positioned(
          bottom: 20,
          right: 16,
          child: _accentFab(
            context: context,
            onPressed: _add,
            icon: Icons.add_rounded,
            label: "Add challenge",
            color: const Color(0xFFEAB308),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// FOOD CATEGORIES TAB
// ═══════════════════════════════════════════════════════════════════════════════

class _FoodCatTab extends StatefulWidget {
  final String token;
  const _FoodCatTab({required this.token});

  @override
  State<_FoodCatTab> createState() => _FoodCatTabState();
}

class _FoodCatTabState extends State<_FoodCatTab> {
  List<dynamic> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await AdminApiService.fetchFoodCategories(widget.token);
      if (!mounted) return;
      setState(() {
        _rows = (r["categories"] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final c = TextEditingController();
    final p = _Palette.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _InputDialog(
        palette: p,
        title: "New food category",
        icon: Icons.category_rounded,
        iconColor: const Color(0xFF10B981),
        fields: [
          _DialogField(
            controller: c,
            label: "Category name",
            hint: "e.g. Dairy",
          ),
        ],
        confirmLabel: "Create",
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AdminApiService.createFoodCategory(widget.token, c.text.trim());
      _load();
    } on AdminApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return _LoadingView();
    return Stack(
      children: [
        RefreshIndicator(
          color: _accentStart,
          onRefresh: _load,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: _rows.length,
            itemBuilder: (_, i) {
              final m = Map<String, dynamic>.from(_rows[i] as Map);
              final id = (m["category_id"] as num?)?.toInt() ?? 0;
              final name = m["category_name"]?.toString() ?? "?";
              return _CatalogTile(
                title: name,
                subtitle: "id $id",
                icon: Icons.category_rounded,
                accent: const Color(0xFF10B981),
                onDelete: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final ok2 = await _confirmDelete(
                    context,
                    title: "Delete category?",
                    content: name,
                  );
                  if (ok2) {
                    try {
                      await AdminApiService.deleteFoodCategory(
                        widget.token,
                        id,
                      );
                      _load();
                    } on AdminApiException catch (e) {
                      if (!mounted) return;
                      messenger.showSnackBar(
                        SnackBar(content: Text(e.message)),
                      );
                    }
                  }
                },
              );
            },
          ),
        ),
        Positioned(
          bottom: 20,
          right: 16,
          child: _accentFab(
            context: context,
            onPressed: _add,
            icon: Icons.add_rounded,
            label: "Add category",
            color: const Color(0xFF10B981),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// ASSIGN TAB
// ═══════════════════════════════════════════════════════════════════════════════

class _AssignTab extends StatefulWidget {
  final String token;
  const _AssignTab({required this.token});

  @override
  State<_AssignTab> createState() => _AssignTabState();
}

class _AssignTabState extends State<_AssignTab> {
  List<dynamic> _assign = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await AdminApiService.fetchUserChallenges(widget.token);
      if (!mounted) return;
      setState(() {
        _assign = (r["assignments"] as List?) ?? [];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _assignNew() async {
    final uCtrl = TextEditingController();
    final cCtrl = TextEditingController();
    final p = _Palette.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _InputDialog(
        palette: p,
        title: "Assign challenge",
        icon: Icons.link_rounded,
        iconColor: _accentStart,
        fields: [
          _DialogField(
            controller: uCtrl,
            label: "User ID",
            hint: "e.g. 12",
            keyboardType: TextInputType.number,
          ),
          _DialogField(
            controller: cCtrl,
            label: "Challenge ID",
            hint: "e.g. 3",
            keyboardType: TextInputType.number,
          ),
        ],
        confirmLabel: "Assign",
      ),
    );
    if (ok != true || !mounted) return;
    final uid = int.tryParse(uCtrl.text);
    final cid = int.tryParse(cCtrl.text);
    if (uid == null || cid == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AdminApiService.assignChallenge(
        widget.token,
        userId: uid,
        challengeId: cid,
      );
      _load();
    } on AdminApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    if (_loading) return _LoadingView();
    return Stack(
      children: [
        RefreshIndicator(
          color: _accentStart,
          onRefresh: _load,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: _assign.length,
            itemBuilder: (_, i) {
              final m = Map<String, dynamic>.from(_assign[i] as Map);
              final uid = (m["user_id"] as num?)?.toInt() ?? 0;
              final cid = (m["challenge_id"] as num?)?.toInt() ?? 0;
              final title = m["title"]?.toString() ?? "";
              final status = m["status"]?.toString() ?? "";
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.divider, width: 0.5),
                  boxShadow: p.isDark
                      ? null
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _accentStart.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.link_rounded,
                        size: 20,
                        color: _accentStart,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "User $uid → ${title.isEmpty ? "Challenge $cid" : title}",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Text(
                                "challenge $cid",
                                style: TextStyle(
                                  fontSize: 11,
                                  color: p.textCaption,
                                ),
                              ),
                              if (status.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF22C55E,
                                    ).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    status,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF22C55E),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    _Tappable(
                      onTap: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          await AdminApiService.removeUserChallenge(
                            widget.token,
                            uid,
                            cid,
                          );
                          _load();
                        } on AdminApiException catch (e) {
                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(content: Text(e.message)),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(8),
                      hoverColor: const Color(
                        0xFFEF4444,
                      ).withValues(alpha: 0.08),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFFEF4444,
                          ).withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.link_off_rounded,
                          size: 18,
                          color: Color(0xFFEF4444),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Positioned(
          bottom: 20,
          right: 16,
          child: _accentFab(
            context: context,
            onPressed: _assignNew,
            icon: Icons.link_rounded,
            label: "Link challenge",
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// REUSABLE INPUT DIALOG
// ═══════════════════════════════════════════════════════════════════════════════

class _DialogField {
  final TextEditingController controller;
  final String label, hint;
  final TextInputType keyboardType;

  const _DialogField({
    required this.controller,
    required this.label,
    this.hint = "",
    this.keyboardType = TextInputType.text,
  });
}

class _InputDialog extends StatelessWidget {
  final _Palette palette;
  final String title;
  final IconData icon;
  final Color iconColor;
  final List<_DialogField> fields;
  final String confirmLabel;

  const _InputDialog({
    required this.palette,
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.fields,
    required this.confirmLabel,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Dialog(
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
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
                        style: TextStyle(color: p.textPrimary, fontSize: 14),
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
            Row(
              children: [
                Expanded(
                  child: _OutlineBtn(
                    label: "Cancel",
                    icon: Icons.close_rounded,
                    color: p.isDark
                        ? const Color(0x99FFFFFF)
                        : const Color(0x99000000),
                    onTap: () => Navigator.pop(context, false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FilledBtn(
                    label: confirmLabel,
                    icon: Icons.check_rounded,
                    color: iconColor,
                    onTap: () => Navigator.pop(context, true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
