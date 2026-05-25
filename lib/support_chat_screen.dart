import 'package:flutter/material.dart';

import '../services/support_chat_api.dart';
import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';
import '../widgets/support_video_call.dart';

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

// ─── Role helpers ─────────────────────────────────────────────────────────────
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

String _roleLabel(String role) {
  switch (role) {
    case 'coach':
      return 'Coach';
    case 'nutritionist':
      return 'Nutritionist';
    default:
      return 'Admin';
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// SupportChatScreen — thread list
// ═════════════════════════════════════════════════════════════════════════════
class SupportChatScreen extends StatefulWidget {
  final String token;
  const SupportChatScreen({super.key, required this.token});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  List<dynamic> _threads = [];
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _loadThreads();
  }

  Future<void> _loadThreads() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final out = await SupportChatApi.fetchThreads(widget.token);
      if (!mounted) return;
      setState(() {
        _threads = (out['threads'] as List?) ?? [];
        _loading = false;
      });
    } on SupportChatApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _newThread() async {
    final p = _Palette.of(context);
    String target = 'coach';
    final subjectCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final sw = MediaQuery.of(ctx).size.width;
        final dialogWidth = sw > 600 ? 480.0 : sw * 0.90;
        return Dialog(
          backgroundColor: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          insetPadding: EdgeInsets.symmetric(
            horizontal: (sw - dialogWidth) / 2,
            vertical: 32,
          ),

          child: _NewThreadDialog(
            palette: p,
            initialTarget: target,
            subjectCtrl: subjectCtrl,
            bodyCtrl: bodyCtrl,
            onTargetChanged: (v) => target = v,
          ),
        );
      },
    );

    if (ok != true || !mounted) return;
    final text = bodyCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Message is required')));
      return;
    }
    try {
      await SupportChatApi.createThread(
        widget.token,
        targetRole: target,
        subject: subjectCtrl.text.trim(),
        message: text,
      );
      _loadThreads();
    } on SupportChatApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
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
        child: Column(
          children: [
            // ── AppBar ─────────────────────────────────────────────────────
            _AppBar(
              palette: p,
              title: 'Support chat',
              subtitle: 'Talk to Coach, Nutritionist or Admin',
              loading: _loading,
              onBack: () => Navigator.maybePop(context),
              onRefresh: _loadThreads,
            ),

            // ── Body ───────────────────────────────────────────────────────
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: _accentStart),
                    )
                  : _err != null
                  ? _ErrorState(
                      palette: p,
                      message: _err!,
                      onRetry: _loadThreads,
                    )
                  : _threads.isEmpty
                  ? _EmptyState(palette: p, onNew: _newThread)
                  : RefreshIndicator(
                      color: _accentStart,
                      backgroundColor: p.card,
                      onRefresh: _loadThreads,
                      child: ListView.separated(
                        padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 100),
                        itemCount: _threads.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final t = Map<String, dynamic>.from(
                            _threads[i] as Map,
                          );
                          final id = (t['thread_id'] as num?)?.toInt() ?? 0;
                          final role = (t['target_role'] ?? 'coach').toString();
                          final status = (t['status'] ?? 'open').toString();
                          final title =
                              (t['subject']?.toString().trim().isNotEmpty ??
                                  false)
                              ? t['subject'].toString()
                              : 'Conversation #$id';
                          final last = (t['last_message'] ?? '').toString();

                          return _ThreadCard(
                            palette: p,
                            title: title,
                            role: role,
                            status: status,
                            lastMsg: last,
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => _SupportThreadScreen(
                                    token: widget.token,
                                    threadId: id,
                                    title: title,
                                  ),
                                ),
                              );
                              _loadThreads();
                            },
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),

      // ── FAB ──────────────────────────────────────────────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newThread,
        backgroundColor: _accentStart,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.add_comment_outlined),
        label: const Text(
          'New chat',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

// ─── Thread card (SettingsCard style) ────────────────────────────────────────
class _ThreadCard extends StatelessWidget {
  final _Palette palette;
  final String title, role, status, lastMsg;
  final VoidCallback onTap;

  const _ThreadCard({
    required this.palette,
    required this.title,
    required this.role,
    required this.status,
    required this.lastMsg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final color = _roleColor(role);
    final isClosed = status == 'closed';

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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Icon chip
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(_roleIcon(role), color: color, size: 21),
                ),
                const SizedBox(width: 14),
                // Text
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Status pill
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isClosed
                                  ? p.iconBg
                                  : const Color(
                                      0xFF10B981,
                                    ).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isClosed
                                    ? p.textCaption
                                    : const Color(0xFF10B981),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _roleLabel(role),
                        style: TextStyle(
                          fontSize: 11,
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (lastMsg.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          lastMsg,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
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
    );
  }
}

// ─── New thread dialog ────────────────────────────────────────────────────────
class _NewThreadDialog extends StatefulWidget {
  final _Palette palette;
  final String initialTarget;
  final TextEditingController subjectCtrl;
  final TextEditingController bodyCtrl;
  final ValueChanged<String> onTargetChanged;

  const _NewThreadDialog({
    required this.palette,
    required this.initialTarget,
    required this.subjectCtrl,
    required this.bodyCtrl,
    required this.onTargetChanged,
  });

  @override
  State<_NewThreadDialog> createState() => _NewThreadDialogState();
}

class _NewThreadDialogState extends State<_NewThreadDialog> {
  late String _target;

  @override
  void initState() {
    super.initState();
    _target = widget.initialTarget;
  }

  InputDecoration _deco(_Palette p, String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(color: p.textSecondary),
      filled: true,
      fillColor: p.isDark ? const Color(0xFF252535) : const Color(0xFFF0F0F5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: p.divider, width: 0.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _accentStart, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return IntrinsicHeight(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Start new chat',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 16),

            // Contact dropdown
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: p.isDark
                    ? const Color(0xFF252535)
                    : const Color(0xFFF0F0F5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.divider, width: 0.5),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _target,
                  isExpanded: true,
                  dropdownColor: p.card,
                  style: TextStyle(color: p.textPrimary, fontSize: 14),
                  icon: Icon(
                    Icons.expand_more_rounded,
                    color: p.textSecondary,
                    size: 18,
                  ),
                  items: [
                    _dropItem(
                      p,
                      'coach',
                      'Coach',
                      Icons.fitness_center_rounded,
                    ),
                    _dropItem(
                      p,
                      'nutritionist',
                      'Nutritionist',
                      Icons.restaurant_menu_rounded,
                    ),
                    _dropItem(
                      p,
                      'admin',
                      'Admin',
                      Icons.admin_panel_settings_rounded,
                    ),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _target = v);
                    widget.onTargetChanged(v);
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: widget.subjectCtrl,
              style: TextStyle(color: p.textPrimary),
              decoration: _deco(p, 'Subject', hint: 'Optional'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: widget.bodyCtrl,
              minLines: 3,
              maxLines: 6,
              style: TextStyle(color: p.textPrimary),
              decoration: _deco(p, 'Message', hint: 'Required'),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.textSecondary,
                      side: BorderSide(color: p.divider, width: 0.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: _accentStart,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text(
                      'Send',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  DropdownMenuItem<String> _dropItem(
    _Palette p,
    String val,
    String label,
    IconData icon,
  ) {
    return DropdownMenuItem(
      value: val,
      child: Row(
        children: [
          Icon(icon, size: 18, color: _roleColor(val)),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: p.textPrimary, fontSize: 14)),
        ],
      ),
    );
  }
}

// ─── Empty & error states ─────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final _Palette palette;
  final VoidCallback onNew;
  const _EmptyState({required this.palette, required this.onNew});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: _accentStart.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                color: _accentStart,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No conversations yet',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap + New chat to start a conversation with your coach, nutritionist, or admin.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: p.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final _Palette palette;
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({
    required this.palette,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, color: p.textCaption, size: 40),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: _accentStart,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Retry',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── AppBar widget (shared style) ─────────────────────────────────────────────
class _AppBar extends StatelessWidget {
  final _Palette palette;
  final String title, subtitle;
  final bool loading;
  final bool videoLoading;
  final bool showVideo;
  final VoidCallback onBack, onRefresh;
  final VoidCallback? onVideoCall;

  const _AppBar({
    required this.palette,
    required this.title,
    required this.subtitle,
    required this.loading,
    required this.onBack,
    required this.onRefresh,
    this.videoLoading = false,
    this.showVideo = true,
    this.onVideoCall,
  });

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
                  title,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: p.textCaption,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (showVideo && onVideoCall != null && !isClosedSubtitle(subtitle))
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SupportVideoCallButton(
                loading: videoLoading,
                enabled: !loading,
                onPressed: onVideoCall!,
              ),
            ),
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
}

bool isClosedSubtitle(String subtitle) =>
    subtitle.toUpperCase().contains('CLOSED');

// ═════════════════════════════════════════════════════════════════════════════
// _SupportThreadScreen — individual thread / chat view
// ═════════════════════════════════════════════════════════════════════════════
class _SupportThreadScreen extends StatefulWidget {
  final String token;
  final int threadId;
  final String title;
  const _SupportThreadScreen({
    required this.token,
    required this.threadId,
    required this.title,
  });

  @override
  State<_SupportThreadScreen> createState() => _SupportThreadScreenState();
}

class _SupportThreadScreenState extends State<_SupportThreadScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _loading = true;
  bool _sending = false;
  bool _videoLoading = false;
  List<dynamic> _messages = [];
  String? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final out = await SupportChatApi.fetchThreadMessages(
        widget.token,
        widget.threadId,
      );
      if (!mounted) return;
      setState(() {
        _messages = (out['messages'] as List?) ?? [];
        final thread = out['thread'];
        _status = thread is Map ? thread['status']?.toString() : null;
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _scrollToBottom() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    await SupportChatApi.sendThreadMessage(widget.token, widget.threadId, text);
    _msgCtrl.clear();
    setState(() => _sending = false);
    await _load();
  }

  Future<void> _startVideoCall() async {
    if (_videoLoading || _status == 'closed') return;
    setState(() => _videoLoading = true);
    try {
      final out = await SupportChatApi.createVideoCall(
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
    } on SupportChatApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), behavior: SnackBarBehavior.floating),
      );
    } finally {
      if (mounted) setState(() => _videoLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final isClosed = _status == 'closed';

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: Column(
          children: [
            // ── AppBar ───────────────────────────────────────────────────
            _AppBar(
              palette: p,
              title: widget.title,
              subtitle: _status != null
                  ? 'Status: ${_status!.toUpperCase()}'
                  : 'Conversation',
              loading: _loading,
              videoLoading: _videoLoading,
              showVideo: !isClosed,
              onVideoCall: isClosed ? null : _startVideoCall,
              onBack: () => Navigator.maybePop(context),
              onRefresh: _load,
            ),

            // ── Status banner (closed only) ──────────────────────────────
            if (isClosed)
              Container(
                width: double.infinity,
                color: p.isDark
                    ? const Color(0xFF2A1A1A)
                    : const Color(0xFFFEF2F2),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 15,
                      color: p.isDark
                          ? const Color(0xFFFF6B6B)
                          : const Color(0xFFD93025),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'This conversation is closed',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.isDark
                            ? const Color(0xFFFF6B6B)
                            : const Color(0xFFD93025),
                      ),
                    ),
                  ],
                ),
              ),

            // ── Messages ─────────────────────────────────────────────────
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: _accentStart),
                    )
                  : _messages.isEmpty
                  ? Center(
                      child: Text(
                        'No messages yet',
                        style: TextStyle(color: p.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      itemCount: _messages.length,
                      itemBuilder: (_, i) {
                        final m = Map<String, dynamic>.from(
                          _messages[i] as Map,
                        );
                        final sender = (m['sender_role'] ?? 'user').toString();
                        final mine = sender == 'user';
                        final body = (m['body'] ?? '').toString();
                        return _MessageBubble(
                          palette: p,
                          sender: sender,
                          body: body,
                          mine: mine,
                        );
                      },
                    ),
            ),

            // ── Input bar ────────────────────────────────────────────────
            if (!isClosed)
              _InputBar(
                palette: p,
                ctrl: _msgCtrl,
                sending: _sending,
                onSend: _send,
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Message bubble ───────────────────────────────────────────────────────────
class _MessageBubble extends StatelessWidget {
  final _Palette palette;
  final String sender, body;
  final bool mine;

  const _MessageBubble({
    required this.palette,
    required this.sender,
    required this.body,
    required this.mine,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;

    // Mine = accent tint; theirs = card
    final bgColor = mine
        ? _accentStart.withValues(alpha: p.isDark ? 0.18 : 0.1)
        : p.card;
    final borderColor = mine ? _accentStart.withValues(alpha: 0.25) : p.divider;

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: const BoxConstraints(maxWidth: 300),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
          border: Border.all(color: borderColor, width: 0.5),
          boxShadow: p.isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sender label
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!mine)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(
                      _roleIcon(sender),
                      size: 12,
                      color: _roleColor(sender),
                    ),
                  ),
                Text(
                  mine ? 'You' : _roleLabel(sender),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: mine
                        ? _accentEnd.withValues(alpha: 0.7)
                        : _roleColor(sender),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              body,
              style: TextStyle(fontSize: 14, color: p.textPrimary, height: 1.4),
            ),
            if (messageHasVideoCallLink(body)) ...[
              SupportVideoJoinChip(joinUrl: extractVideoCallUrl(body)!),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Input bar ────────────────────────────────────────────────────────────────
class _InputBar extends StatelessWidget {
  final _Palette palette;
  final TextEditingController ctrl;
  final bool sending;
  final VoidCallback onSend;

  const _InputBar({
    required this.palette,
    required this.ctrl,
    required this.sending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      color: p.appBar,
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        MediaQuery.paddingOf(context).bottom + 10,
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: ctrl,
              minLines: 1,
              maxLines: 4,
              style: TextStyle(color: p.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Write a message...',
                hintStyle: TextStyle(color: p.textCaption),
                filled: true,
                fillColor: p.isDark
                    ? const Color(0xFF252535)
                    : const Color(0xFFF0F0F5),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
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
              ),
              onSubmitted: (_) => onSend(),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: sending ? null : onSend,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_accentStart, _accentEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: sending
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
