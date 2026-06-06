import 'package:flutter/material.dart';

import '../services/fitness_content_service.dart';
import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';
import '../widgets/finesse_screen_chrome.dart';

// ─── Accent (shared across the app) ──────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);
const _colorAmber = Color(0xFFF59E0B);
const _colorTeal = Color(0xFF06B6D4);
const _colorGreen = Color(0xFF10B981);
const _colorRed = Color(0xFFEF4444);

int _challengeProgressPct(Map<String, dynamic> row) {
  final pct = row['progress_percentage'];
  if (pct is num) return pct.round().clamp(0, 100);
  return (int.tryParse(pct?.toString() ?? '') ?? 0).clamp(0, 100);
}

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

// ─── Screen ───────────────────────────────────────────────────────────────────
class ChallengesScreen extends StatefulWidget {
  final String token;
  const ChallengesScreen({super.key, required this.token});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen>
    with TickerProviderStateMixin {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;
  final Set<int> _joining = {};
  final Set<int> _leaving = {};
  final Set<int> _checkingIn = {};

  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  // ── API ───────────────────────────────────────────────────────────────────

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final d = await FitnessContentService.fetchChallenges(widget.token);
    if (!mounted) return;
    if (d == null) {
      setState(() {
        _loading = false;
        _error = 'Could not load challenges.';
      });
      return;
    }
    setState(() {
      _data = d;
      _loading = false;
    });
    _fadeCtrl.forward(from: 0);
  }

  Set<int> _joinedIds() {
    final mine = (_data?['mine'] as List<dynamic>?) ?? [];
    final s = <int>{};
    for (final r in mine) {
      final m = Map<String, dynamic>.from(r as Map);
      final id = m['challenge_id'];
      final n = id is num ? id.toInt() : int.tryParse(id?.toString() ?? '');
      if (n != null) s.add(n);
    }
    return s;
  }

  bool _isActive(Map<String, dynamic> row) =>
      (row['status']?.toString() ?? '') == 'active';

  bool _isCompleted(Map<String, dynamic> row) =>
      (row['status']?.toString() ?? '') == 'completed' ||
      ((row['progress_percentage'] is num
              ? (row['progress_percentage'] as num).toInt()
              : int.tryParse(row['progress_percentage']?.toString() ?? '') ??
                    0) >=
          100);

  Future<void> _join(int id) async {
    setState(() => _joining.add(id));
    final ok = await FitnessContentService.joinChallenge(widget.token, id);
    if (!mounted) return;
    setState(() => _joining.remove(id));
    if (ok) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("You're in — keep it going! 🎯")),
        );
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not join. Try again.')),
      );
    }
  }

  Future<void> _leave(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave challenge?'),
        content: const Text('You can join again later from Discover.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _leaving.add(id));
    final ok = await FitnessContentService.leaveChallenge(widget.token, id);
    if (!mounted) return;
    setState(() => _leaving.remove(id));
    if (ok) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Challenge removed')));
      }
    }
  }

  void _applyChallengeProgress(int id, Map<String, dynamic> out) {
    final mine = (_data?['mine'] as List<dynamic>?) ?? [];
    final nextPct = out['progress_percentage'] is num
        ? (out['progress_percentage'] as num).round()
        : int.tryParse(out['progress_percentage']?.toString() ?? '') ?? 0;
    final status = out['status']?.toString() ?? 'active';
    final updated = mine.map((raw) {
      final m = Map<String, dynamic>.from(raw as Map);
      final cid = m['challenge_id'];
      final n = cid is num ? cid.toInt() : int.tryParse(cid?.toString() ?? '');
      if (n == id) {
        m['progress_percentage'] = nextPct.clamp(0, 100);
        m['status'] = status;
      }
      return m;
    }).toList();
    setState(() {
      _data = {...?_data, 'mine': updated};
    });
  }

  Future<void> _checkIn(int id) async {
    setState(() => _checkingIn.add(id));
    final out = await FitnessContentService.checkInChallenge(widget.token, id);
    if (!mounted) return;
    setState(() => _checkingIn.remove(id));
    if (out != null) {
      _applyChallengeProgress(id, out);
      final st = out['status']?.toString() ?? '';
      final pct = out['progress_percentage'] is num
          ? (out['progress_percentage'] as num).round()
          : int.tryParse(out['progress_percentage']?.toString() ?? '') ?? 0;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            st == 'completed'
                ? 'Challenge completed — great job!'
                : 'Progress updated — now at $pct%',
          ),
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not log today. Try again.')),
      );
    }
    await _load();
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW > 640;
    final hPad = isWide ? (screenW - 600) / 2 : 20.0;

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: Column(
          children: [
            // ── AppBar ──────────────────────────────────────────────────
            _AppBar(palette: p, tabController: _tabCtrl),

            // ── Content ─────────────────────────────────────────────────
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(color: _accentStart),
                    )
                  : _error != null
                  ? _ErrorView(palette: p, message: _error!, onRetry: _load)
                  : FadeTransition(
                      opacity: _fadeAnim,
                      child: TabBarView(
                        controller: _tabCtrl,
                        children: [
                          _DiscoverTab(
                            palette: p,
                            hPad: hPad,
                            all: (_data?['all'] as List?) ?? [],
                            joined: _joinedIds(),
                            joining: _joining,
                            onJoin: _join,
                          ),
                          _MyChallengesTab(
                            palette: p,
                            hPad: hPad,
                            mine: (_data?['mine'] as List?) ?? [],
                            isActive: _isActive,
                            isCompleted: _isCompleted,
                            leaving: _leaving,
                            checkingIn: _checkingIn,
                            onLeave: _leave,
                            onCheckIn: _checkIn,
                            onRefresh: _load,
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

// ─── AppBar ───────────────────────────────────────────────────────────────────

class _AppBar extends StatelessWidget {
  final _Palette palette;
  final TabController tabController;

  const _AppBar({required this.palette, required this.tabController});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Title row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: SizedBox(
              height: 64,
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
                      color: _colorAmber.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      color: _colorAmber,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Challenges',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Tab bar
          TabBar(
            controller: tabController,
            indicatorColor: _accentStart,
            indicatorWeight: 2.5,
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: Colors.transparent,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
            labelColor: _accentStart,
            unselectedLabelColor: p.textSecondary,
            tabs: const [
              Tab(text: 'Discover'),
              Tab(text: 'My Challenges'),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Discover tab ─────────────────────────────────────────────────────────────

class _DiscoverTab extends StatelessWidget {
  final _Palette palette;
  final double hPad;
  final List all;
  final Set<int> joined;
  final Set<int> joining;
  final void Function(int) onJoin;

  const _DiscoverTab({
    required this.palette,
    required this.hPad,
    required this.all,
    required this.joined,
    required this.joining,
    required this.onJoin,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    if (all.isEmpty) {
      return Center(
        child: Text(
          'No challenges in the catalog yet.',
          style: TextStyle(color: p.textSecondary, fontSize: 14),
        ),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 40),
      itemCount: all.length,
      itemBuilder: (_, i) {
        final c = Map<String, dynamic>.from(all[i] as Map);
        final raw = c['challenge_id'];
        final id = raw is num
            ? raw.toInt()
            : int.tryParse(raw?.toString() ?? '');
        if (id == null) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _DiscoverCard(
            palette: p,
            title: c['title']?.toString() ?? 'Challenge',
            description: c['description']?.toString() ?? '',
            days: c['duration_days'],
            alreadyJoined: joined.contains(id),
            busy: joining.contains(id),
            onJoin: joined.contains(id) ? null : () => onJoin(id),
          ),
        );
      },
    );
  }
}

// ─── My Challenges tab ────────────────────────────────────────────────────────

class _MyChallengesTab extends StatelessWidget {
  final _Palette palette;
  final double hPad;
  final List mine;
  final bool Function(Map<String, dynamic>) isActive;
  final bool Function(Map<String, dynamic>) isCompleted;
  final Set<int> leaving;
  final Set<int> checkingIn;
  final void Function(int) onLeave;
  final void Function(int) onCheckIn;
  final Future<void> Function() onRefresh;

  const _MyChallengesTab({
    required this.palette,
    required this.hPad,
    required this.mine,
    required this.isActive,
    required this.isCompleted,
    required this.leaving,
    required this.checkingIn,
    required this.onLeave,
    required this.onCheckIn,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    if (mine.isEmpty) {
      return Center(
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
                Icons.emoji_events_outlined,
                color: p.textCaption,
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              "You haven't joined any challenge yet.",
              style: TextStyle(color: p.textSecondary, fontSize: 14),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: _accentStart,
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 40),
        itemCount: mine.length,
        itemBuilder: (_, i) {
          final c = Map<String, dynamic>.from(mine[i] as Map);
          final raw = c['challenge_id'];
          final id = raw is num
              ? raw.toInt()
              : int.tryParse(raw?.toString() ?? '');
          if (id == null) return const SizedBox.shrink();

          final prog = _challengeProgressPct(c);
          final active = isActive(c);
          final done = isCompleted(c);

          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _MyChallengeCard(
              palette: p,
              title: c['title']?.toString() ?? 'Challenge',
              description: c['description']?.toString() ?? '',
              progress: prog,
              active: active,
              completed: done,
              busyLeave: leaving.contains(id),
              busyCheckIn: checkingIn.contains(id),
              onCheckIn: active && !done ? () => onCheckIn(id) : null,
              onLeave: () => onLeave(id),
            ),
          );
        },
      ),
    );
  }
}

// ─── Discover card ────────────────────────────────────────────────────────────

class _DiscoverCard extends StatefulWidget {
  final _Palette palette;
  final String title;
  final String description;
  final dynamic days;
  final bool alreadyJoined;
  final bool busy;
  final VoidCallback? onJoin;

  const _DiscoverCard({
    required this.palette,
    required this.title,
    required this.description,
    required this.days,
    required this.alreadyJoined,
    required this.busy,
    required this.onJoin,
  });

  @override
  State<_DiscoverCard> createState() => _DiscoverCardState();
}

class _DiscoverCardState extends State<_DiscoverCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press;

  @override
  void initState() {
    super.initState();
    _press = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.97,
      upperBound: 1.0,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final d = widget.days is num
        ? (widget.days as num).toInt()
        : int.tryParse('${widget.days}') ?? 0;

    return ScaleTransition(
      scale: _press,
      child: GestureDetector(
        onTapDown: (_) => _press.reverse(),
        onTapUp: (_) => _press.forward(),
        onTapCancel: () => _press.forward(),
        child: Container(
          padding: const EdgeInsets.all(18),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _colorAmber.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      color: _colorAmber,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (d > 0) ...[
                          const SizedBox(height: 4),
                          _Badge(label: '$d-Day Challenge', color: _colorTeal),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              // Description
              if (widget.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  widget.description,
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 13,
                    height: 1.55,
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Button
              widget.alreadyJoined
                  ? _JoinedButton(palette: p)
                  : _AccentButton(
                      label: 'Join challenge',
                      icon: Icons.add_rounded,
                      busy: widget.busy,
                      onPressed: widget.onJoin,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── My challenge card ────────────────────────────────────────────────────────

class _MyChallengeCard extends StatelessWidget {
  final _Palette palette;
  final String title;
  final String description;
  final int progress;
  final bool active;
  final bool completed;
  final bool busyLeave;
  final bool busyCheckIn;
  final VoidCallback? onCheckIn;
  final VoidCallback onLeave;

  const _MyChallengeCard({
    required this.palette,
    required this.title,
    required this.description,
    required this.progress,
    required this.active,
    required this.completed,
    required this.busyLeave,
    required this.busyCheckIn,
    this.onCheckIn,
    required this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? _accentStart.withValues(alpha: 0.30) : p.divider,
          width: active ? 1.5 : 0.5,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title + status badge
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: active
                      ? _accentStart.withValues(alpha: 0.12)
                      : p.iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.emoji_events_rounded,
                  color: active ? _accentStart : p.textCaption,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _StatusBadge(palette: p, active: active, completed: completed),
            ],
          ),

          // Description
          if (description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Progress bar
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('prog-$progress'),
                    tween: Tween(begin: 0, end: progress / 100.0),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOut,
                    builder: (_, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 8,
                      backgroundColor: p.divider,
                      color: active ? _accentStart : p.textCaption,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$progress%',
                style: TextStyle(
                  color: active ? _accentStart : p.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          if (active || completed) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                if (active && onCheckIn != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: busyCheckIn ? null : onCheckIn,
                      icon: busyCheckIn
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Log today'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _accentStart,
                        side: BorderSide(
                          color: _accentStart.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ),
                if (active && onCheckIn != null) const SizedBox(width: 8),
                TextButton(
                  onPressed: busyLeave ? null : onLeave,
                  child: busyLeave
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          'Leave',
                          style: TextStyle(
                            color: _colorRed.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ],
            ),
            if (active)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Progress also updates when you log workouts, meals, water, or steps.',
                  style: TextStyle(
                    color: p.textCaption,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ─── Status badge ─────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final _Palette palette;
  final bool active;
  final bool completed;

  const _StatusBadge({
    required this.palette,
    required this.active,
    required this.completed,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final color = completed
        ? _colorGreen
        : active
        ? _accentStart
        : p.textCaption;
    final label = completed
        ? 'DONE'
        : active
        ? 'ACTIVE'
        : 'PAUSED';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 6, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Badge ────────────────────────────────────────────────────────────────────

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 0.5),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

// ─── Accent button ────────────────────────────────────────────────────────────

class _AccentButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool busy;
  final VoidCallback? onPressed;

  const _AccentButton({
    required this.label,
    required this.icon,
    required this.busy,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: busy ? null : onPressed,
      child: Container(
        width: double.infinity,
        height: 48,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: onPressed != null && !busy
                ? [_accentStart, _accentEnd]
                : [Colors.grey.shade400, Colors.grey.shade500],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: (onPressed != null && !busy)
              ? [
                  BoxShadow(
                    color: _accentStart.withValues(alpha: 0.30),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: Colors.white, size: 17),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ─── Joined button ────────────────────────────────────────────────────────────

class _JoinedButton extends StatelessWidget {
  final _Palette palette;
  const _JoinedButton({required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      width: double.infinity,
      height: 48,
      decoration: BoxDecoration(
        color: _colorGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _colorGreen.withValues(alpha: 0.30),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle_rounded, color: _colorGreen, size: 17),
          const SizedBox(width: 7),
          Text(
            'Joined',
            style: TextStyle(
              color: _colorGreen,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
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
          Text(message, style: TextStyle(color: p.textSecondary, fontSize: 14)),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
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
    );
  }
}
