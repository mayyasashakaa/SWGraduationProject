import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// استيراد الشاشات الخاصة بك (تأكدي من صحة المسارات في مشروعك)
import 'AddMealScreen.dart';
import 'AddExerciseScreen.dart';
import 'ManageUsersScreen.dart';

// ─── Accent ───────────────────────────────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Palette ──────────────────────────────────────────────────────────────────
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

// ─── Tappable ─────────────────────────────────────────────────────────────────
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

// ─── Loading view ─────────────────────────────────────────────────────────────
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

// ═══════════════════════════════════════════════════════════════════════════════
// ADMIN DASHBOARD
// ═══════════════════════════════════════════════════════════════════════════════

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int usersCount = 0;
  int mealsCount = 0;
  int exercisesCount = 0;
  int challengesCount = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchAllStats();
  }

  Future<void> fetchAllStats() async {
    setState(() => isLoading = true);
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('token');
      if (token == null || token.isEmpty) {
        setState(() => isLoading = false);
        return;
      }

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${token.trim()}',
      };

      final responses = await Future.wait([
        http.get(
          Uri.parse('http://192.168.88.10:5000/api/admin/getUsersCount'),
          headers: headers,
        ),
        http.get(
          Uri.parse('http://192.168.88.10:5000/api/meals/count'),
          headers: headers,
        ),
        http.get(
          Uri.parse('http://192.168.88.10:5000/api/admin/getExercisesCount'),
          headers: headers,
        ),
        http.get(
          Uri.parse('http://192.168.88.10:5000/api/admin/getChallengesCount'),
          headers: headers,
        ),
      ]);

      setState(() {
        if (responses[0].statusCode == 200)
          usersCount = jsonDecode(responses[0].body)['count'];
        if (responses[1].statusCode == 200)
          mealsCount = jsonDecode(responses[1].body)['count'];
        if (responses[2].statusCode == 200)
          exercisesCount = jsonDecode(responses[2].body)['count'];
        if (responses[3].statusCode == 200)
          challengesCount = jsonDecode(responses[3].body)['count'];
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final isDesktop = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      backgroundColor: p.scaffold,
      // ── App bar ──────────────────────────────────────────────────────────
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
                  // Badge
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_accentStart, _accentEnd],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: _accentStart.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "Admin Central",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: p.textPrimary,
                          ),
                        ),
                        Text(
                          "Platform Overview",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: p.textCaption,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Refresh button
                  _Tappable(
                    onTap: fetchAllStats,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.iconBg,
                        borderRadius: BorderRadius.circular(12),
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
            ),
          ),
        ),
      ),
      body: isLoading
          ? _LoadingView()
          : RefreshIndicator(
              color: _accentStart,
              onRefresh: fetchAllStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Header label ─────────────────────────────────
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _accentStart.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _accentStart.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.insights_rounded,
                                    size: 12,
                                    color: _accentStart,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    "OVERVIEW",
                                    style: TextStyle(
                                      color: _accentStart,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "Platform Analytics",
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Live counts across all platform tables",
                          style: TextStyle(fontSize: 13, color: p.textCaption),
                        ),
                        const SizedBox(height: 24),

                        // ── Stats grid ───────────────────────────────────
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: isDesktop ? 4 : 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: isDesktop ? 1.15 : 1.25,
                          children: [
                            _KpiCard(
                              icon: Icons.people_alt_rounded,
                              value: usersCount.toString(),
                              title: "Total Users",
                              hint: "Registered accounts",
                              accent: _accentStart,
                            ),
                            _KpiCard(
                              icon: Icons.restaurant_menu_rounded,
                              value: mealsCount.toString(),
                              title: "Active Meals",
                              hint: "In meal catalog",
                              accent: const Color(0xFFEA580C),
                            ),
                            _KpiCard(
                              icon: Icons.fitness_center_rounded,
                              value: exercisesCount.toString(),
                              title: "Exercises",
                              hint: "In exercise catalog",
                              accent: const Color(0xFFF59E0B),
                            ),
                            _KpiCard(
                              icon: Icons.emoji_events_rounded,
                              value: challengesCount.toString(),
                              title: "Challenges",
                              hint: "Active challenges",
                              accent: const Color(0xFF10B981),
                            ),
                          ],
                        ),

                        const SizedBox(height: 32),

                        // ── Section header ───────────────────────────────
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _accentStart.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.bolt_rounded,
                                size: 17,
                                color: _accentStart,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              "Quick Actions",
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: p.textPrimary,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // ── Action buttons ───────────────────────────────
                        _ActionTile(
                          icon: Icons.lunch_dining_rounded,
                          iconColor: const Color(0xFFEA580C),
                          title: "Add New Meal",
                          subtitle: "Update nutrition database",
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AddMealScreen(),
                            ),
                          ).then((_) => fetchAllStats()),
                        ),
                        _ActionTile(
                          icon: Icons.fitness_center_rounded,
                          iconColor: const Color(0xFFF59E0B),
                          title: "Manage Exercises",
                          subtitle: "Edit or add workout routines",
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AddExerciseScreen(),
                            ),
                          ).then((_) => fetchAllStats()),
                        ),
                        _ActionTile(
                          icon: Icons.manage_accounts_rounded,
                          iconColor: _accentStart,
                          title: "User Management",
                          subtitle: "View and moderate accounts",
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ManageUsersScreen(),
                            ),
                          ).then((_) => fetchAllStats()),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

// ─── KPI card ─────────────────────────────────────────────────────────────────
class _KpiCard extends StatelessWidget {
  final IconData icon;
  final String value, title, hint;
  final Color accent;

  const _KpiCard({
    required this.icon,
    required this.value,
    required this.title,
    required this.hint,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: accent.withValues(alpha: 0.09),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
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
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(hint, style: TextStyle(fontSize: 11, color: p.textCaption)),
        ],
      ),
    );
  }
}

// ─── Action tile ──────────────────────────────────────────────────────────────
class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title, subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _Tappable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        hoverColor: iconColor.withValues(alpha: 0.04),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(16),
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
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 14),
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
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: p.textCaption),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textCaption, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
