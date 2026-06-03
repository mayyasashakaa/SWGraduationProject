import 'package:flutter/material.dart';

import '../theme/finesse_brand.dart';
import '../services/workout_log_service.dart';
import 'exercise_detail_screen.dart';

// ─── Accent (same as SettingsScreen) ─────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Palette (mirrors SettingsScreen._Palette exactly) ───────────────────────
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

// ─── Screen ───────────────────────────────────────────────────────────────────
class WorkoutSessionScreen extends StatefulWidget {
  final String token;
  final List<Map<String, dynamic>> exercises;
  final int totalMinutes;
  final int goalMinutes;
  final bool isSuggestedPlan;
  final Future<void> Function()? onLogged;
  final Future<void> Function()? onFetchDashboard;

  const WorkoutSessionScreen({
    super.key,
    required this.token,
    required this.exercises,
    required this.totalMinutes,
    this.goalMinutes = 30,
    this.isSuggestedPlan = false,
    this.onLogged,
    this.onFetchDashboard,
  });

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> {
  final Set<int> _loggedIndices = {};
  bool _submittingBulk = false;
  int? _loggingExerciseIndex;

  int _exerciseMinutes(int index) {
    final m = (widget.exercises[index]['minutes'] ?? 0) as num;
    final v = m.toInt();
    if (v < 1) return 1;
    if (v > 240) return 240;
    return v;
  }

  int get _remainingMinutes {
    var sum = 0;
    for (var i = 0; i < widget.exercises.length; i++) {
      if (!_loggedIndices.contains(i)) sum += _exerciseMinutes(i);
    }
    return sum;
  }

  Future<void> _logExerciseAt(int index) async {
    if (_loggedIndices.contains(index) || _loggingExerciseIndex != null) return;
    final mins = _exerciseMinutes(index);
    final name = (widget.exercises[index]['name'] ?? 'Exercise').toString();

    setState(() => _loggingExerciseIndex = index);
    final ok = await WorkoutLogService.logSession(
      token: widget.token,
      minutes: mins,
      note: '${widget.isSuggestedPlan ? "suggested" : "plan"}:$name',
    );
    if (!mounted) return;
    setState(() => _loggingExerciseIndex = null);

    if (ok) {
      setState(() => _loggedIndices.add(index));
      await widget.onLogged?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('+$mins min — $name')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save — check connection.')),
      );
    }
  }

  Future<void> _completeRemainingOrClose() async {
    if (widget.exercises.isEmpty) {
      Navigator.pop(context);
      return;
    }
    final remaining = _remainingMinutes;
    if (remaining < 1) {
      if (mounted) Navigator.pop(context);
      return;
    }
    if (remaining > 240) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Log each exercise with its button first.'),
          ),
        );
      }
      return;
    }

    setState(() => _submittingBulk = true);
    final ok = await WorkoutLogService.logSession(
      token: widget.token,
      minutes: remaining,
      note: widget.isSuggestedPlan ? 'suggested_rest' : 'planned_rest',
    );
    if (!mounted) return;
    setState(() => _submittingBulk = false);

    if (ok) {
      setState(() {
        for (var i = 0; i < widget.exercises.length; i++) {
          _loggedIndices.add(i);
        }
      });
      await widget.onLogged?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Logged remaining $remaining min toward ${widget.goalMinutes} min goal',
          ),
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save workout — check connection.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final remaining = _remainingMinutes;
    final allLogged =
        widget.exercises.isNotEmpty &&
        _loggedIndices.length == widget.exercises.length;

    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW > 640;
    final hPad = isWide ? (screenW - 600) / 2 : 20.0;

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: Column(
          children: [
            // ── AppBar ───────────────────────────────────────────────────────
            _AppBar(palette: p, onBack: () => Navigator.maybePop(context)),

            // ── Scrollable body ──────────────────────────────────────────────
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 8),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // Suggested plan banner
                        if (widget.isSuggestedPlan) ...[
                          _SuggestedBanner(palette: p),
                          const SizedBox(height: 16),
                        ],

                        // Session hero card (always dark, same as WeightProgress hero)
                        _SessionHeroCard(
                          totalMinutes: widget.totalMinutes,
                          goalMinutes: widget.goalMinutes,
                          remaining: remaining,
                          allLogged: allLogged,
                        ),
                        const SizedBox(height: 24),

                        // Section label — same style as SettingsScreen
                        _SectionLabel(label: 'Exercises', palette: p),
                        const SizedBox(height: 10),
                      ]),
                    ),
                  ),

                  // Exercise list
                  widget.exercises.isEmpty
                      ? SliverFillRemaining(
                          child: Center(
                            child: Text(
                              'No exercises assigned for today.',
                              style: TextStyle(color: p.textSecondary),
                            ),
                          ),
                        )
                      : SliverPadding(
                          padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 24),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, i) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _ExerciseCard(
                                  palette: p,
                                  exercise: widget.exercises[i],
                                  index: i,
                                  done: _loggedIndices.contains(i),
                                  busy: _loggingExerciseIndex == i,
                                  anyBusy:
                                      _submittingBulk ||
                                      _loggingExerciseIndex != null,
                                  token: widget.token,
                                  onLog: () => _logExerciseAt(i),
                                ),
                              ),
                              childCount: widget.exercises.length,
                            ),
                          ),
                        ),
                ],
              ),
            ),

            // ── Bottom CTA ───────────────────────────────────────────────────
            _BottomCta(
              palette: p,
              hPad: hPad,
              allLogged: allLogged,
              remaining: remaining,
              submitting: _submittingBulk,
              anyBusy: _loggingExerciseIndex != null,
              isEmpty: widget.exercises.isEmpty,
              onPressed: () {
                if (allLogged || remaining < 1) {
                  Navigator.pop(context);
                } else {
                  _completeRemainingOrClose();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─── AppBar (same structure as SettingsScreen / WeightProgressScreen) ─────────
class _AppBar extends StatelessWidget {
  final _Palette palette;
  final VoidCallback onBack;
  const _AppBar({required this.palette, required this.onBack});

  @override
  Widget build(BuildContext context) {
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
            onTap: onBack,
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
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Today's workout",
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                Text(
                  'Tap Log on each exercise as you finish',
                  style: TextStyle(
                    color: p.textCaption,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Section label (identical to SettingsScreen._SectionLabel) ────────────────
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

// ─── Icon chip (identical to SettingsScreen._IconChip) ────────────────────────
class _IconChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _IconChip({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: color, size: 20),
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
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF7C6EFA).withValues(alpha: 0.2),
          width: 0.5,
        ),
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconChip(icon: Icons.tips_and_updates_rounded, color: _accentStart),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SUGGESTED PLAN',
                  style: TextStyle(
                    color: _accentEnd.withValues(alpha: 0.7),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'No trainer-assigned plan for today yet.',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'These exercises match your goal until a plan is added.',
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Session hero card (always dark — same as WeightProgress _HeroCard) ───────
class _SessionHeroCard extends StatelessWidget {
  final int totalMinutes, goalMinutes, remaining;
  final bool allLogged;
  const _SessionHeroCard({
    required this.totalMinutes,
    required this.goalMinutes,
    required this.remaining,
    required this.allLogged,
  });

  @override
  Widget build(BuildContext context) {
    final done = totalMinutes - remaining;
    final pct = totalMinutes > 0 ? (done / totalMinutes).clamp(0.0, 1.0) : 0.0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1A2E), Color(0xFF1E1E30)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: -20,
            child: Icon(
              Icons.fitness_center_rounded,
              size: 120,
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Goal: $goalMinutes min / day',
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Session',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$totalMinutes',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'min plan',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      allLogged ? const Color(0xFF34D399) : _accentStart,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Bottom chips
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Row(
                    children: [
                      _HeroChip(
                        label: 'Logged',
                        value: '$done min',
                        icon: Icons.check_circle_outline_rounded,
                        valueColor: done > 0
                            ? const Color(0xFF34D399)
                            : Colors.white,
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                      _HeroChip(
                        label: 'Remaining',
                        value: '$remaining min',
                        icon: Icons.timer_outlined,
                        valueColor: remaining > 0
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF34D399),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color? valueColor;
  const _HeroChip({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF94A3B8), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: valueColor ?? Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Exercise card (styled as SettingsCard tile) ───────────────────────────────
class _ExerciseCard extends StatelessWidget {
  final _Palette palette;
  final Map<String, dynamic> exercise;
  final int index;
  final bool done, busy, anyBusy;
  final String token;
  final VoidCallback onLog;

  const _ExerciseCard({
    required this.palette,
    required this.exercise,
    required this.index,
    required this.done,
    required this.busy,
    required this.anyBusy,
    required this.token,
    required this.onLog,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final name = (exercise['name'] ?? '').toString();
    final min = (exercise['minutes'] ?? 0) as num;
    final idRaw = exercise['exercise_id'];
    final exId = idRaw is num
        ? idRaw.toInt()
        : int.tryParse(idRaw?.toString() ?? '');

    // Done = green chip tint, pending = accent tint on border
    final borderColor = done
        ? const Color(0xFF10B981).withValues(alpha: 0.3)
        : p.divider;

    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: done ? 1.0 : 0.5),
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Exercise info row ──────────────────────────────────────────
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: exId == null
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ExerciseDetailScreen(
                              token: token,
                              exerciseId: exId,
                            ),
                          ),
                        );
                      },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    children: [
                      // Icon chip
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: done
                              ? const Color(0xFF10B981).withValues(alpha: 0.12)
                              : _accentStart.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          done
                              ? Icons.check_rounded
                              : Icons.fitness_center_rounded,
                          color: done ? const Color(0xFF10B981) : _accentStart,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Name + duration
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${min.toInt()} min',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Chevron / info
                      if (exId != null)
                        Icon(
                          Icons.chevron_right_rounded,
                          color: p.textCaption,
                          size: 20,
                        )
                      else
                        Icon(
                          Icons.chevron_right_rounded,
                          color: p.textCaption.withValues(alpha: 0),
                          size: 20,
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Divider + action row ───────────────────────────────────────
            Divider(height: 0.5, thickness: 0.5, color: p.divider, indent: 68),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  done
                      // "Counted" badge — same pill style as profile role label
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF10B981,
                            ).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_rounded,
                                size: 13,
                                color: const Color(0xFF10B981),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Counted',
                                style: TextStyle(
                                  color: const Color(0xFF10B981),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        )
                      // Log button
                      : FilledButton(
                          onPressed: (busy || anyBusy) ? null : onLog,
                          style: FilledButton.styleFrom(
                            backgroundColor: _accentStart.withValues(
                              alpha: 0.12,
                            ),
                            foregroundColor: _accentEnd,
                            disabledBackgroundColor: p.iconBg,
                            disabledForegroundColor: p.textCaption,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: busy
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: _accentEnd,
                                  ),
                                )
                              : Text(
                                  'Log +${min.toInt()} min',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Bottom CTA (same shape as SettingsScreen logout button) ──────────────────
class _BottomCta extends StatelessWidget {
  final _Palette palette;
  final double hPad;
  final bool allLogged, submitting, anyBusy, isEmpty;
  final int remaining;
  final VoidCallback onPressed;

  const _BottomCta({
    required this.palette,
    required this.hPad,
    required this.allLogged,
    required this.remaining,
    required this.submitting,
    required this.anyBusy,
    required this.isEmpty,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final isDone = allLogged || remaining < 1;
    final disabled = isEmpty || submitting || anyBusy;

    return Container(
      color: p.scaffold,
      padding: EdgeInsets.fromLTRB(
        hPad,
        12,
        hPad,
        MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: FilledButton(
          onPressed: disabled ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: isDone ? const Color(0xFF10B981) : _accentStart,
            foregroundColor: Colors.white,
            disabledBackgroundColor: p.iconBg,
            disabledForegroundColor: p.textCaption,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: submitting
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  isDone ? 'Done ✓' : 'Log remaining (+$remaining min)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
        ),
      ),
    );
  }
}
