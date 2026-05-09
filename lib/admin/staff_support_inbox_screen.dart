import 'package:flutter/material.dart';

import '../../services/admin_api_service.dart';
import '../../theme/finesse_brand.dart';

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
  String _status = "open";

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
      final target = role == "admin" ? null : role;
      final out = await AdminApiService.fetchSupportThreads(
        widget.token,
        targetRole: target,
        status: _status,
      );
      if (!mounted) return;
      setState(() {
        _threads = (out["threads"] as List?) ?? [];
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
      appBar: AppBar(
        title: const Text("Support inbox"),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: FinesseBrand.gradientHero),
        ),
        foregroundColor: Colors.white,
        backgroundColor: FinesseBrand.slate,
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              setState(() => _status = v);
              _load();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: "open", child: Text("Open")),
              PopupMenuItem(value: "closed", child: Text("Closed")),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                child: Text(
                  _status.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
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
                padding: const EdgeInsets.all(20),
                child: Text(_err!),
              ),
            )
          : _threads.isEmpty
          ? Center(
              child: Text(
                "No $_status threads",
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _threads.length,
                itemBuilder: (_, i) {
                  final t = Map<String, dynamic>.from(_threads[i] as Map);
                  final id = (t["thread_id"] as num?)?.toInt() ?? 0;
                  final title =
                      (t["subject"]?.toString().trim().isNotEmpty ?? false)
                      ? t["subject"].toString()
                      : "Ticket #$id";
                  return Card(
                    child: ListTile(
                      title: Text(title),
                      subtitle: Text(
                        "User: ${(t["user_name"] ?? "")} · ${(t["target_role"] ?? "")}\n${(t["last_message"] ?? "").toString()}",
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right_rounded),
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
                    ),
                  );
                },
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
      _thread = out["thread"] is Map
          ? Map<String, dynamic>.from(out["thread"] as Map)
          : null;
      _messages = (out["messages"] as List?) ?? [];
      _loading = false;
    });
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    await AdminApiService.sendSupportThreadMessage(
      widget.token,
      widget.threadId,
      text,
    );
    _ctrl.clear();
    _load();
  }

  Future<void> _toggleStatus() async {
    final current = (_thread?["status"] ?? "open").toString().toLowerCase();
    final next = current == "open" ? "closed" : "open";
    await AdminApiService.setSupportThreadStatus(
      widget.token,
      widget.threadId,
      next,
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (_thread != null)
            TextButton(
              onPressed: _toggleStatus,
              child: Text(
                (_thread!["status"] ?? "open").toString().toLowerCase() ==
                        "open"
                    ? "Close"
                    : "Re-open",
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_thread != null)
                  ListTile(
                    dense: true,
                    title: Text(
                      "${_thread!["user_name"] ?? "User"} · ${_thread!["user_email"] ?? ""}",
                    ),
                    subtitle: Text(
                      "Target: ${_thread!["target_role"]} · Status: ${_thread!["status"]}",
                    ),
                  ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (_, i) {
                      final m = Map<String, dynamic>.from(_messages[i] as Map);
                      final senderRole = (m["sender_role"] ?? "").toString();
                      final staff =
                          senderRole == "admin" ||
                          senderRole == "coach" ||
                          senderRole == "nutritionist";
                      return Align(
                        alignment: staff
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          constraints: const BoxConstraints(maxWidth: 320),
                          decoration: BoxDecoration(
                            color: staff
                                ? scheme.primaryContainer
                                : scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text((m["body"] ?? "").toString()),
                        ),
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ctrl,
                            minLines: 1,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              hintText: "Reply...",
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _send,
                          child: const Text("Send"),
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
