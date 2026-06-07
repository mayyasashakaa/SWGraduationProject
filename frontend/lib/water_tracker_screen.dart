import 'dart:convert' show jsonEncode;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

final String _baseUrl = kIsWeb
    ? "http://localhost:5000"
    : "http://192.168.88.10:5000";

// ─── Palette (identical to SettingsScreen / RemindersScreen) ─────────────────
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

// ─── Water blue constants ─────────────────────────────────────────────────────
const _cWaterLight = Color(0xFF0EA5E9);
const _cWaterDark = Color(0xFF0284C7);
const _cWaterDeep = Color(0xFF0369A1);

// ─── Screen ──────────────────────────────────────────────────────────────────
class WaterTrackerScreen extends StatefulWidget {
  final String token;
  final int initialMl;
  final int goalMl;
  final int mlPerCup;

  const WaterTrackerScreen({
    super.key,
    required this.token,
    required this.initialMl,
    this.goalMl = 2000,
    this.mlPerCup = 250,
  });

  @override
  State<WaterTrackerScreen> createState() => _WaterTrackerScreenState();
}

class _WaterTrackerScreenState extends State<WaterTrackerScreen>
    with SingleTickerProviderStateMixin {
  late int _ml;
  bool _busy = false;

  late final AnimationController _progressCtrl;
  late Animation<double> _progressAnim;
  double _prevProgress = 0;

  @override
  void initState() {
    super.initState();
    _ml = widget.initialMl;
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _progressAnim = Tween<double>(
      begin: 0,
      end: _currentProgress,
    ).animate(CurvedAnimation(parent: _progressCtrl, curve: Curves.easeOut));
    _prevProgress = _currentProgress;
    _progressCtrl.forward();
  }

  @override
  void dispose() {
    _progressCtrl.dispose();
    super.dispose();
  }

  double get _currentProgress =>
      widget.goalMl > 0 ? (_ml / widget.goalMl).clamp(0.0, 1.0) : 0.0;

  int get _cups => (_ml / widget.mlPerCup).floor();
  int get _goalCups => (widget.goalMl / widget.mlPerCup).ceil();

  void _animateProgress() {
    final next = _currentProgress;
    _progressAnim = Tween<double>(
      begin: _prevProgress,
      end: next,
    ).animate(CurvedAnimation(parent: _progressCtrl, curve: Curves.easeOut));
    _prevProgress = next;
    _progressCtrl.forward(from: 0);
  }

  Future<void> _addCup() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final response = await http.post(
        Uri.parse("$_baseUrl/api/auth/addWater"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${widget.token}",
        },
        body: jsonEncode({"amount_ml": widget.mlPerCup}),
      );
      if (!mounted) return;
      if (response.statusCode == 200) {
        setState(() {
          _ml += widget.mlPerCup;
          _animateProgress();
        });
        _showSnack("+${widget.mlPerCup} ml added 💧");
      } else {
        _showSnack("Could not save water intake");
      }
    } catch (_) {
      if (mounted) _showSnack("Network error");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showSnack(String msg) {
    final p = _Palette.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: TextStyle(color: p.textPrimary)),
        backgroundColor: p.card,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ── Responsive ──────────────────────────────────────────────────────────
  static double _hPad(double w) => w > 640 ? (w - 600) / 2 : 20.0;

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final sw = MediaQuery.of(context).size.width;
    final hp = _hPad(sw);

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── AppBar (same as SettingsScreen) ──────────────────────────
            SliverPersistentHeader(
              pinned: true,
              delegate: _AppBarDelegate(
                palette: p,
                onBack: () => Navigator.pop(context),
              ),
            ),

            SliverPadding(
              padding: EdgeInsets.fromLTRB(hp, 20, hp, 48),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // ── Progress card ─────────────────────────────────────
                  _SectionLabel(label: "Today's Intake", palette: p),
                  const SizedBox(height: 10),
                  _ProgressCard(
                    palette: p,
                    ml: _ml,
                    goalMl: widget.goalMl,
                    cups: _cups,
                    goalCups: _goalCups,
                    progressAnim: _progressAnim,
                    progressCtrl: _progressCtrl,
                  ),
                  const SizedBox(height: 24),

                  // ── Stats card ────────────────────────────────────────
                  _SectionLabel(label: 'Stats', palette: p),
                  const SizedBox(height: 10),
                  _SettingsCard(
                    palette: p,
                    children: [
                      _StatRow(
                        palette: p,
                        icon: Icons.local_drink_rounded,
                        iconColor: _cWaterLight,
                        label: 'Consumed',
                        value: '$_ml ml',
                      ),
                      _Divider(palette: p),
                      _StatRow(
                        palette: p,
                        icon: Icons.flag_rounded,
                        iconColor: _cWaterDark,
                        label: 'Daily goal',
                        value: '${widget.goalMl} ml',
                      ),
                      _Divider(palette: p),
                      _StatRow(
                        palette: p,
                        icon: Icons.coffee_rounded,
                        iconColor: _cWaterDeep,
                        label: 'Cups today',
                        value: '$_cups / $_goalCups',
                      ),
                      _Divider(palette: p),
                      _StatRow(
                        palette: p,
                        icon: Icons.water_drop_outlined,
                        iconColor: _cWaterLight,
                        label: 'Remaining',
                        value:
                            '${(widget.goalMl - _ml).clamp(0, widget.goalMl)} ml',
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Tip banner ────────────────────────────────────────
                  _InfoBanner(
                    palette: p,
                    iconColor: _cWaterLight,
                    text:
                        'Every sip counts toward clearer skin, better energy, and sharper focus.',
                  ),
                  const SizedBox(height: 32),

                  // ── Add cup button ────────────────────────────────────
                  _AddCupButton(
                    busy: _busy,
                    mlPerCup: widget.mlPerCup,
                    onPressed: _addCup,
                  ),
                  const SizedBox(height: 8),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── AppBar delegate (identical to SettingsScreen) ───────────────────────────
class _AppBarDelegate extends SliverPersistentHeaderDelegate {
  final _Palette palette;
  final VoidCallback onBack;

  const _AppBarDelegate({required this.palette, required this.onBack});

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
          Text(
            'Stay Refreshed',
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

// ─── Progress card ────────────────────────────────────────────────────────────
class _ProgressCard extends StatelessWidget {
  final _Palette palette;
  final int ml;
  final int goalMl;
  final int cups;
  final int goalCups;
  final Animation<double> progressAnim;
  final AnimationController progressCtrl;

  const _ProgressCard({
    required this.palette,
    required this.ml,
    required this.goalMl,
    required this.cups,
    required this.goalCups,
    required this.progressAnim,
    required this.progressCtrl,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final pct = goalMl > 0 ? ((ml / goalMl) * 100).round().clamp(0, 100) : 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.divider, width: 0.5),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        children: [
          // ── Circular progress ──────────────────────────────────────────
          AnimatedBuilder(
            animation: progressAnim,
            builder: (_, _) => SizedBox(
              width: 148,
              height: 148,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: progressAnim.value,
                      strokeWidth: 11,
                      backgroundColor: p.isDark
                          ? const Color(0xFF1A3A55)
                          : const Color(0xFFE0F2FE),
                      color: _cWaterLight,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Water drop icon with blue tint
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _cWaterLight.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.water_drop_rounded,
                          size: 26,
                          color: _cWaterLight,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$pct%',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: p.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // ── Cups count ─────────────────────────────────────────────────
          Text(
            '$cups / $goalCups cups',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: p.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$ml ml of $goalMl ml goal',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: p.textSecondary,
            ),
          ),

          const SizedBox(height: 18),

          // ── Linear progress ────────────────────────────────────────────
          AnimatedBuilder(
            animation: progressAnim,
            builder: (_, _) => ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progressAnim.value,
                backgroundColor: p.isDark
                    ? const Color(0xFF1A3A55)
                    : const Color(0xFFE0F2FE),
                color: _cWaterLight,
                minHeight: 8,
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
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _StatRow({
    required this.palette,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          _IconChip(icon: icon, color: iconColor, palette: p),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Settings card ────────────────────────────────────────────────────────────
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
                  color: Colors.black.withOpacity(0.05),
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

// ─── Icon chip ────────────────────────────────────────────────────────────────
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
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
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

// ─── Divider ──────────────────────────────────────────────────────────────────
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

// ─── Info banner ──────────────────────────────────────────────────────────────
class _InfoBanner extends StatelessWidget {
  final _Palette palette;
  final Color iconColor;
  final String text;

  const _InfoBanner({
    required this.palette,
    required this.iconColor,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: iconColor.withOpacity(0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: iconColor, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: palette.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Add cup button ───────────────────────────────────────────────────────────
class _AddCupButton extends StatelessWidget {
  final bool busy;
  final int mlPerCup;
  final VoidCallback onPressed;

  const _AddCupButton({
    required this.busy,
    required this.mlPerCup,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(colors: [_cWaterLight, _cWaterDark]),
          boxShadow: [
            BoxShadow(
              color: _cWaterLight.withOpacity(0.30),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FilledButton.icon(
          onPressed: busy ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.add_rounded, size: 22),
          label: Text(
            busy ? 'Adding…' : 'Add $mlPerCup ml',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
    );
  }
}
