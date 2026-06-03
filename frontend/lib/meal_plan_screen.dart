import 'dart:convert' show jsonDecode;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../services/meal_intake_service.dart';
import '../widgets/meal_log_tile.dart';

// ─── Accent (shared across the app) ──────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);
const _colorGreen = Color(0xFF10B981);
const _colorAmber = Color(0xFFF59E0B);
const _colorOrange = Color(0xFFEA580C);

// ─── Palette (identical to SettingsScreen) ───────────────────────────────────
class _Palette {
  final Color scaffold;
  final Color appBar;
  final Color card;
  final Color divider;
  final Color iconBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color textCaption;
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

// ─── Meal icon helper ─────────────────────────────────────────────────────────
IconData _mealIcon(String type) => switch (type) {
  'breakfast' => Icons.free_breakfast_outlined,
  'lunch' => Icons.lunch_dining,
  'dinner' => Icons.dinner_dining,
  'snack' => Icons.cookie_outlined,
  _ => Icons.restaurant_outlined,
};

Color _mealColor(String type) => switch (type) {
  'breakfast' => const Color(0xFFF59E0B),
  'lunch' => const Color(0xFF10B981),
  'dinner' => const Color(0xFF7C6EFA),
  'snack' => const Color(0xFF06B6D4),
  _ => const Color(0xFFEF4444),
};

Map<int, Map<String, dynamic>> _intakeByMealId(List<dynamic> log) {
  final m = <int, Map<String, dynamic>>{};
  for (final r in log) {
    final map = Map<String, dynamic>.from(r as Map);
    final mid = map['meal_id'];
    if (mid != null) {
      final id = mid is num ? mid.toInt() : int.tryParse(mid.toString());
      if (id != null && !m.containsKey(id)) m[id] = map;
    }
  }
  return m;
}

// ─── Screen ───────────────────────────────────────────────────────────────────
class MealPlanScreen extends StatefulWidget {
  final String token;
  final List<dynamic> meals;
  final List<dynamic> intakeLog;
  final VoidCallback onRefresh;
  final bool suggestedPlan;

  const MealPlanScreen({
    super.key,
    required this.token,
    required this.meals,
    required this.intakeLog,
    required this.onRefresh,
    this.suggestedPlan = false,
  });

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  late List<dynamic> _intakeLog;

  @override
  void initState() {
    super.initState();
    _intakeLog = List<dynamic>.from(widget.intakeLog);
  }

  @override
  void didUpdateWidget(MealPlanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.intakeLog != widget.intakeLog) {
      _intakeLog = List<dynamic>.from(widget.intakeLog);
    }
  }

  Future<void> _pullIntakeFromServer() async {
    try {
      final res = await http.get(
        Uri.parse('${mealIntakeBaseUrl()}/api/auth/dashboard'),
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );
      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final log = data['mealIntakeLog'] as List<dynamic>?;
        if (log != null) setState(() => _intakeLog = List<dynamic>.from(log));
      }
    } catch (_) {}
  }

  void _afterLog() {
    widget.onRefresh();
    _pullIntakeFromServer();
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final byMeal = _intakeByMealId(_intakeLog);
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW > 640;
    final hPad = isWide ? (screenW - 600) / 2 : 20.0;

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── AppBar ──────────────────────────────────────────────────
            SliverPersistentHeader(
              pinned: true,
              delegate: _AppBarDelegate(
                palette: p,
                context: context,
                onRefresh: () {
                  widget.onRefresh();
                  _pullIntakeFromServer();
                },
              ),
            ),

            // ── Body ────────────────────────────────────────────────────
            widget.meals.isEmpty
                ? SliverFillRemaining(child: _EmptyView(palette: p))
                : SliverPadding(
                    padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 80),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // Suggested banner
                        if (widget.suggestedPlan) ...[
                          _SuggestedBanner(palette: p),
                          const SizedBox(height: 16),
                        ],

                        // Section label
                        _SectionLabel(label: "Today's meals", palette: p),
                        const SizedBox(height: 10),

                        // Meal cards
                        ...widget.meals.map((m) {
                          final map = m as Map<String, dynamic>;
                          final midRaw = map['meal_id'];
                          final mealId = midRaw is num
                              ? midRaw.toInt()
                              : int.tryParse(midRaw?.toString() ?? '');
                          final planned =
                              (map['calories'] as num?)?.toInt() ?? 0;
                          final cat = map['category_name']?.toString();
                          final type = (map['meal_type'] ?? '').toString();

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: MealLogTile(
                              token: widget.token,
                              icon: _mealIcon(type),
                              mealType: type,
                              name: (map['name'] ?? '').toString(),
                              plannedCalories: planned,
                              categoryName: (cat != null && cat.isNotEmpty)
                                  ? cat
                                  : null,
                              mealId: mealId,
                              isSuggested: widget.suggestedPlan,
                              loggedIntake: mealId != null
                                  ? byMeal[mealId]
                                  : null,
                              onChanged: _afterLog,
                            ),
                          );
                        }),

                        const SizedBox(height: 20),

                        // Log snack button
                        _LogSnackButton(
                          palette: p,
                          onTap: () => showCustomMealIntakeSheet(
                            context: context,
                            token: widget.token,
                            onChanged: _afterLog,
                          ),
                        ),
                      ]),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

// ─── AppBar ───────────────────────────────────────────────────────────────────

class _AppBarDelegate extends SliverPersistentHeaderDelegate {
  final _Palette palette;
  final BuildContext context;
  final VoidCallback onRefresh;

  const _AppBarDelegate({
    required this.palette,
    required this.context,
    required this.onRefresh,
  });

  @override
  double get minExtent => 64;
  @override
  double get maxExtent => 64;

  @override
  Widget build(BuildContext ctx, double shrinkOffset, bool overlapsContent) {
    final p = palette;
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Container(
              width: 36,
              height: 36,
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
          const SizedBox(width: 14),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _colorGreen.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.restaurant_menu_rounded,
              color: _colorGreen,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "Today's fuel",
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
          ),
          GestureDetector(
            onTap: onRefresh,
            child: Container(
              width: 36,
              height: 36,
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
    );
  }

  @override
  bool shouldRebuild(_AppBarDelegate old) =>
      old.palette.isDark != palette.isDark;
}

// ─── Section label ────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  final _Palette palette;

  const _SectionLabel({required this.label, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: palette.textCaption,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

// ─── Suggested banner ─────────────────────────────────────────────────────────

class _SuggestedBanner extends StatelessWidget {
  final _Palette palette;
  const _SuggestedBanner({required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _colorAmber.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _colorAmber.withValues(alpha: 0.25),
          width: 0.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _colorAmber.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: _colorAmber,
              size: 16,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Suggested for your goal — tap each meal to log what you really ate.',
                style: TextStyle(
                  color: p.textSecondary,
                  fontSize: 13,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Log snack button ─────────────────────────────────────────────────────────

class _LogSnackButton extends StatelessWidget {
  final _Palette palette;
  final VoidCallback onTap;

  const _LogSnackButton({required this.palette, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_accentStart, _accentEnd],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: _accentStart.withValues(alpha: 0.30),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(
              Icons.add_circle_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            SizedBox(width: 8),
            Text(
              'Log snack or other food',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Empty view ───────────────────────────────────────────────────────────────

class _EmptyView extends StatelessWidget {
  final _Palette palette;
  const _EmptyView({required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: _colorOrange.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: _colorOrange.withValues(alpha: 0.20),
                  width: 0.5,
                ),
              ),
              child: const Icon(
                Icons.restaurant_menu_rounded,
                color: _colorOrange,
                size: 34,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No meals yet today',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'When your plan is ready, open Home — or log a snack once you have meals.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
