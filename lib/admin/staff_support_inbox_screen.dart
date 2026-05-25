import 'package:flutter/material.dart';

import '../../services/admin_api_service.dart';
import '../../theme/finesse_brand.dart';
import '../../widgets/finesse_screen_chrome.dart';
import '../../widgets/support_video_call.dart';
import 'admin_ui_shared.dart';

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
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: adminScaffoldBg(context),
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: FinesseScreenChrome.heroAppBarDecoration(context),
        ),
        title: const Text(
          'Support inbox',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          PopupMenuButton<String>(
            color: scheme.surfaceContainerHigh,
            onSelected: (v) {
              setState(() => _status = v);
              _load();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'open', child: Text('Open')),
              PopupMenuItem(value: 'closed', child: Text('Closed')),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _status.toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _err != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _err!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: scheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          : _threads.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.inbox_rounded,
                    size: 48,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No $_status conversations',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: _threads.length,
                itemBuilder: (_, i) {
                  final t = Map<String, dynamic>.from(_threads[i] as Map);
                  return _ThreadCard(
                    thread: t,
                    onTap: () async {
                      final id = (t['thread_id'] as num?)?.toInt() ?? 0;
                      final title =
                          (t['subject']?.toString().trim().isNotEmpty ?? false)
                          ? t['subject'].toString()
                          : 'Ticket #$id';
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
    );
  }
}

class _ThreadCard extends StatelessWidget {
  final Map<String, dynamic> thread;
  final VoidCallback onTap;

  const _ThreadCard({required this.thread, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final role = (thread['target_role'] ?? '').toString();
    final id = (thread['thread_id'] as num?)?.toInt() ?? 0;
    final title = (thread['subject']?.toString().trim().isNotEmpty ?? false)
        ? thread['subject'].toString()
        : 'Ticket #$id';

    Color roleColor;
    IconData roleIcon;
    switch (role) {
      case 'coach':
        roleColor = const Color(0xFF10B981);
        roleIcon = Icons.fitness_center_rounded;
        break;
      case 'nutritionist':
        roleColor = const Color(0xFFF59E0B);
        roleIcon = Icons.restaurant_menu_rounded;
        break;
      default:
        roleColor = FinesseBrand.accent;
        roleIcon = Icons.admin_panel_settings_rounded;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(roleIcon, color: roleColor, size: 22),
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
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${thread['user_name'] ?? 'User'} · $role',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (thread['last_message'] ?? '').toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.3,
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
  bool _loading = true;
  bool _sending = false;
  bool _videoLoading = false;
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
    if (_videoLoading ||
        (_thread?['status'] ?? 'open').toString() == 'closed') {
      return;
    }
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
        SnackBar(content: Text(e.message), behavior: SnackBarBehavior.floating),
      );
    } finally {
      if (mounted) setState(() => _videoLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = (_thread?['status'] ?? 'open').toString().toLowerCase();
    final isClosed = status == 'closed';

    return Scaffold(
      backgroundColor: adminScaffoldBg(context),
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: FinesseScreenChrome.heroAppBarDecoration(context),
        ),
        title: Text(
          widget.title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        actions: [
          if (!isClosed)
            SupportVideoCallButton(
              loading: _videoLoading,
              onPressed: _startVideoCall,
            ),
          if (_thread != null)
            TextButton(
              onPressed: _toggleStatus,
              child: Text(
                status == 'open' ? 'Close' : 'Re-open',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_thread != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    padding: const EdgeInsets.all(12),
                    decoration: adminPanelDecoration(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_thread!['user_name'] ?? 'User'}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                        Text(
                          '${_thread!['user_email'] ?? ''} · ${_thread!['target_role']}',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    itemCount: _messages.length,
                    itemBuilder: (_, i) {
                      final m = Map<String, dynamic>.from(_messages[i] as Map);
                      final senderRole = (m['sender_role'] ?? '').toString();
                      final staff =
                          senderRole == 'admin' ||
                          senderRole == 'coach' ||
                          senderRole == 'nutritionist';
                      return Align(
                        alignment: staff
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          constraints: const BoxConstraints(maxWidth: 300),
                          decoration: BoxDecoration(
                            gradient: staff
                                ? const LinearGradient(
                                    colors: [
                                      FinesseBrand.tealDeep,
                                      FinesseBrand.accent,
                                    ],
                                  )
                                : null,
                            color: staff
                                ? null
                                : scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: Radius.circular(staff ? 16 : 4),
                              bottomRight: Radius.circular(staff ? 4 : 16),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (m['body'] ?? '').toString(),
                                style: TextStyle(
                                  color: staff
                                      ? Colors.white
                                      : scheme.onSurface,
                                  fontSize: 14,
                                  height: 1.35,
                                ),
                              ),
                              if (messageHasVideoCallLink(
                                (m['body'] ?? '').toString(),
                              ))
                                SupportVideoJoinChip(
                                  joinUrl: extractVideoCallUrl(
                                    (m['body'] ?? '').toString(),
                                  )!,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ctrl,
                            minLines: 1,
                            maxLines: 4,
                            decoration: InputDecoration(
                              hintText: 'Write a reply…',
                              filled: true,
                              fillColor: scheme.surfaceContainerLow,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _sending ? null : _send,
                          style: FilledButton.styleFrom(
                            backgroundColor: FinesseBrand.accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _sending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 20),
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
