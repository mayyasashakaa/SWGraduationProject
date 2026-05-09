import 'package:flutter/material.dart';

import '../services/fitness_content_service.dart';
import 'exercise_detail_screen.dart';

// ─── Accent (shared across the app) ──────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);
const _colorGreen = Color(0xFF10B981);
const _colorAmber = Color(0xFFF59E0B);
const _colorTeal = Color(0xFF06B6D4);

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

// ─── Date helpers ─────────────────────────────────────────────────────────────
DateTime? _parseMonday(String? ymd) {
  if (ymd == null || ymd.length < 10) return null;
  final parts = ymd.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

String _toYmd(DateTime dt) =>
    '${dt.year.toString().padLeft(4, '0')}-'
    '${dt.month.toString().padLeft(2, '0')}-'
    '${dt.day.toString().padLeft(2, '0')}';

// ─── Screen ───────────────────────────────────────────────────────────────────
class WorkoutPlanScreen extends StatefulWidget {
  final String token;
  const WorkoutPlanScreen({super.key, required this.token});

  @override
  State<WorkoutPlanScreen> createState() => _WorkoutPlanScreenState();
}

class _WorkoutPlanScreenState extends State<WorkoutPlanScreen> {
  String? _weekStart;
  Map<String, dynamic>? _payload;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({String? weekStart}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final data = await FitnessContentService.fetchWeeklyPlan(
      widget.token,
      weekStart: weekStart ?? _weekStart,
    );
    if (!mounted) return;
    if (data == null) {
      setState(() {
        _loading = false;
        _error =
            'Could not load your plan. Check connection or add a week in the database.';
      });
      return;
    }
    setState(() {
      _payload = data;
      _weekStart = data['weekStart']?.toString();
      _loading = false;
    });
  }

  void _shiftWeek(int delta) {
    final mon = _parseMonday(_weekStart);
    if (mon == null) return;
    _load(weekStart: _toYmd(mon.add(Duration(days: delta * 7))));
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW > 640;
    final hPad = isWide ? (screenW - 600) / 2 : 20.0;
    final days = (_payload?['days'] as List<dynamic>?) ?? [];

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── AppBar ──────────────────────────────────────────────────
            SliverPersistentHeader(
              pinned: true,
              delegate: _AppBarDelegate(palette: p, context: context),
            ),

            // ── Week nav ────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 4),
                child: _WeekNav(
                  palette: p,
                  weekStart: _weekStart,
                  loading: _loading,
                  onPrev: () => _shiftWeek(-1),
                  onNext: () => _shiftWeek(1),
                ),
              ),
            ),

            // ── States ──────────────────────────────────────────────────
            if (_loading)
              SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: _accentStart),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                child: _ErrorView(palette: p, message: _error!, onRetry: _load),
              )
            else if (days.isEmpty)
              SliverFillRemaining(child: _EmptyView(palette: p))
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 40),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((_, i) {
                    final day = Map<String, dynamic>.from(days[i] as Map);
                    final label = day['dayLabel']?.toString() ?? 'Day';
                    final focus = day['focus']?.toString() ?? '';
                    final exercises =
                        (day['exercises'] as List<dynamic>?) ?? [];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _DayCard(
                        palette: p,
                        dayLabel: label,
                        focus: focus,
                        exercises: exercises
                            .map((e) => Map<String, dynamic>.from(e as Map))
                            .toList(),
                        token: widget.token,
                      ),
                    );
                  }, childCount: days.length),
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

  const _AppBarDelegate({required this.palette, required this.context});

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
              color: _accentStart.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.fitness_center_rounded,
              color: _accentStart,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Workout plan',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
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

// ─── Week navigator ───────────────────────────────────────────────────────────

class _WeekNav extends StatelessWidget {
  final _Palette palette;
  final String? weekStart;
  final bool loading;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const _WeekNav({
    required this.palette,
    required this.weekStart,
    required this.loading,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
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
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Row(
        children: [
          _NavArrow(
            palette: p,
            icon: Icons.chevron_left_rounded,
            enabled: !loading,
            onTap: onPrev,
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Week of',
                  style: TextStyle(
                    color: p.textCaption,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  weekStart ?? '—',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          _NavArrow(
            palette: p,
            icon: Icons.chevron_right_rounded,
            enabled: !loading,
            onTap: onNext,
          ),
        ],
      ),
    );
  }
}

class _NavArrow extends StatelessWidget {
  final _Palette palette;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _NavArrow({
    required this.palette,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: enabled ? _accentStart.withValues(alpha: 0.10) : p.iconBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: enabled ? _accentStart.withValues(alpha: 0.25) : p.divider,
            width: 0.5,
          ),
        ),
        child: Icon(
          icon,
          color: enabled ? _accentStart : p.textCaption,
          size: 20,
        ),
      ),
    );
  }
}

// ─── Day card ─────────────────────────────────────────────────────────────────

class _DayCard extends StatelessWidget {
  final _Palette palette;
  final String dayLabel;
  final String focus;
  final List<Map<String, dynamic>> exercises;
  final String token;

  const _DayCard({
    required this.palette,
    required this.dayLabel,
    required this.focus,
    required this.exercises,
    required this.token,
  });

  // Pick a cycling color per day label
  static const _dayColors = [
    _accentStart,
    _colorGreen,
    _colorTeal,
    _colorAmber,
    Color(0xFFEF4444),
    Color(0xFFEC4899),
    _accentEnd,
  ];

  Color _labelColor() {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final idx = days.indexWhere(
      (d) => dayLabel.toLowerCase().startsWith(d.toLowerCase()),
    );
    return _dayColors[(idx < 0 ? 0 : idx) % _dayColors.length];
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final color = _labelColor();
    final rest = focus.toLowerCase() == 'rest day' || exercises.isEmpty;

    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.divider, width: 0.5),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Day label + focus
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: color.withValues(alpha: 0.25),
                      width: 0.5,
                    ),
                  ),
                  child: Text(
                    dayLabel,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    focus,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            if (rest) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: p.iconBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.bedtime_outlined,
                      color: p.textCaption,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Rest & recovery',
                    style: TextStyle(color: p.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 10),
              Text(
                '${exercises.length} exercise${exercises.length == 1 ? '' : 's'}',
                style: TextStyle(
                  color: p.textCaption,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 10),
              ...exercises.map(
                (ex) => _ExerciseRow(palette: p, exercise: ex, token: token),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Exercise row ─────────────────────────────────────────────────────────────

class _ExerciseRow extends StatelessWidget {
  final _Palette palette;
  final Map<String, dynamic> exercise;
  final String token;

  const _ExerciseRow({
    required this.palette,
    required this.exercise,
    required this.token,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final raw = exercise['exercise_id'];
    final id = raw is num ? raw.toInt() : int.tryParse(raw?.toString() ?? '');
    final name = exercise['name']?.toString() ?? 'Exercise';
    final mins = exercise['duration_minutes'];
    final m = mins is num ? mins.toInt() : int.tryParse('$mins') ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: id == null
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ExerciseDetailScreen(token: token, exerciseId: id),
                  ),
                ),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: p.iconBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.divider, width: 0.5),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: _accentStart.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.play_circle_outline_rounded,
                    color: id == null ? p.textCaption : _accentStart,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    name,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '$m min',
                  style: TextStyle(color: p.textCaption, fontSize: 12),
                ),
                if (id != null) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: p.textCaption,
                    size: 18,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Error view ───────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final _Palette palette;
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({
    required this.palette,
    required this.message,
    required this.onRetry,
  });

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
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_accentStart, _accentEnd],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.refresh_rounded, color: Colors.white, size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Retry',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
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
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: p.iconBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.event_busy_rounded,
                color: p.textCaption,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No plan for this week yet.',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ask your coach to assign a workout plan, '
              'or try another week with the arrows above.',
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
