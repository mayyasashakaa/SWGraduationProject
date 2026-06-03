import 'dart:convert';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../services/weight_progress_api.dart';
import '../theme/finesse_brand.dart';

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
  final Color destructive;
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
    required this.destructive,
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
    destructive: Color(0xFFFF6B6B),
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
    destructive: Color(0xFFD93025),
    isDark: false,
  );
}

// ─── Helpers ──────────────────────────────────────────────────────────────────
double? _parseKg(dynamic v) => v == null ? null : double.tryParse(v.toString());

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

String _goalReadable(String? g) {
  switch (g) {
    case 'lose_weight':
      return 'Lose weight';
    case 'gain_weight':
      return 'Gain weight';
    case 'maintain':
      return 'Maintain';
    default:
      return 'Not set';
  }
}

Color _deltaColor(String? goal, double delta) {
  const flat = Color(0xFF64748B);
  if (delta.abs() < 0.05) return flat;
  switch (goal) {
    case 'lose_weight':
      return delta < 0 ? FinesseBrand.accent : const Color(0xFFF43F5E);
    case 'gain_weight':
      return delta > 0 ? FinesseBrand.accent : const Color(0xFFF43F5E);
    default:
      return flat;
  }
}

String _deltaHint(String? goal, double delta) {
  final sign = delta >= 0 ? '+' : '';
  final s = '$sign${delta.toStringAsFixed(1)} kg';
  switch (goal) {
    case 'lose_weight':
      if (delta < -0.05) return '$s vs start — moving toward your loss goal.';
      if (delta > 0.05) return '$s vs start — a bit up from your baseline.';
      return 'About the same as when you started logging.';
    case 'gain_weight':
      if (delta > 0.05) return '$s vs start — moving toward your gain goal.';
      if (delta < -0.05) return '$s vs start — below your baseline.';
      return 'About the same as when you started logging.';
    default:
      return '$s compared to your first logged weight.';
  }
}

({double? fraction, String caption}) _goalProgress({
  required String? goal,
  required double start,
  required double current,
  required double? target,
}) {
  if (target == null) {
    return (
      fraction: null,
      caption:
          'Set a target below. We\'ll show how close you are to reaching it.',
    );
  }
  switch (goal) {
    case 'lose_weight':
      if (start <= target) {
        return (
          fraction: null,
          caption: 'For fat loss, pick a target below your starting weight.',
        );
      }
      final total = start - target;
      return (
        fraction: ((start - current) / total).clamp(0.0, 1.0),
        caption: 'How much of the way from start → target (loss).',
      );
    case 'gain_weight':
      if (start >= target) {
        return (
          fraction: null,
          caption: 'For gaining, pick a target above your starting weight.',
        );
      }
      final total = target - start;
      return (
        fraction: ((current - start) / total).clamp(0.0, 1.0),
        caption: 'How much of the way from start → target (gain).',
      );
    case 'maintain':
      final diff = (current - target).abs();
      if (diff <= 2) {
        return (
          fraction: 1.0,
          caption: 'You\'re within ~2 kg of your ideal — solid maintenance.',
        );
      }
      return (
        fraction: (1.0 - (diff - 2) / 10).clamp(0.0, 1.0),
        caption: 'Closer to your ideal maintenance weight is better.',
      );
    default:
      return (
        fraction: null,
        caption: 'Set your main goal in Profile so we can interpret this bar.',
      );
  }
}

// ─── Screen ───────────────────────────────────────────────────────────────────
class WeightProgressScreen extends StatefulWidget {
  final String token;
  const WeightProgressScreen({super.key, required this.token});

  @override
  State<WeightProgressScreen> createState() => _WeightProgressScreenState();
}

class _WeightProgressScreenState extends State<WeightProgressScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic>? _insight;
  Map<String, dynamic>? _user;

  final _logWeightCtrl = TextEditingController();
  final _bodyFatCtrl = TextEditingController();
  final _targetCtrl = TextEditingController();
  DateTime _logDate = DateTime.now();
  bool _savingLog = false;
  bool _savingTarget = false;

  @override
  void dispose() {
    _logWeightCtrl.dispose();
    _bodyFatCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final pack = await WeightProgressApi.getProgress(widget.token);
    final user = await WeightProgressApi.getUser(widget.token);
    if (!mounted) return;
    final tw = _parseKg(user?['target_weight']);
    _targetCtrl.text = tw != null ? tw.toStringAsFixed(1) : '';
    setState(() {
      _rows = pack.entries;
      _insight = pack.insight;
      _user = user;
      _loading = false;
    });
  }

  double get _profileWeight => _parseKg(_user?['weight']) ?? 70.0;
  double get _startW => _rows.isEmpty
      ? _profileWeight
      : (_parseKg(_rows.first['weight']) ?? _profileWeight);
  double get _currentW => _rows.isEmpty
      ? _profileWeight
      : (_parseKg(_rows.last['weight']) ?? _profileWeight);
  String? get _goal => _user?['goal'] as String?;

  Future<void> _saveTarget() async {
    final t = double.tryParse(_targetCtrl.text.trim().replaceAll(',', '.'));
    if (t == null || t < 25 || t > 400) {
      _snack('Enter a valid target (25–400 kg).');
      return;
    }
    setState(() => _savingTarget = true);
    final res = await WeightProgressApi.setTarget(widget.token, t);
    if (!mounted) return;
    setState(() => _savingTarget = false);
    if (res.statusCode == 200) {
      _snack('Target saved');
      await _load();
    } else {
      _snack(_extractMsg(res.body, 'Could not save target'));
    }
  }

  Future<void> _saveLog() async {
    final w = double.tryParse(_logWeightCtrl.text.trim().replaceAll(',', '.'));
    if (w == null || w < 25 || w > 400) {
      _snack('Enter weight between 25 and 400 kg.');
      return;
    }
    double? bf;
    final bfRaw = _bodyFatCtrl.text.trim();
    if (bfRaw.isNotEmpty) {
      bf = double.tryParse(bfRaw.replaceAll(',', '.'));
      if (bf == null || bf < 3 || bf > 70) {
        _snack('Body fat: 3–70% or leave empty.');
        return;
      }
    }
    setState(() => _savingLog = true);
    final res = await WeightProgressApi.logWeight(
      widget.token,
      weightKg: w,
      bodyFatPct: bf,
      recordDateYmd: _ymd(_logDate),
    );
    if (!mounted) return;
    setState(() => _savingLog = false);
    if (res.statusCode == 200) {
      _logWeightCtrl.clear();
      _bodyFatCtrl.clear();
      _logDate = DateTime.now();
      _snack('Saved');
      await _load();
    } else {
      _snack(_extractMsg(res.body, 'Could not save'));
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  String _extractMsg(String body, String fallback) {
    try {
      final m = jsonDecode(body) as Map<String, dynamic>?;
      return m?['message']?.toString() ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _pickLogDate() async {
    final p = _Palette.of(context);
    final picked = await showDatePicker(
      context: context,
      initialDate: _logDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: p.isDark
              ? ColorScheme.dark(primary: _accentStart, onPrimary: Colors.white)
              : ColorScheme.light(
                  primary: _accentStart,
                  onPrimary: Colors.white,
                  surface: Colors.white,
                  onSurface: const Color(0xFF111111),
                ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _logDate = picked);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final delta = _currentW - _startW;
    final target = _parseKg(_user?['target_weight']);
    final gp = _goalProgress(
      goal: _goal,
      start: _startW,
      current: _currentW,
      target: target,
    );

    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW > 640;
    final hPad = isWide ? (screenW - 600) / 2 : 20.0;

    return Scaffold(
      backgroundColor: p.scaffold,
      body: _loading
          ? Center(child: CircularProgressIndicator(color: _accentStart))
          : SafeArea(
              child: RefreshIndicator(
                color: _accentStart,
                backgroundColor: p.card,
                onRefresh: _load,
                edgeOffset: 64,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // ── AppBar (pinned, same style as SettingsScreen) ────────
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _SliverAppBarDelegate(
                        palette: p,
                        onBack: () => Navigator.maybePop(context),
                      ),
                    ),

                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 48),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          // ── Hero card ──────────────────────────────────────
                          _HeroCard(
                            palette: p,
                            current: _currentW,
                            start: _startW,
                            delta: delta,
                            deltaColor: _deltaColor(_goal, delta),
                            deltaHint: _deltaHint(_goal, delta),
                            goalLabel: _goalReadable(_goal),
                          ),

                          // ── Insight banner ─────────────────────────────────
                          if (_insight != null) ...[
                            const SizedBox(height: 14),
                            _InsightBanner(palette: p, insight: _insight!),
                          ],

                          // ── Target weight ──────────────────────────────────
                          _SectionLabel(label: 'Target weight', palette: p),
                          _SettingsCard(
                            palette: p,
                            children: [
                              _TargetSection(
                                palette: p,
                                targetCtrl: _targetCtrl,
                                saving: _savingTarget,
                                onSave: _saveTarget,
                                progressFraction: gp.fraction,
                                progressCaption: gp.caption,
                                goalReadable: _goalReadable(_goal),
                              ),
                            ],
                          ),

                          // ── Chart ──────────────────────────────────────────
                          _SectionLabel(label: 'Weight trend', palette: p),
                          _ChartCard(
                            palette: p,
                            rows: _rows,
                            profileFallback: _profileWeight,
                            targetLine: target,
                          ),

                          // ── Log form ───────────────────────────────────────
                          _SectionLabel(label: 'Add a weigh-in', palette: p),
                          _SettingsCard(
                            palette: p,
                            children: [
                              _LogFormSection(
                                palette: p,
                                weightCtrl: _logWeightCtrl,
                                bodyFatCtrl: _bodyFatCtrl,
                                logDate: _logDate,
                                onPickDate: _pickLogDate,
                                saving: _savingLog,
                                onSave: _saveLog,
                              ),
                            ],
                          ),

                          // ── History ────────────────────────────────────────
                          if (_rows.isNotEmpty) ...[
                            _SectionLabel(label: 'Recent entries', palette: p),
                            _SettingsCard(
                              palette: p,
                              children: [
                                for (
                                  int i = 0;
                                  i < math.min(_rows.length, 12);
                                  i++
                                ) ...[
                                  if (i > 0) _Divider(palette: p),
                                  _HistoryRow(
                                    palette: p,
                                    row: _rows.reversed.toList()[i],
                                  ),
                                ],
                              ],
                            ),
                          ],

                          const SizedBox(height: 8),
                          Center(
                            child: Text(
                              'Finesse · v1.0',
                              style: TextStyle(
                                color: p.textCaption,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// ─── Sliver AppBar (identical structure to SettingsScreen) ────────────────────
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final _Palette palette;
  final VoidCallback onBack;
  const _SliverAppBarDelegate({required this.palette, required this.onBack});

  @override
  double get minExtent => 64;
  @override
  double get maxExtent => 64;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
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
                  'Weight & progress',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                Text(
                  'Log weekly · watch the trend · hit your target',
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

  @override
  bool shouldRebuild(_SliverAppBarDelegate old) =>
      old.palette.isDark != palette.isDark;
}

// ─── Section label (same as SettingsScreen._SectionLabel) ────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  final _Palette palette;
  const _SectionLabel({required this.label, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 24, bottom: 10),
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

// ─── Settings card wrapper (same as SettingsScreen._SettingsCard) ─────────────
class _SettingsCard extends StatelessWidget {
  final _Palette palette;
  final List<Widget> children;
  const _SettingsCard({required this.palette, required this.children});

  @override
  Widget build(BuildContext context) {
    final p = palette;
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}

// ─── Icon chip (same as SettingsScreen._IconChip) ─────────────────────────────
class _IconChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final _Palette palette;
  const _IconChip({
    required this.icon,
    required this.color,
    required this.palette,
  });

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

// ─── Divider (same as SettingsScreen._Divider) ────────────────────────────────
class _Divider extends StatelessWidget {
  final _Palette palette;
  const _Divider({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 0.5,
      thickness: 0.5,
      color: palette.divider,
      indent: 68,
    );
  }
}

// ─── Hero card ────────────────────────────────────────────────────────────────
class _HeroCard extends StatelessWidget {
  final _Palette palette;
  final double current, start, delta;
  final Color deltaColor;
  final String deltaHint, goalLabel;

  const _HeroCard({
    required this.palette,
    required this.current,
    required this.start,
    required this.delta,
    required this.deltaColor,
    required this.deltaHint,
    required this.goalLabel,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final sign = delta >= 0 ? '+' : '';

    // In light mode we use a deep slate gradient; in dark the existing dark card.
    final bgGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: p.isDark
          ? [const Color(0xFF1A1A2E), const Color(0xFF1E1E30)]
          : [const Color(0xFF1E293B), const Color(0xFF0F172A)],
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: bgGradient,
        border: Border.all(color: p.divider, width: 0.5),
        boxShadow: [
          BoxShadow(
            color: const Color(
              0xFF0F172A,
            ).withValues(alpha: p.isDark ? 0.35 : 0.25),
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
              Icons.monitor_weight_rounded,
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
                    'Plan: $goalLabel',
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Latest weight',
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
                      current.toStringAsFixed(1),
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
                      'kg',
                      style: TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  deltaHint,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 18),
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
                        label: 'Started at',
                        value: '${start.toStringAsFixed(1)} kg',
                        icon: Icons.flag_outlined,
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                      _HeroChip(
                        label: 'Change',
                        value: '$sign${delta.toStringAsFixed(1)} kg',
                        icon: Icons.trending_flat_rounded,
                        valueColor: deltaColor,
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

// ─── Insight banner ───────────────────────────────────────────────────────────
class _InsightBanner extends StatelessWidget {
  final _Palette palette;
  final Map<String, dynamic> insight;
  const _InsightBanner({required this.palette, required this.insight});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final headline = (insight['headline'] ?? '').toString();
    final body = (insight['body'] ?? '').toString();
    return Container(
      padding: const EdgeInsets.all(14),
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconChip(
            icon: Icons.tips_and_updates_rounded,
            color: _accentStart,
            palette: p,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INSIGHT',
                  style: TextStyle(
                    color: _accentEnd.withValues(alpha: 0.7),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  headline,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    body,
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 12,
                      height: 1.4,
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

// ─── Target section (inside _SettingsCard) ────────────────────────────────────
class _TargetSection extends StatelessWidget {
  final _Palette palette;
  final TextEditingController targetCtrl;
  final bool saving;
  final VoidCallback onSave;
  final double? progressFraction;
  final String? progressCaption;
  final String goalReadable;

  const _TargetSection({
    required this.palette,
    required this.targetCtrl,
    required this.saving,
    required this.onSave,
    required this.progressFraction,
    required this.progressCaption,
    required this.goalReadable,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final frac = progressFraction?.clamp(0.0, 1.0);
    final pct = frac != null ? (frac * 100).round() : null;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IconChip(
                icon: Icons.flag_rounded,
                color: _accentStart,
                palette: p,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Target weight',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      'Goal: $goalReadable',
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (pct != null)
                SizedBox(
                  width: 56,
                  height: 56,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: frac,
                          strokeWidth: 5,
                          backgroundColor: p.isDark
                              ? const Color(0xFF252535)
                              : const Color(0xFFE2E8F0),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            _accentStart,
                          ),
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Text(
                        '$pct%',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: p.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          // Input field styled like SettingsScreen fields
          TextField(
            controller: targetCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: p.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'e.g. 70.0',
              suffixText: 'kg',
              suffixStyle: TextStyle(
                color: p.textCaption,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
              filled: true,
              fillColor: p.isDark
                  ? const Color(0xFF252535)
                  : const Color(0xFFF0F0F5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.divider, width: 0.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _accentStart, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
          if (progressCaption != null) ...[
            const SizedBox(height: 10),
            Text(
              progressCaption!,
              style: TextStyle(
                fontSize: 12,
                color: p.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (pct != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: frac,
                minHeight: 6,
                backgroundColor: p.isDark
                    ? const Color(0xFF252535)
                    : const Color(0xFFE2E8F0),
                valueColor: const AlwaysStoppedAnimation<Color>(_accentStart),
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: saving ? null : onSave,
              style: FilledButton.styleFrom(
                backgroundColor: _accentStart,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _accentStart.withValues(alpha: 0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Save target',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Chart card ───────────────────────────────────────────────────────────────
class _ChartCard extends StatelessWidget {
  final _Palette palette;
  final List<Map<String, dynamic>> rows;
  final double profileFallback;
  final double? targetLine;

  const _ChartCard({
    required this.palette,
    required this.rows,
    required this.profileFallback,
    this.targetLine,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;

    if (rows.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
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
        child: Column(
          children: [
            Icon(
              Icons.area_chart_rounded,
              size: 48,
              color: _accentStart.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 14),
            Text(
              'No chart yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'After your first weigh-in, your line graph will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: p.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    final weights = rows
        .map((r) => _parseKg(r['weight']) ?? profileFallback)
        .toList();
    var minW = weights.reduce(math.min);
    var maxW = weights.reduce(math.max);
    if (targetLine != null) {
      minW = math.min(minW, targetLine!);
      maxW = math.max(maxW, targetLine!);
    }
    if ((maxW - minW).abs() < 0.5) {
      minW -= 2;
      maxW += 2;
    } else {
      minW -= 1;
      maxW += 1;
    }

    final spots = List.generate(
      weights.length,
      (i) => FlSpot(i.toDouble(), weights[i]),
    );

    final hLines = <HorizontalLine>[];
    if (targetLine != null && targetLine! >= minW && targetLine! <= maxW) {
      hLines.add(
        HorizontalLine(
          y: targetLine!,
          color: const Color(0xFFF59E0B),
          strokeWidth: 1.5,
          dashArray: [8, 5],
          label: HorizontalLineLabel(
            show: true,
            labelResolver: (l) => 'Goal ${l.y.toStringAsFixed(1)} kg',
            style: const TextStyle(
              color: Color(0xFFB45309),
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      );
    }

    final gridLine = p.isDark
        ? const Color(0xFF252535)
        : const Color(0xFFF1F5F9);
    final axisColor = p.isDark
        ? const Color(0xFF555565)
        : const Color(0xFF94A3B8);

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
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Legend row
            Padding(
              padding: const EdgeInsets.only(left: 10, right: 10, bottom: 8),
              child: Row(
                children: [
                  _LegendDot(color: _accentStart, label: 'Your weight'),
                  const SizedBox(width: 16),
                  if (targetLine != null)
                    _LegendDot(
                      color: const Color(0xFFF59E0B),
                      label: 'Target',
                      dashed: true,
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 200,
              child: Padding(
                padding: const EdgeInsets.only(right: 6, top: 4),
                child: LineChart(
                  LineChartData(
                    minY: minW,
                    maxY: maxW,
                    extraLinesData: ExtraLinesData(horizontalLines: hLines),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: (maxW - minW) > 5 ? 2 : null,
                      getDrawingHorizontalLine: (_) =>
                          FlLine(color: gridLine, strokeWidth: 1),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 42,
                          getTitlesWidget: (v, _) => Text(
                            v.toStringAsFixed(0),
                            style: TextStyle(
                              fontSize: 10,
                              color: axisColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (v, _) {
                            final i = v.toInt();
                            if (i < 0 || i >= rows.length) {
                              return const SizedBox.shrink();
                            }
                            final raw =
                                rows[i]['record_date']?.toString() ?? '';
                            final short = raw.length >= 10
                                ? raw.substring(5, 10)
                                : raw;
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                short,
                                style: TextStyle(
                                  fontSize: 9,
                                  color: axisColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        color: _accentStart,
                        barWidth: 3,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (s, _, bar, i) => FlDotCirclePainter(
                            radius: 4,
                            color: p.card,
                            strokeWidth: 2,
                            strokeColor: _accentStart,
                          ),
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              _accentStart.withValues(alpha: 0.18),
                              _accentStart.withValues(alpha: 0.01),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final bool dashed;
  const _LegendDot({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dashed
            ? CustomPaint(
                size: const Size(18, 3),
                painter: _DashedLinePainter(color),
              )
            : Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  const _DashedLinePainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(x + 4, size.height / 2),
        paint,
      );
      x += 7;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ─── Log form section (inside _SettingsCard) ──────────────────────────────────
class _LogFormSection extends StatelessWidget {
  final _Palette palette;
  final TextEditingController weightCtrl, bodyFatCtrl;
  final DateTime logDate;
  final VoidCallback onPickDate, onSave;
  final bool saving;

  const _LogFormSection({
    required this.palette,
    required this.weightCtrl,
    required this.bodyFatCtrl,
    required this.logDate,
    required this.onPickDate,
    required this.onSave,
    required this.saving,
  });

  InputDecoration _deco(
    _Palette p,
    String label, {
    IconData? icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(color: p.textSecondary),
      prefixIcon: icon != null
          ? Icon(icon, color: _accentStart.withValues(alpha: 0.7), size: 22)
          : null,
      filled: true,
      fillColor: p.isDark ? const Color(0xFF252535) : const Color(0xFFF0F0F5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.divider, width: 0.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _accentStart, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Weight field
          Row(
            children: [
              _IconChip(
                icon: Icons.add_chart_rounded,
                color: const Color(0xFF10B981),
                palette: p,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: TextField(
                  controller: weightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: TextStyle(color: p.textPrimary),
                  decoration: _deco(
                    p,
                    'Weight (kg)',
                    icon: Icons.monitor_weight_outlined,
                    hint: 'Required',
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 52, top: 12),
            child: Column(
              children: [
                // Body fat
                TextField(
                  controller: bodyFatCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: TextStyle(color: p.textPrimary),
                  decoration: _deco(
                    p,
                    'Body fat %',
                    icon: Icons.percent_rounded,
                    hint: 'Optional',
                  ),
                ),
                const SizedBox(height: 12),
                // Date picker tile
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onPickDate,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: p.isDark
                            ? const Color(0xFF252535)
                            : const Color(0xFFF0F0F5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.divider, width: 0.5),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_month_rounded,
                            color: _accentStart.withValues(alpha: 0.8),
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Date',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _ymd(logDate),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: p.textCaption,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // Save button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: saving ? null : onSave,
                    style: FilledButton.styleFrom(
                      backgroundColor: FinesseBrand.accent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: FinesseBrand.accent.withValues(
                        alpha: 0.4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    icon: saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 22),
                    label: Text(
                      saving ? 'Saving…' : 'Save weigh-in',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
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

// ─── History row ──────────────────────────────────────────────────────────────
class _HistoryRow extends StatelessWidget {
  final _Palette palette;
  final Map<String, dynamic> row;
  const _HistoryRow({required this.palette, required this.row});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final d = row['record_date']?.toString() ?? '';
    final w = _parseKg(row['weight']);
    final bf = row['body_fat'];
    final day = d.length >= 10 ? d.substring(8, 10) : d;
    final ym = d.length >= 10 ? d.substring(0, 7) : '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          // Date box (same icon-chip-like style)
          Container(
            width: 46,
            height: 50,
            decoration: BoxDecoration(
              color: _accentStart.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  day,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: _accentStart,
                  ),
                ),
                if (ym.isNotEmpty)
                  Text(
                    ym,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: p.textCaption,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  bf != null && bf.toString().isNotEmpty
                      ? '${w?.toStringAsFixed(1) ?? '?'} kg  ·  $bf% body fat'
                      : '${w?.toStringAsFixed(1) ?? '?'} kg',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: p.textCaption, size: 20),
        ],
      ),
    );
  }
}
