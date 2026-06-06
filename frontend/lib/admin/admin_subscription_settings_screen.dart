import 'package:flutter/material.dart';

import '../../services/admin_api_service.dart';

// ─── Accent ───────────────────────────────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);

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
  late final AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      lowerBound: 0.97,
      upperBound: 1.0,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hoverColor =
        widget.hoverColor ?? _accentStart.withValues(alpha: 0.06);
    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: ScaleTransition(
        scale: _pressCtrl,
        child: GestureDetector(
          onTapDown: (_) => _pressCtrl.reverse(),
          onTapUp: (_) {
            _pressCtrl.forward();
            widget.onTap?.call();
          },
          onTapCancel: () => _pressCtrl.forward(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: _hovered && widget.onTap != null
                  ? hoverColor
                  : Colors.transparent,
              borderRadius: widget.borderRadius,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// ─── Section header ───────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final String? subtitle;

  const _SectionHeader({
    required this.title,
    required this.icon,
    required this.iconColor,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 35),
              child: Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.35,
                  color: p.textCaption,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Styled text field ────────────────────────────────────────────────────────
class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType keyboardType;
  final int maxLines;
  final bool readOnly;

  const _Field({
    required this.controller,
    required this.label,
    this.hint,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: p.textCaption,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: p.isDark
                  ? const Color(0xFF252535)
                  : const Color(0xFFF5F5F7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.divider),
            ),
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              maxLines: maxLines,
              readOnly: readOnly,
              style: TextStyle(color: p.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                hintText: hint,
                hintStyle: TextStyle(color: p.textCaption, fontSize: 13),
                border: InputBorder.none,
                focusedBorder: InputBorder.none,
                enabledBorder: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// ADMIN SUBSCRIPTION SETTINGS SCREEN
// ═══════════════════════════════════════════════════════════════════════════════

class AdminSubscriptionSettingsScreen extends StatefulWidget {
  final String token;
  const AdminSubscriptionSettingsScreen({super.key, required this.token});

  @override
  State<AdminSubscriptionSettingsScreen> createState() =>
      _AdminSubscriptionSettingsScreenState();
}

class _AdminSubscriptionSettingsScreenState
    extends State<AdminSubscriptionSettingsScreen> {
  final _trialDays = TextEditingController();
  final _price = TextEditingController();
  final _currency = TextEditingController();
  final _features = TextEditingController();
  final _instructions = TextEditingController();
  bool _demoPayment = true;
  bool _loading = true;
  bool _saving = false;
  String? _err;
  Map<String, dynamic>? _stats;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _trialDays.dispose();
    _price.dispose();
    _currency.dispose();
    _features.dispose();
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final r = await AdminApiService.fetchSubscriptionSettings(widget.token);
      if (!mounted) return;
      final s = Map<String, dynamic>.from(r['settings'] as Map? ?? {});
      _trialDays.text = s['trial_days']?.toString() ?? '30';
      _price.text = s['pro_price_monthly']?.toString() ?? '9.99';
      _currency.text = s['pro_currency']?.toString() ?? 'USD';
      _features.text = s['pro_features_label']?.toString() ?? '';
      _instructions.text = s['payment_instructions']?.toString() ?? '';
      _demoPayment =
          (s['payment_demo_enabled']?.toString().toLowerCase() ?? 'true') ==
          'true';
      _stats = Map<String, dynamic>.from(r['stats'] as Map? ?? {});
      setState(() => _loading = false);
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await AdminApiService.patchSubscriptionSettings(widget.token, {
        'trial_days': _trialDays.text.trim(),
        'pro_price_monthly': _price.text.trim(),
        'pro_currency': _currency.text.trim(),
        'pro_features_label': _features.text.trim(),
        'payment_instructions': _instructions.text.trim(),
        'payment_demo_enabled': _demoPayment ? 'true' : 'false',
      });
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم حفظ إعدادات Pro')));
      _load();
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);

    return Scaffold(
      backgroundColor: p.scaffold,
      // ── App bar ──────────────────────────────────────────────────────────
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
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
                  // Back
                  _Tappable(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 38,
                      height: 38,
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
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.workspace_premium_rounded,
                      size: 18,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "Pro Settings",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: p.textPrimary,
                          ),
                        ),
                        Text(
                          "Subscription & payment config",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: p.textCaption,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Reload
                  _Tappable(
                    onTap: _load,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.iconBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.refresh_rounded,
                        color: p.textSecondary,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: _loading
          ? _buildLoading(p)
          : _err != null
          ? _buildError(p)
          : _buildBody(p),
    );
  }

  Widget _buildLoading(_Palette p) => Center(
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
          "Loading…",
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: p.textSecondary,
          ),
        ),
      ],
    ),
  );

  Widget _buildError(_Palette p) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFEF4444),
              size: 32,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _err!,
            style: TextStyle(color: p.textPrimary, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          _Tappable(
            onTap: _load,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              decoration: BoxDecoration(
                color: _accentStart,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                "Retry",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildBody(_Palette p) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
      children: [
        // ── Stats banner ─────────────────────────────────────────────────
        if (_stats != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _accentStart.withValues(alpha: 0.22)),
              boxShadow: p.isDark
                  ? null
                  : [
                      BoxShadow(
                        color: _accentStart.withValues(alpha: 0.07),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Row(
              children: [
                _StatChip(
                  label: "Trial active",
                  value: "${_stats!['trialActive'] ?? 0}",
                  color: const Color(0xFFF59E0B),
                ),
                const SizedBox(width: 10),
                _StatChip(
                  label: "Paid Pro",
                  value: "${_stats!['paidActive'] ?? 0}",
                  color: const Color(0xFF10B981),
                ),
                const SizedBox(width: 10),
                _StatChip(
                  label: "Expired",
                  value: "${_stats!['expired'] ?? 0}",
                  color: const Color(0xFFEF4444),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
        ],

        // ── Subscription settings ─────────────────────────────────────────
        _SectionHeader(
          title: "Trial & Pricing",
          icon: Icons.hourglass_top_rounded,
          iconColor: const Color(0xFFF59E0B),
          subtitle: "Configure free trial and monthly pro price",
        ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.divider, width: 0.5),
            boxShadow: p.isDark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Column(
            children: [
              _Field(
                controller: _trialDays,
                label: "Trial duration (days)",
                hint: "e.g. 30",
                keyboardType: TextInputType.number,
              ),
              _Field(
                controller: _price,
                label: "Monthly price",
                hint: "e.g. 9.99",
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              _Field(
                controller: _currency,
                label: "Currency",
                hint: "e.g. USD",
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        _SectionHeader(
          title: "Pro Features & Payment",
          icon: Icons.stars_rounded,
          iconColor: _accentStart,
          subtitle: "Label shown to users and payment instructions",
        ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.divider, width: 0.5),
            boxShadow: p.isDark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Column(
            children: [
              _Field(
                controller: _features,
                label: "Pro features label",
                hint: "e.g. AI Meals, Unlimited plans, …",
                maxLines: 2,
              ),
              _Field(
                controller: _instructions,
                label: "Payment instructions (user)",
                hint: "Shown after user taps Subscribe",
                maxLines: 4,
              ),
              const SizedBox(height: 4),
              // Demo payment toggle
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: p.isDark
                      ? const Color(0xFF252535)
                      : const Color(0xFFF5F5F7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.divider),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.science_rounded,
                        size: 16,
                        color: Color(0xFF10B981),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Demo payment mode",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          Text(
                            "Instant Pro without real gateway",
                            style: TextStyle(
                              fontSize: 11,
                              color: p.textCaption,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _demoPayment,
                      onChanged: (v) => setState(() => _demoPayment = v),
                      activeColor: const Color(0xFF10B981),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // ── Save button ───────────────────────────────────────────────────
        _Tappable(
          onTap: _saving ? null : _save,
          borderRadius: BorderRadius.circular(14),
          hoverColor: _accentStart.withValues(alpha: 0.15),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 52,
            decoration: BoxDecoration(
              gradient: _saving
                  ? null
                  : const LinearGradient(
                      colors: [_accentStart, Color(0xFF9B6EFA)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
              color: _saving ? _accentStart.withValues(alpha: 0.4) : null,
              borderRadius: BorderRadius.circular(14),
              boxShadow: _saving
                  ? null
                  : [
                      BoxShadow(
                        color: _accentStart.withValues(alpha: 0.38),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
            ),
            child: Center(
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.save_rounded, color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text(
                          "Save Settings",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Stat chip ────────────────────────────────────────────────────────────────
class _StatChip extends StatelessWidget {
  final String label, value;
  final Color color;
  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: color,
                height: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: p.textCaption,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
