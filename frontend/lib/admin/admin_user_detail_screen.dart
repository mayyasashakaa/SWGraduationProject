import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/admin_api_service.dart';
import '../../services/subscription_service.dart';
import '../../theme/finesse_brand.dart';
import '../../widgets/finesse_screen_chrome.dart';
import 'admin_ui_shared.dart';

class AdminUserDetailScreen extends StatefulWidget {
  final String token;
  final int userId;

  /// Logged-in staff role (`admin` can edit roles & destructive actions).
  final String viewerRole;

  const AdminUserDetailScreen({
    super.key,
    required this.token,
    required this.userId,
    this.viewerRole = 'admin',
  });

  @override
  State<AdminUserDetailScreen> createState() => _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends State<AdminUserDetailScreen> {
  Map<String, dynamic>? _summary;
  Map<String, dynamic>? _userRow;
  SubscriptionInfo? _subscription;
  String _role = "user";
  bool _loading = true;
  String? _err;

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _goal = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    _goal.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final r = await AdminApiService.fetchUser(widget.token, widget.userId);
      if (!mounted) return;
      final u = Map<String, dynamic>.from(r["user"] as Map);
      _userRow = u;
      _summary = Map<String, dynamic>.from(r["summary"] as Map? ?? {});
      _name.text = u["name"]?.toString() ?? "";
      _email.text = u["email"]?.toString() ?? "";
      _age.text = u["age"]?.toString() ?? "";
      _height.text = u["height"]?.toString() ?? "";
      _weight.text = u["weight"]?.toString() ?? "";
      _goal.text = u["goal"]?.toString() ?? "";
      _role = (u["role"] ?? u["user_role"] ?? "user").toString().toLowerCase();
      final subRaw = r["subscription"];
      _subscription = subRaw is Map
          ? SubscriptionInfo.fromJson(Map<String, dynamic>.from(subRaw))
          : null;
      setState(() => _loading = false);
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    try {
      await AdminApiService.patchUser(widget.token, widget.userId, {
        "name": _name.text.trim(),
        "email": _email.text.trim(),
        if (int.tryParse(_age.text.trim()) != null)
          "age": int.parse(_age.text.trim()),
        if (double.tryParse(_height.text.trim()) != null)
          "height": double.parse(_height.text.trim()),
        if (double.tryParse(_weight.text.trim()) != null)
          "weight": double.parse(_weight.text.trim()),
        "goal": _goal.text.trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Profile saved")));
      _load();
    } on AdminApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _resetTracking() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Clear tracking data?"),
        content: const Text(
          "Removes logs, water, steps rows, progress, calories rows, AI chat, user challenges — "
          "keeps meal/workout plan rows unless you use full reset.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Clear"),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final out = await AdminApiService.resetUserData(
        widget.token,
        widget.userId,
        scopes: const [
          "meal_intake",
          "workout_log",
          "water_tracking",
          "daily_steps",
          "progress",
          "user_calories",
          "ai_chat_history",
          "user_challenges",
        ],
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("${out["message"]}")));
      _load();
    } on AdminApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _resetAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Full data reset?"),
        content: const Text(
          "Deletes tracking AND generated meal_plans / workout_plans for this user. "
          "Catalog meals/exercises are not removed.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Reset everything"),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await AdminApiService.resetUserData(
        widget.token,
        widget.userId,
        all: true,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Full reset done")));
      _load();
    } on AdminApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _patchSubscription(Map<String, dynamic> body) async {
    try {
      final r = await AdminApiService.patchUserSubscription(
        widget.token,
        widget.userId,
        body,
      );
      if (!mounted) return;
      final sub = r["subscription"];
      if (sub is Map) {
        setState(() {
          _subscription = SubscriptionInfo.fromJson(
            Map<String, dynamic>.from(sub),
          );
        });
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(r["message"]?.toString() ?? "Updated")),
      );
    } on AdminApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _deleteUser() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete user permanently?"),
        content: Text(
          "User id ${widget.userId} — cascades remove related rows.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await AdminApiService.deleteUser(widget.token, widget.userId);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on AdminApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isAdminViewer = widget.viewerRole.trim().toLowerCase() == 'admin';
    final email = _email.text.trim();
    final name = _name.text.trim();
    final initial = name.isNotEmpty ? name[0].toUpperCase() : "?";
    final roleId = _userRow?["role_id"];
    final roleIdStr = roleId == null ? "—" : roleId.toString();
    final gender = _userRow?["gender"]?.toString();

    return Scaffold(
      backgroundColor: adminScaffoldBg(context),
      appBar: AppBar(
        title: Text(
          "User #${widget.userId}",
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        flexibleSpace: Container(
          decoration: FinesseScreenChrome.heroAppBarDecoration(context),
        ),
        foregroundColor: Colors.white,
        backgroundColor: FinesseBrand.slate,
        actions: [
          IconButton(
            tooltip: "Reload",
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _err != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_err!, textAlign: TextAlign.center),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: adminPanelDecoration(context),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: FinesseBrand.accent.withValues(
                          alpha: 0.22,
                        ),
                        foregroundColor: FinesseBrand.accent,
                        child: Text(
                          initial,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 28,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.isEmpty ? "—" : name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    email.isEmpty ? "—" : email,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                if (email.isNotEmpty)
                                  IconButton(
                                    tooltip: "Copy email",
                                    onPressed: () async {
                                      final messenger = ScaffoldMessenger.of(
                                        context,
                                      );
                                      await Clipboard.setData(
                                        ClipboardData(text: email),
                                      );
                                      if (!mounted) return;
                                      messenger.showSnackBar(
                                        const SnackBar(
                                          content: Text("Email copied"),
                                        ),
                                      );
                                    },
                                    icon: Icon(
                                      Icons.copy_rounded,
                                      size: 20,
                                      color: scheme.primary,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Chip(
                                  label: Text(
                                    finesseStaffRoleLabel(_role),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                  avatar: Icon(
                                    _role == "admin"
                                        ? Icons.shield_rounded
                                        : _role == "coach"
                                        ? Icons.fitness_center_rounded
                                        : _role == "nutritionist"
                                        ? Icons.restaurant_menu_rounded
                                        : Icons.person_rounded,
                                    size: 18,
                                    color:
                                        _role == "admin" ||
                                            _role == "coach" ||
                                            _role == "nutritionist"
                                        ? scheme.primary
                                        : scheme.onSurfaceVariant,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor:
                                      _role == "admin" ||
                                          _role == "coach" ||
                                          _role == "nutritionist"
                                      ? scheme.primaryContainer.withValues(
                                          alpha: 0.55,
                                        )
                                      : scheme.surfaceContainerHighest
                                            .withValues(alpha: 0.5),
                                  side: BorderSide.none,
                                ),
                                Chip(
                                  label: Text(
                                    "role_id $roleIdStr",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: scheme
                                      .surfaceContainerHighest
                                      .withValues(alpha: 0.55),
                                  side: BorderSide.none,
                                ),
                                if (gender != null && gender.isNotEmpty)
                                  Chip(
                                    label: Text(
                                      gender,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    side: BorderSide.none,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (_summary != null && _summary!.isNotEmpty) ...[
                  adminSectionHeader(
                    context,
                    title: "Data footprint",
                    subtitle: "Row counts for this user_id across app tables",
                    icon: Icons.pie_chart_outline_rounded,
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                    decoration: adminPanelDecoration(context),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _summary!.entries.map((e) {
                        final raw = e.value;
                        final v = raw == null ? "—" : raw.toString();
                        final missing = raw == null;
                        return Chip(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          label: Text(
                            "${prettyTableLabel(e.key)} · $v",
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: missing ? scheme.error : scheme.onSurface,
                            ),
                          ),
                          side: BorderSide(
                            color: scheme.outlineVariant.withValues(
                              alpha: 0.45,
                            ),
                          ),
                          backgroundColor: scheme.surfaceContainerHighest
                              .withValues(alpha: 0.35),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                if (isAdminViewer && _subscription != null) ...[
                  adminSectionHeader(
                    context,
                    title: "Pro subscription",
                    subtitle: _subscription!.statusLabelAr,
                    icon: Icons.workspace_premium_rounded,
                  ),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: adminPanelDecoration(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _subscription!.isPro
                              ? 'Active · ${_subscription!.reason}'
                              : 'Not active · ${_subscription!.reason}',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        if (_subscription!.daysRemaining != null &&
                            _subscription!.isPro)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '${_subscription!.daysRemaining} days remaining',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed: () =>
                                  _patchSubscription({'extend_trial_days': 30}),
                              child: const Text('+30 trial days'),
                            ),
                            OutlinedButton(
                              onPressed: () =>
                                  _patchSubscription({'grant_pro_days': 30}),
                              child: const Text('Grant Pro 30d'),
                            ),
                            OutlinedButton(
                              onPressed: () =>
                                  _patchSubscription({'start_trial': true}),
                              child: const Text('Restart trial'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  _patchSubscription({'revoke': true}),
                              child: Text(
                                'Revoke Pro',
                                style: TextStyle(color: scheme.error),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                if (isAdminViewer) ...[
                  adminSectionHeader(
                    context,
                    title: "Access",
                    subtitle:
                        "Maps to the role table · you cannot demote your own admin from here",
                    icon: Icons.lock_outline_rounded,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: adminPanelDecoration(context),
                    child: Row(
                      children: [
                        Text(
                          "App role",
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 12),
                        DropdownButton<String>(
                          value:
                              const {
                                "admin",
                                "user",
                                "coach",
                                "nutritionist",
                              }.contains(_role)
                              ? _role
                              : "user",
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(
                              value: "user",
                              child: Text("user"),
                            ),
                            DropdownMenuItem(
                              value: "coach",
                              child: Text("coach"),
                            ),
                            DropdownMenuItem(
                              value: "nutritionist",
                              child: Text("nutritionist"),
                            ),
                            DropdownMenuItem(
                              value: "admin",
                              child: Text("admin"),
                            ),
                          ],
                          onChanged: (v) async {
                            if (v == null || v == _role) return;
                            final messenger = ScaffoldMessenger.of(context);
                            try {
                              await AdminApiService.setUserRole(
                                widget.token,
                                widget.userId,
                                v,
                              );
                              if (!mounted) return;
                              setState(() => _role = v);
                              messenger.showSnackBar(
                                SnackBar(content: Text("Role set to $v")),
                              );
                              _load();
                            } on AdminApiException catch (e) {
                              if (!mounted) return;
                              messenger.showSnackBar(
                                SnackBar(content: Text(e.message)),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
                adminSectionHeader(
                  context,
                  title: "Profile",
                  subtitle: isAdminViewer
                      ? "Saved to users row · invalid numbers are skipped on save"
                      : "Read-only for coaches & nutritionists",
                  icon: Icons.badge_outlined,
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: adminPanelDecoration(context),
                  child: Column(
                    children: [
                      TextField(
                        controller: _name,
                        readOnly: !isAdminViewer,
                        decoration: const InputDecoration(labelText: "Name"),
                      ),
                      TextField(
                        controller: _email,
                        readOnly: !isAdminViewer,
                        decoration: const InputDecoration(labelText: "Email"),
                      ),
                      TextField(
                        controller: _age,
                        readOnly: !isAdminViewer,
                        decoration: const InputDecoration(labelText: "Age"),
                        keyboardType: TextInputType.number,
                      ),
                      TextField(
                        controller: _height,
                        readOnly: !isAdminViewer,
                        decoration: const InputDecoration(labelText: "Height"),
                        keyboardType: TextInputType.number,
                      ),
                      TextField(
                        controller: _weight,
                        readOnly: !isAdminViewer,
                        decoration: const InputDecoration(labelText: "Weight"),
                        keyboardType: TextInputType.number,
                      ),
                      TextField(
                        controller: _goal,
                        readOnly: !isAdminViewer,
                        decoration: const InputDecoration(
                          labelText: "Goal key (e.g. lose_weight)",
                        ),
                      ),
                      if (isAdminViewer) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _saveProfile,
                            icon: const Icon(Icons.save_outlined),
                            label: const Text("Save profile"),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isAdminViewer) ...[
                  adminSectionHeader(
                    context,
                    title: "Data maintenance",
                    subtitle:
                        "Clears logs and generated plans for support — confirm dialogs list scopes",
                    icon: Icons.healing_outlined,
                  ),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: adminPanelDecoration(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _resetTracking,
                          icon: const Icon(Icons.cleaning_services_outlined),
                          label: const Text("Clear logs & tracking"),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _resetAll,
                          icon: const Icon(Icons.warning_amber_rounded),
                          label: const Text(
                            "Full reset (+ meal/workout plans)",
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  adminSectionHeader(
                    context,
                    title: "Danger zone",
                    subtitle: "Permanent delete cascades related rows",
                    icon: Icons.warning_rounded,
                  ),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: scheme.error.withValues(alpha: 0.35),
                      ),
                    ),
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scheme.error,
                      ),
                      onPressed: _deleteUser,
                      icon: const Icon(Icons.delete_forever_outlined),
                      label: const Text("Delete user permanently"),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
