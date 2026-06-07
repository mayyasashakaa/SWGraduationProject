import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/fitness_content_service.dart';
import '../theme/finesse_brand.dart';

// ─── Accent (نفس SettingsScreen) ─────────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Palette (مطابق لـ SettingsScreen) ───────────────────────────────────────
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

// ─── Screen ───────────────────────────────────────────────────────────────────
class ExerciseDetailScreen extends StatefulWidget {
  final String token;
  final int exerciseId;

  const ExerciseDetailScreen({
    super.key,
    required this.token,
    required this.exerciseId,
  });

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final m = await FitnessContentService.fetchExercise(
      widget.token,
      widget.exerciseId,
    );
    if (!mounted) return;
    if (m == null) {
      setState(() {
        _loading = false;
        _error = 'Could not load exercise.';
      });
      return;
    }
    setState(() {
      _data = m;
      _loading = false;
    });
  }

  Future<void> _openVideo() async {
    final raw = _data?['video_url']?.toString();
    if (raw == null || raw.isEmpty) return;
    final u = Uri.tryParse(raw);
    if (u == null ||
        !(u.hasScheme && (u.scheme == 'http' || u.scheme == 'https'))) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Video link is not valid.')),
        );
      return;
    }
    final ok = await launchUrl(u, mode: LaunchMode.externalApplication);
    if (!ok && mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open the link.')));
  }

  // ── سطر Sets/Reps ──────────────────────────────────────────────────────────
  String get _setsReps {
    final d = _data;
    if (d == null) return '—';
    final s = d['sets'];
    final r = d['reps'];
    final sn = s is num ? s.toInt() : int.tryParse(s?.toString() ?? '');
    final rn = r is num ? r.toInt() : int.tryParse(r?.toString() ?? '');
    if (sn != null && rn != null) return '$sn × $rn';
    if (sn != null) return '$sn sets';
    if (rn != null) return '$rn reps';
    return '—';
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW > 640;
    final hPad = isWide ? (screenW - 600) / 2 : 20.0;

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── AppBar (نفس ستايل SettingsScreen) ──────────────────────────
            SliverPersistentHeader(
              pinned: true,
              delegate: _AppBarDelegate(
                palette: p,
                title: _data?['name']?.toString() ?? 'Exercise',
                onBack: () => Navigator.maybePop(context),
              ),
            ),

            // ── States ──────────────────────────────────────────────────────
            if (_loading)
              SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: _accentStart),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                child: Center(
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
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 20),
                        GestureDetector(
                          onTap: _load,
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
                                Icon(
                                  Icons.refresh_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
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
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 48),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // ── Section: Info ──────────────────────────────────────
                    _SectionLabel(label: 'Exercise info', palette: p),
                    const SizedBox(height: 10),
                    _SettingsCard(
                      palette: p,
                      children: [
                        _InfoRow(
                          palette: p,
                          icon: Icons.track_changes_outlined,
                          iconColor: const Color(0xFF10B981),
                          label: 'Target muscle',
                          value: _data?['target_muscle']?.toString() ?? '—',
                        ),
                        _RowDivider(palette: p),
                        _InfoRow(
                          palette: p,
                          icon: Icons.speed_rounded,
                          iconColor: const Color(0xFFF59E0B),
                          label: 'Difficulty',
                          value: _data?['difficulty']?.toString() ?? '—',
                        ),
                        _RowDivider(palette: p),
                        _InfoRow(
                          palette: p,
                          icon: Icons.repeat_rounded,
                          iconColor: _accentStart,
                          label: 'Sets / reps',
                          value: _setsReps,
                        ),
                        _RowDivider(palette: p),
                        _InfoRow(
                          palette: p,
                          icon: Icons.timer_outlined,
                          iconColor: const Color(0xFF06B6D4),
                          label: 'Est. duration',
                          value: '${_data?["duration_minutes"] ?? "—"} min',
                        ),
                      ],
                    ),

                    // ── Section: How to ────────────────────────────────────
                    if ((_data?['description']?.toString() ?? '')
                        .isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _SectionLabel(label: 'How to', palette: p),
                      const SizedBox(height: 10),
                      _SettingsCard(
                        palette: p,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Text(
                              _data!['description'].toString(),
                              style: TextStyle(
                                color: p.textSecondary,
                                fontSize: 13,
                                height: 1.55,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    // ── Section: Equipment ─────────────────────────────────
                    if ((_data?['equipment']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _SectionLabel(label: 'Equipment', palette: p),
                      const SizedBox(height: 10),
                      _SettingsCard(
                        palette: p,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                _IconChip(
                                  icon: Icons.sports_handball_outlined,
                                  color: const Color(0xFFEF4444),
                                  palette: p,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    _data!['equipment'].toString(),
                                    style: TextStyle(
                                      color: p.textPrimary,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],

                    // ── Watch video button ──────────────────────────────────
                    const SizedBox(height: 32),
                    _VideoButton(
                      palette: p,
                      hasVideo:
                          (_data?['video_url']?.toString() ?? '').isNotEmpty,
                      onTap: _openVideo,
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

// ─── AppBar delegate (نفس SettingsScreen) ────────────────────────────────────
class _AppBarDelegate extends SliverPersistentHeaderDelegate {
  final _Palette palette;
  final String title;
  final VoidCallback onBack;

  const _AppBarDelegate({
    required this.palette,
    required this.title,
    required this.onBack,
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
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_AppBarDelegate old) =>
      old.palette.isDark != palette.isDark || old.title != title;
}

// ─── Section label ────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  final _Palette palette;
  const _SectionLabel({required this.label, required this.palette});

  @override
  Widget build(BuildContext context) => Padding(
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
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, color: color, size: 20),
  );
}

// ─── Info row (label + value) ─────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final _Palette palette;
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _InfoRow({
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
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

// ─── Row divider ──────────────────────────────────────────────────────────────
class _RowDivider extends StatelessWidget {
  final _Palette palette;
  const _RowDivider({required this.palette});

  @override
  Widget build(BuildContext context) =>
      Divider(height: 0.5, thickness: 0.5, color: palette.divider, indent: 68);
}

// ─── Video button (نفس ستايل Logout button) ──────────────────────────────────
class _VideoButton extends StatelessWidget {
  final _Palette palette;
  final bool hasVideo;
  final VoidCallback onTap;

  const _VideoButton({
    required this.palette,
    required this.hasVideo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return GestureDetector(
      onTap: hasVideo ? onTap : null,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          gradient: hasVideo
              ? const LinearGradient(colors: [_accentStart, _accentEnd])
              : null,
          color: hasVideo ? null : p.iconBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasVideo ? _accentStart.withValues(alpha: 0.4) : p.divider,
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.play_circle_fill_rounded,
              color: hasVideo ? Colors.white : p.textCaption,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              hasVideo ? 'Watch video' : 'No video linked',
              style: TextStyle(
                color: hasVideo ? Colors.white : p.textCaption,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
