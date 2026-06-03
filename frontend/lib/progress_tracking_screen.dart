import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../services/progress_report_pdf.dart';
import '../services/weight_progress_api.dart';
import 'weight_progress_screen.dart';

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
class ProgressTrackingScreen extends StatefulWidget {
  final String token;
  const ProgressTrackingScreen({super.key, required this.token});

  @override
  State<ProgressTrackingScreen> createState() => _ProgressTrackingScreenState();
}

class _ProgressTrackingScreenState extends State<ProgressTrackingScreen> {
  List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic>? _insight;
  bool _loading = true;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final pack = await WeightProgressApi.getProgress(widget.token);
    if (!mounted) return;
    setState(() {
      _rows = pack.entries;
      _insight = pack.insight;
      _loading = false;
    });
  }

  Future<void> _exportPdf() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      await ProgressReportPdf.export(token: widget.token, weightRows: _rows);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  DateTime? _parseDate(String? s) {
    if (s == null || s.length < 10) return null;
    return DateTime.tryParse(s.substring(0, 10));
  }

  int _weekKey(DateTime d) {
    final thursday = d.add(Duration(days: 3 - ((d.weekday + 6) % 7)));
    final first = DateTime(thursday.year, 1, 1);
    final days = thursday.difference(first).inDays;
    return thursday.year * 100 + (days / 7).floor();
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);

    // ── Build data ────────────────────────────────────────────────────────────
    final weights = <double>[];
    final dates = <DateTime>[];
    for (final r in _rows) {
      final w = double.tryParse((r['weight'] ?? '').toString());
      final d = _parseDate(r['record_date']?.toString());
      if (w != null && d != null) {
        weights.add(w);
        dates.add(d);
      }
    }

    final bfSpots = <FlSpot>[];
    var bi = 0.0;
    for (final r in _rows) {
      final bf = double.tryParse((r['body_fat'] ?? '').toString());
      if (bf != null) {
        bfSpots.add(FlSpot(bi, bf));
        bi += 1;
      }
    }

    double? thisWeekAvg, lastWeekAvg;
    if (dates.isNotEmpty) {
      final now = DateTime.now();
      final tKey = _weekKey(now);
      final lKey = _weekKey(now.subtract(const Duration(days: 7)));
      final tw = <double>[], lw = <double>[];
      for (var i = 0; i < dates.length; i++) {
        final k = _weekKey(dates[i]);
        if (k == tKey) tw.add(weights[i]);
        if (k == lKey) lw.add(weights[i]);
      }
      if (tw.isNotEmpty) thisWeekAvg = tw.reduce((a, b) => a + b) / tw.length;
      if (lw.isNotEmpty) lastWeekAvg = lw.reduce((a, b) => a + b) / lw.length;
    }

    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW > 640;
    final hPad = isWide ? (screenW - 600) / 2 : 20.0;

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── AppBar ───────────────────────────────────────────────────────
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverAppBarDelegate(
                palette: p,
                loading: _loading,
                onBack: () => Navigator.maybePop(context),
                onRefresh: _load,
              ),
            ),

            if (_loading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: _accentStart),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 48),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: _exporting ? null : _exportPdf,
                        style: FilledButton.styleFrom(
                          backgroundColor: _accentStart,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: _exporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.picture_as_pdf_rounded, size: 20),
                        label: const Text(
                          'Export Progress Report',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // ── Coach insight banner ──────────────────────────────────
                    if (_insight != null) ...[
                      _InsightBanner(palette: p, insight: _insight!),
                      const SizedBox(height: 16),
                    ],

                    if (weights.isEmpty)
                      _EmptyCard(
                        palette: p,
                        onLog: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                WeightProgressScreen(token: widget.token),
                          ),
                        ).then((_) => _load()),
                      )
                    else ...[
                      // ── Stat cards ────────────────────────────────────────
                      _StatRow(
                        palette: p,
                        thisWeek: thisWeekAvg,
                        lastWeek: lastWeekAvg,
                      ),
                      const SizedBox(height: 24),

                      // ── Weight trend ──────────────────────────────────────
                      _SectionLabel(label: 'Weight trend', palette: p),
                      const SizedBox(height: 10),
                      _ChartCard(
                        palette: p,
                        height: 220,
                        child: _LineChart(
                          palette: p,
                          spots: [
                            for (var i = 0; i < weights.length; i++)
                              FlSpot(i.toDouble(), weights[i]),
                          ],
                          color: _accentStart,
                          minY: weights.reduce(math.min) - 1.5,
                          maxY: weights.reduce(math.max) + 1.5,
                        ),
                      ),

                      // ── Body fat ──────────────────────────────────────────
                      if (bfSpots.length >= 2) ...[
                        const SizedBox(height: 24),
                        _SectionLabel(label: 'Body fat', palette: p),
                        const SizedBox(height: 10),
                        _ChartCard(
                          palette: p,
                          height: 200,
                          child: _LineChart(
                            palette: p,
                            spots: bfSpots,
                            color: const Color(0xFFEC4899),
                            minY: bfSpots.map((s) => s.y).reduce(math.min) - 1,
                            maxY: bfSpots.map((s) => s.y).reduce(math.max) + 1,
                          ),
                        ),
                      ] else if (bfSpots.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(
                            'Log body fat with your weight to unlock a body-fat chart.',
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),

                      const SizedBox(height: 24),

                      // ── CTA button ────────────────────────────────────────
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  WeightProgressScreen(token: widget.token),
                            ),
                          ).then((_) => _load()),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _accentStart,
                            side: BorderSide(
                              color: _accentStart.withValues(alpha: 0.4),
                              width: 0.5,
                            ),
                            backgroundColor: _accentStart.withValues(
                              alpha: 0.06,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.add_chart_rounded, size: 20),
                          label: const Text(
                            'Log weight & targets',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Sliver AppBar ────────────────────────────────────────────────────────────
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final _Palette palette;
  final bool loading;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const _SliverAppBarDelegate({
    required this.palette,
    required this.loading,
    required this.onBack,
    required this.onRefresh,
  });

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
                  'Progress tracking',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                Text(
                  'Weight · body fat · weekly averages',
                  style: TextStyle(
                    color: p.textCaption,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // Refresh button — icon chip style
          GestureDetector(
            onTap: loading ? null : onRefresh,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: p.iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: loading
                  ? Padding(
                      padding: const EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _accentStart,
                      ),
                    )
                  : Icon(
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
  bool shouldRebuild(_SliverAppBarDelegate old) =>
      old.palette.isDark != palette.isDark || old.loading != loading;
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

// ─── Icon chip ────────────────────────────────────────────────────────────────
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

// ─── Settings card wrapper ────────────────────────────────────────────────────
class _Card extends StatelessWidget {
  final _Palette palette;
  final Widget child;
  final EdgeInsets padding;
  const _Card({
    required this.palette,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      width: double.infinity,
      padding: padding,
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
      child: child,
    );
  }
}

// ─── Coach insight banner ─────────────────────────────────────────────────────
class _InsightBanner extends StatelessWidget {
  final _Palette palette;
  final Map<String, dynamic> insight;
  const _InsightBanner({required this.palette, required this.insight});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final tone = (insight['tone'] ?? 'neutral').toString();
    final headline = (insight['headline'] ?? '').toString();
    final body = (insight['body'] ?? '').toString();

    // Tone-aware accent color — stays readable in both light/dark
    final Color accentColor;
    switch (tone) {
      case 'positive':
        accentColor = const Color(0xFF10B981);
        break;
      case 'warn':
        accentColor = const Color(0xFFF59E0B);
        break;
      default:
        accentColor = _accentStart;
    }

    return _Card(
      palette: p,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconChip(icon: Icons.auto_awesome_rounded, color: accentColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'COACH INSIGHT',
                  style: TextStyle(
                    color: accentColor.withValues(alpha: 0.7),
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
                    height: 1.25,
                  ),
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 4),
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

// ─── Empty state card ─────────────────────────────────────────────────────────
class _EmptyCard extends StatelessWidget {
  final _Palette palette;
  final VoidCallback onLog;
  const _EmptyCard({required this.palette, required this.onLog});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return _Card(
      palette: p,
      child: Column(
        children: [
          Icon(
            Icons.insights_rounded,
            size: 48,
            color: _accentStart.withValues(alpha: 0.35),
          ),
          const SizedBox(height: 14),
          Text(
            'No progress rows yet',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Entries come from the progress table when you log weight (and optional body fat).',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.textSecondary, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: onLog,
              style: FilledButton.styleFrom(
                backgroundColor: _accentStart,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Open weight progress',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stat row ─────────────────────────────────────────────────────────────────
class _StatRow extends StatelessWidget {
  final _Palette palette;
  final double? thisWeek;
  final double? lastWeek;
  const _StatRow({
    required this.palette,
    required this.thisWeek,
    required this.lastWeek,
  });

  String _fmt(double? v) => v == null ? '—' : '${v.toStringAsFixed(1)} kg';

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MiniStat(
            palette: palette,
            label: 'This week (avg)',
            value: _fmt(thisWeek),
            color: _accentStart,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _MiniStat(
            palette: palette,
            label: 'Last week (avg)',
            value: _fmt(lastWeek),
            color: const Color(0xFF06B6D4),
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final _Palette palette;
  final String label, value;
  final Color color;
  const _MiniStat({
    required this.palette,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 0.5),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: p.textCaption,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: p.textPrimary,
              letterSpacing: -0.5,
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
  final double height;
  final Widget child;
  const _ChartCard({
    required this.palette,
    required this.height,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 10),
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
      child: child,
    );
  }
}

// ─── Line chart ───────────────────────────────────────────────────────────────
class _LineChart extends StatelessWidget {
  final _Palette palette;
  final List<FlSpot> spots;
  final Color color;
  final double minY, maxY;

  const _LineChart({
    required this.palette,
    required this.spots,
    required this.color,
    required this.minY,
    required this.maxY,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final gridColor = p.isDark
        ? const Color(0xFF252535)
        : const Color(0xFFF1F5F9);
    final axisColor = p.isDark
        ? const Color(0xFF555565)
        : const Color(0xFF94A3B8);

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: (maxY - minY) > 8 ? 2 : 1,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: gridColor, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 38,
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
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: color,
            barWidth: 3,
            dotData: FlDotData(
              show: true,
              getDotPainter: (s, _, bar, i) => FlDotCirclePainter(
                radius: 4,
                color: p.card,
                strokeWidth: 2,
                strokeColor: color,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withValues(alpha: 0.18),
                  color.withValues(alpha: 0.01),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
