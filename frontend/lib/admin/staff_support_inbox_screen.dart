import 'package:flutter/material.dart';

import '../../services/admin_api_service.dart';
import '../../theme/finesse_brand.dart';
import '../../services/subscription_service.dart';
import '../../widgets/finesse_screen_chrome.dart';
import '../../widgets/support_video_call.dart';
import 'admin_ui_shared.dart';

// ─── Accent (matches HomeScreen) ─────────────────────────────────────────────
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
  late final AnimationController _press;

  @override
  void initState() {
    super.initState();
    _press = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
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
    final hc = widget.hoverColor ?? _accentStart.withValues(alpha: 0.06);
    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: ScaleTransition(
        scale: _press,
        child: GestureDetector(
          onTapDown: (_) => _press.reverse(),
          onTapUp: (_) {
            _press.forward();
            widget.onTap?.call();
          },
          onTapCancel: () => _press.forward(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: _hovered && widget.onTap != null ? hc : Colors.transparent,
              borderRadius: widget.borderRadius,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// ─── Card decoration ──────────────────────────────────────────────────────────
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

// ─── Top bar (shared pattern) ─────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final String title, subtitle;
  final List<Widget> actions;
  const _TopBar({
    required this.title,
    required this.subtitle,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Container(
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
              _Tappable(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 16,
                    color: p.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: p.textCaption,
                      ),
                    ),
                  ],
                ),
              ),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Loading / Error (matches HomeScreen pattern) ─────────────────────────────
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
            "Loading conversations…",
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

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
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
              error,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 20),
            _Tappable(
              onTap: onRetry,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 11,
                  horizontal: 24,
                ),
                decoration: BoxDecoration(
                  color: _accentStart,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded, size: 18, color: Colors.white),
                    SizedBox(width: 6),
                    Text(
                      "Retry",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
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

// ─── Role helpers ─────────────────────────────────────────────────────────────
Color _roleColor(String role) {
  switch (role) {
    case 'coach':
      return const Color(0xFF10B981);
    case 'nutritionist':
      return const Color(0xFFF59E0B);
    default:
      return _accentStart;
  }
}

IconData _roleIcon(String role) {
  switch (role) {
    case 'coach':
      return Icons.fitness_center_rounded;
    case 'nutritionist':
      return Icons.restaurant_menu_rounded;
    default:
      return Icons.admin_panel_settings_rounded;
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// INBOX SCREEN
// ═══════════════════════════════════════════════════════════════════════════════

class StaffSupportInboxScreen extends StatefulWidget {
  final String token;
  final String viewerRole;
  const StaffSupportInboxScreen({
    super.key,
    required this.token,
    required this.viewerRole,
  });

  @override
  State<StaffSupportInboxScreen> createState() =>
      _StaffSupportInboxScreenState();
}

class _StaffSupportInboxScreenState extends State<StaffSupportInboxScreen> {
  bool _loading = true;
  String? _err;
  List<dynamic> _threads = [];
  String _status = 'open';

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
      final role = widget.viewerRole.toLowerCase();
      final target = role == 'admin' ? null : role;
      final out = await AdminApiService.fetchSupportThreads(
        widget.token,
        targetRole: target,
        status: _status,
      );
      if (!mounted) return;
      setState(() {
        _threads = (out['threads'] as List?) ?? [];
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
    final isOpen = _status == 'open';

    return Scaffold(
      backgroundColor: p.scaffold,
      body: Column(
        children: [
          // ── Top bar ──────────────────────────────────────────────────────────
          _TopBar(
            title: "Support Inbox",
            subtitle: "Staff · ${widget.viewerRole}",
            actions: [
              // Status toggle pill
              _Tappable(
                onTap: () {
                  setState(() => _status = isOpen ? 'closed' : 'open');
                  _load();
                },
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isOpen
                        ? _accentStart.withValues(alpha: 0.12)
                        : p.iconBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isOpen
                          ? _accentStart.withValues(alpha: 0.35)
                          : p.divider,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isOpen
                              ? const Color(0xFF22C55E)
                              : p.textCaption,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isOpen ? "OPEN" : "CLOSED",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isOpen ? _accentStart : p.textCaption,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Refresh
              _Tappable(
                onTap: _load,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: p.textSecondary,
                  ),
                ),
              ),
            ],
          ),

          // ── Body ─────────────────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? _LoadingView()
                : _err != null
                ? _ErrorView(error: _err!, onRetry: _load)
                : _threads.isEmpty
                ? _buildEmpty(p)
                : RefreshIndicator(
                    color: _accentStart,
                    onRefresh: _load,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      itemCount: _threads.length,
                      itemBuilder: (_, i) {
                        final t = Map<String, dynamic>.from(_threads[i] as Map);
                        final id = (t['thread_id'] as num?)?.toInt() ?? 0;
                        final title =
                            (t['subject']?.toString().trim().isNotEmpty ??
                                false)
                            ? t['subject'].toString()
                            : 'Ticket #$id';
                        return _ThreadCard(
                          thread: t,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => _StaffThreadDetailScreen(
                                  token: widget.token,
                                  threadId: id,
                                  title: title,
                                ),
                              ),
                            );
                            _load();
                          },
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(_Palette p) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: p.iconBg,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(Icons.inbox_rounded, size: 32, color: p.textCaption),
        ),
        const SizedBox(height: 14),
        Text(
          "No $_status conversations",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _status == 'open'
              ? "All caught up! Switch to Closed to review past tickets."
              : "No closed conversations yet.",
          style: TextStyle(fontSize: 12, color: p.textCaption),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

// ─── Thread card ──────────────────────────────────────────────────────────────
class _ThreadCard extends StatelessWidget {
  final Map<String, dynamic> thread;
  final VoidCallback onTap;
  const _ThreadCard({required this.thread, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final role = (thread['target_role'] ?? '').toString();
    final id = (thread['thread_id'] as num?)?.toInt() ?? 0;
    final title = (thread['subject']?.toString().trim().isNotEmpty ?? false)
        ? thread['subject'].toString()
        : 'Ticket #$id';
    final rc = _roleColor(role);
    final ri = _roleIcon(role);
    final last = (thread['last_message'] ?? '').toString();
    final uname = (thread['user_name'] ?? 'User').toString();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _Tappable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        hoverColor: rc.withValues(alpha: 0.06),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.divider, width: 0.5),
            boxShadow: p.isDark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Row(
            children: [
              // Role icon
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: rc.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: rc.withValues(alpha: 0.22)),
                ),
                child: Icon(ri, color: rc, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: p.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          uname,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: p.textSecondary,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Container(
                            width: 3,
                            height: 3,
                            decoration: BoxDecoration(
                              color: p.textCaption,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: rc.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            role,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: rc,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (last.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        last,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.3,
                          color: p.textCaption,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, size: 20, color: p.textCaption),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// THREAD DETAIL SCREEN
// ═══════════════════════════════════════════════════════════════════════════════

class _StaffThreadDetailScreen extends StatefulWidget {
  final String token;
  final int threadId;
  final String title;
  const _StaffThreadDetailScreen({
    required this.token,
    required this.threadId,
    required this.title,
  });

  @override
  State<_StaffThreadDetailScreen> createState() =>
      _StaffThreadDetailScreenState();
}

class _StaffThreadDetailScreenState extends State<_StaffThreadDetailScreen> {
  final _ctrl = TextEditingController();
  bool _loading = true, _sending = false, _videoLoading = false;
  Map<String, dynamic>? _thread;
  List<dynamic> _messages = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final out = await AdminApiService.fetchSupportThreadMessages(
      widget.token,
      widget.threadId,
    );
    if (!mounted) return;
    setState(() {
      _thread = out['thread'] is Map
          ? Map<String, dynamic>.from(out['thread'] as Map)
          : null;
      _messages = (out['messages'] as List?) ?? [];
      _loading = false;
    });
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await AdminApiService.sendSupportThreadMessage(
        widget.token,
        widget.threadId,
        text,
      );
      _ctrl.clear();
      await _load();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleStatus() async {
    final current = (_thread?['status'] ?? 'open').toString().toLowerCase();
    final next = current == 'open' ? 'closed' : 'open';
    await AdminApiService.setSupportThreadStatus(
      widget.token,
      widget.threadId,
      next,
    );
    _load();
  }

  Future<void> _startVideoCall() async {
    if (_videoLoading || (_thread?['status'] ?? 'open').toString() == 'closed')
      return;
    setState(() => _videoLoading = true);
    try {
      final out = await AdminApiService.createSupportVideoCall(
        widget.token,
        widget.threadId,
      );
      final meeting = out['meeting'] is Map
          ? Map<String, dynamic>.from(out['meeting'] as Map)
          : <String, dynamic>{};
      final joinUrl = meeting['joinUrl']?.toString();
      if (!mounted) return;
      showVideoCallSnackBar(context, reused: out['reused'] == true);
      if (joinUrl != null && joinUrl.isNotEmpty) {
        await launchVideoCallUrl(joinUrl);
      }
      await _load();
    } on AdminApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
    } finally {
      if (mounted) setState(() => _videoLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final status = (_thread?['status'] ?? 'open').toString().toLowerCase();
    final isClosed = status == 'closed';

    return Scaffold(
      backgroundColor: p.scaffold,
      body: Column(
        children: [
          // ── Top bar ────────────────────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              color: p.appBar,
              border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    _Tappable(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: p.iconBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 16,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: p.textPrimary,
                              letterSpacing: -0.3,
                            ),
                          ),
                          Text(
                            isClosed ? "Closed" : "Open · Support thread",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isClosed
                                  ? const Color(0xFFEF4444)
                                  : const Color(0xFF22C55E),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Video call button
                    if (!isClosed)
                      _Tappable(
                        onTap: _startVideoCall,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF06B6D4,
                            ).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(
                                0xFF06B6D4,
                              ).withValues(alpha: 0.30),
                            ),
                          ),
                          child: _videoLoading
                              ? const Padding(
                                  padding: EdgeInsets.all(9),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF06B6D4),
                                  ),
                                )
                              : const Icon(
                                  Icons.videocam_outlined,
                                  size: 18,
                                  color: Color(0xFF06B6D4),
                                ),
                        ),
                      ),
                    if (!isClosed) const SizedBox(width: 8),
                    // Close / Re-open
                    if (_thread != null)
                      _Tappable(
                        onTap: _toggleStatus,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isClosed
                                ? const Color(
                                    0xFF22C55E,
                                  ).withValues(alpha: 0.12)
                                : const Color(
                                    0xFFEF4444,
                                  ).withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isClosed
                                  ? const Color(
                                      0xFF22C55E,
                                    ).withValues(alpha: 0.30)
                                  : const Color(
                                      0xFFEF4444,
                                    ).withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            isClosed ? "Re-open" : "Close",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: isClosed
                                  ? const Color(0xFF22C55E)
                                  : const Color(0xFFEF4444),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // ── Body ──────────────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? _LoadingView()
                : Column(
                    children: [
                      // User info strip
                      if (_thread != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: p.card,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: p.divider, width: 0.5),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [_accentStart, _accentEnd],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Center(
                                    child: Text(
                                      ((_thread!['user_name']?.toString() ??
                                                      '?')
                                                  .isNotEmpty
                                              ? _thread!['user_name']
                                                    .toString()[0]
                                              : '?')
                                          .toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _thread!['user_name']?.toString() ??
                                            'User',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: p.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        '${_thread!['user_email'] ?? ''}'
                                        '${(_thread!['target_role'] ?? '').toString().isNotEmpty ? ' · ${_thread!['target_role']}' : ''}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: p.textCaption,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Status pill
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isClosed
                                        ? p.iconBg
                                        : const Color(
                                            0xFF22C55E,
                                          ).withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    status.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: isClosed
                                          ? p.textCaption
                                          : const Color(0xFF22C55E),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Messages
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          itemCount: _messages.length,
                          itemBuilder: (_, i) {
                            final m = Map<String, dynamic>.from(
                              _messages[i] as Map,
                            );
                            final senderRole = (m['sender_role'] ?? '')
                                .toString();
                            final staff =
                                senderRole == 'admin' ||
                                senderRole == 'coach' ||
                                senderRole == 'nutritionist';
                            return _MessageBubble(
                              body: (m['body'] ?? '').toString(),
                              isStaff: staff,
                            );
                          },
                        ),
                      ),

                      // Input bar
                      SafeArea(
                        top: false,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                          decoration: BoxDecoration(
                            color: p.appBar,
                            border: Border(
                              top: BorderSide(color: p.divider, width: 0.5),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: p.iconBg,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: p.divider),
                                  ),
                                  child: TextField(
                                    controller: _ctrl,
                                    minLines: 1,
                                    maxLines: 4,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: p.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Write a reply…',
                                      hintStyle: TextStyle(
                                        fontSize: 14,
                                        color: p.textCaption,
                                      ),
                                      border: InputBorder.none,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Send button
                              _Tappable(
                                onTap: _sending ? null : _send,
                                borderRadius: BorderRadius.circular(14),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [_accentStart, _accentEnd],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      BoxShadow(
                                        color: _accentStart.withValues(
                                          alpha: 0.30,
                                        ),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: _sending
                                      ? const Padding(
                                          padding: EdgeInsets.all(13),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.send_rounded,
                                          size: 20,
                                          color: Colors.white,
                                        ),
                                ),
                              ),
                            ],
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

// ─── Message bubble ───────────────────────────────────────────────────────────
class _MessageBubble extends StatelessWidget {
  final String body;
  final bool isStaff;
  const _MessageBubble({required this.body, required this.isStaff});

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Align(
      alignment: isStaff ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(
          gradient: isStaff
              ? const LinearGradient(
                  colors: [_accentStart, _accentEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isStaff ? null : p.iconBg,
          border: isStaff ? null : Border.all(color: p.divider, width: 0.5),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isStaff ? 16 : 4),
            bottomRight: Radius.circular(isStaff ? 4 : 16),
          ),
          boxShadow: isStaff
              ? [
                  BoxShadow(
                    color: _accentStart.withValues(alpha: 0.20),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              body,
              style: TextStyle(
                color: isStaff ? Colors.white : p.textPrimary,
                fontSize: 14,
                height: 1.35,
              ),
            ),
            if (messageHasVideoCallLink(body))
              SupportVideoJoinChip(joinUrl: extractVideoCallUrl(body)!),
          ],
        ),
      ),
    );
  }
}
