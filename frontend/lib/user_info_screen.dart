import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../theme/finesse_brand.dart';
import 'home_screen.dart';

final String baseUrl = kIsWeb
    ? 'http://localhost:5000'
    : 'http://192.168.88.10:5000';

// ─── Accent (shared across the app) ──────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Palette ──────────────────────────────────────────────────────────────────
class _Palette {
  final Color scaffold;
  final Color appBar;
  final Color card;
  final Color divider;
  final Color iconBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color textCaption;
  final Color fieldFill;
  final Color fieldBorder;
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
    required this.fieldFill,
    required this.fieldBorder,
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
    fieldFill: Color(0xFF252535),
    fieldBorder: Color(0x22FFFFFF),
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
    fieldFill: Color(0xFFF0F0F5),
    fieldBorder: Color(0x14000000),
    isDark: false,
  );
}

// ─── Helper ───────────────────────────────────────────────────────────────────
String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

// ─── Screen ───────────────────────────────────────────────────────────────────
class UserInfoScreen extends StatefulWidget {
  final String email;
  final String token;
  final bool isOnboarding;

  const UserInfoScreen({
    super.key,
    required this.email,
    required this.token,
    this.isOnboarding = true,
  });

  @override
  State<UserInfoScreen> createState() => _UserInfoScreenState();
}

class _UserInfoScreenState extends State<UserInfoScreen> {
  final _ageCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _targetWeightCtrl = TextEditingController();

  String _gender = 'male';
  String _goal = 'lose_weight';
  String _goalPace = 'moderate';
  DateTime? _goalTargetDate;
  int _dailyStepsGoal = 8000;

  bool _saving = false;
  bool _loadingProfile = false;

  @override
  void initState() {
    super.initState();
    if (!widget.isOnboarding) _loadProfile();
  }

  @override
  void dispose() {
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _targetWeightCtrl.dispose();
    super.dispose();
  }

  // ── API ───────────────────────────────────────────────────────────────────

  Future<void> _loadProfile() async {
    setState(() => _loadingProfile = true);
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/api/auth/getUserData'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
      );
      if (!mounted) return;
      if (res.statusCode == 200) {
        final u = jsonDecode(res.body) as Map<String, dynamic>;
        _ageCtrl.text = u['age']?.toString() ?? '';
        _heightCtrl.text = u['height']?.toString() ?? '';
        _weightCtrl.text = u['weight']?.toString() ?? '';

        final g = u['gender']?.toString();
        if (g == 'male' || g == 'female') _gender = g!;

        final gl = u['goal']?.toString();
        if (gl == 'lose_weight' || gl == 'gain_weight' || gl == 'maintain') {
          _goal = gl!;
        }

        final p = u['goal_pace']?.toString();
        if (p == 'slow' || p == 'moderate' || p == 'fast') _goalPace = p!;

        final gtd = u['goal_target_date']?.toString();
        if (gtd != null && gtd.length >= 10) {
          _goalTargetDate = DateTime.tryParse(gtd.substring(0, 10));
        }

        final tw = u['target_weight']?.toString();
        _targetWeightCtrl.text = (tw != null && tw.isNotEmpty) ? tw : '';

        final sg = int.tryParse(u['daily_steps_goal']?.toString() ?? '');
        if (sg != null && sg >= 2000 && sg <= 40000) _dailyStepsGoal = sg;

        setState(() {});
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load your profile.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  String? _validate() {
    final age = int.tryParse(_ageCtrl.text.trim());
    final h = double.tryParse(_heightCtrl.text.trim());
    final w = double.tryParse(_weightCtrl.text.trim());
    if (age == null || age < 10 || age > 120) {
      return 'Enter a valid age (10–120).';
    }
    if (h == null || h < 80 || h > 250) return 'Enter height in cm (80–250).';
    if (w == null || w < 25 || w > 350) return 'Enter weight in kg (25–350).';
    return null;
  }

  Future<void> _save() async {
    final err = _validate();
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    setState(() => _saving = true);
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/auth/updateInfo'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({
          'email': widget.email,
          'age': int.parse(_ageCtrl.text.trim()),
          'height': double.parse(_heightCtrl.text.trim()),
          'weight': double.parse(_weightCtrl.text.trim()),
          'gender': _gender,
          'goal': _goal,
          'goal_pace': _goal == 'maintain' ? 'moderate' : _goalPace,
          'goal_target_date': _goal == 'maintain'
              ? null
              : (_goalTargetDate != null ? _ymd(_goalTargetDate!) : null),
          'target_weight': _goal == 'maintain'
              ? null
              : (_targetWeightCtrl.text.trim().isNotEmpty
                    ? double.tryParse(_targetWeightCtrl.text.trim())
                    : null),
          'daily_steps_goal': _dailyStepsGoal,
        }),
      );
      if (!mounted) return;
      if (res.statusCode == 200) {
        if (widget.isOnboarding) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => HomeScreen(token: widget.token)),
          );
        } else {
          Navigator.pop(context, true);
        }
      } else {
        String msg = 'Could not save. Try again.';
        try {
          final m = jsonDecode(res.body);
          if (m is Map && m['message'] != null) msg = m['message'].toString();
        } catch (_) {}
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Network error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isWide = screenW > 640;
    final isMobile = !kIsWeb && screenW < 600;
    final hPad = isWide ? (screenW - 600) / 2 : 20.0;

    final topPadding = MediaQuery.paddingOf(context).top;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    // تطبيق padding إضافي للجوال فقط
    final extraBottomPadding = isMobile ? 24 : 0;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: p.scaffold,
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          // ── AppBar ────────────────────────────────────────────────────
          SliverPersistentHeader(
            pinned: true,
            delegate: _AppBarDelegate(
              palette: p,
              context: context,
              topPadding: topPadding,
            ),
          ),

          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              24,
              hPad,
              48 + bottomPadding + bottomInset + extraBottomPadding,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(
                _loadingProfile
                    ? [
                        SizedBox(
                          height: 400,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: _accentStart,
                            ),
                          ),
                        ),
                      ]
                    : _buildContent(p),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildContent(_Palette p) {
    return [
      // ── Page header ─────────────────────────────────────────────────────
      _PageHeader(palette: p, isOnboarding: widget.isOnboarding),
      const SizedBox(height: 28),

      // ── Basic info ───────────────────────────────────────────────────────
      _SectionLabel(label: 'Basic info', palette: p),
      const SizedBox(height: 10),
      _SettingsCard(
        palette: p,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _AppTextField(
                palette: p,
                label: 'Age',
                icon: Icons.cake_outlined,
                iconColor: const Color(0xFF7C6EFA),
                controller: _ageCtrl,
                keyboardType: TextInputType.number,
                formatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _AppTextField(
                      palette: p,
                      label: 'Height (cm)',
                      icon: Icons.straighten_rounded,
                      iconColor: const Color(0xFF06B6D4),
                      controller: _heightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _AppTextField(
                      palette: p,
                      label: 'Weight (kg)',
                      icon: Icons.monitor_weight_outlined,
                      iconColor: const Color(0xFF10B981),
                      controller: _weightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 24),

      // ── Gender ───────────────────────────────────────────────────────────
      _SectionLabel(label: 'Gender', palette: p),
      const SizedBox(height: 10),
      _SettingsCard(
        palette: p,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: _ToggleChip(
                  palette: p,
                  label: 'Male',
                  icon: Icons.male_rounded,
                  selected: _gender == 'male',
                  onTap: () => setState(() => _gender = 'male'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ToggleChip(
                  palette: p,
                  label: 'Female',
                  icon: Icons.female_rounded,
                  selected: _gender == 'female',
                  onTap: () => setState(() => _gender = 'female'),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 24),

      // ── Goal ─────────────────────────────────────────────────────────────
      _SectionLabel(label: 'Your goal', palette: p),
      const SizedBox(height: 10),
      _SettingsCard(
        palette: p,
        child: Column(
          children: _goalOptions.entries.toList().asMap().entries.map((entry) {
            final idx = entry.key;
            final e = entry.value;
            final last = idx == _goalOptions.length - 1;
            return Column(
              children: [
                _GoalRow(
                  palette: p,
                  icon: _goalIcons[e.key]!,
                  color: _goalColors[e.key]!,
                  label: e.value,
                  selected: _goal == e.key,
                  onTap: () => setState(() => _goal = e.key),
                ),
                if (!last) _Divider(palette: p),
              ],
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 24),

      // ── Pace + target (hidden for maintain) ──────────────────────────────
      if (_goal != 'maintain') ...[
        _SectionLabel(label: 'Progress pace', palette: p),
        const SizedBox(height: 10),
        _SettingsCard(
          palette: p,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _ToggleChip(
                    palette: p,
                    label: 'Slow',
                    icon: Icons.directions_walk_rounded,
                    selected: _goalPace == 'slow',
                    onTap: () => setState(() => _goalPace = 'slow'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ToggleChip(
                    palette: p,
                    label: 'Standard',
                    icon: Icons.directions_run_rounded,
                    selected: _goalPace == 'moderate',
                    onTap: () => setState(() => _goalPace = 'moderate'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ToggleChip(
                    palette: p,
                    label: 'Faster',
                    icon: Icons.bolt_rounded,
                    selected: _goalPace == 'fast',
                    onTap: () => setState(() => _goalPace = 'fast'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        _SectionLabel(label: 'Target', palette: p),
        const SizedBox(height: 10),
        _SettingsCard(
          palette: p,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _AppTextField(
                  palette: p,
                  label: 'Target weight (kg) — optional',
                  icon: Icons.flag_outlined,
                  iconColor: const Color(0xFFF59E0B),
                  controller: _targetWeightCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 14),
                _DateRow(
                  palette: p,
                  date: _goalTargetDate,
                  onPick: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate:
                          _goalTargetDate ?? now.add(const Duration(days: 30)),
                      firstDate: now.add(const Duration(days: 21)),
                      lastDate: now.add(const Duration(days: 730)),
                      builder: (context, child) {
                        return Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: Color(0xFF7C6EFA),
                              onPrimary: Colors.white,
                              surface: Colors.white,
                              onSurface: Color(0xFF111111),
                            ),
                            dialogTheme: DialogThemeData(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            textButtonTheme: TextButtonThemeData(
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF7C6EFA),
                              ),
                            ),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (picked != null) {
                      setState(() => _goalTargetDate = picked);
                    }
                  },
                  onClear: _goalTargetDate != null
                      ? () => setState(() => _goalTargetDate = null)
                      : null,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],

      // ── Daily steps ───────────────────────────────────────────────────────
      _SectionLabel(label: 'Daily steps goal', palette: p),
      const SizedBox(height: 10),
      _SettingsCard(
        palette: p,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [6000, 8000, 10000, 12000]
                .map(
                  (n) => _StepsChip(
                    palette: p,
                    label: '$n steps',
                    selected: _dailyStepsGoal == n,
                    onTap: () => setState(() => _dailyStepsGoal = n),
                  ),
                )
                .toList(),
          ),
        ),
      ),
      const SizedBox(height: 32),

      // ── Save button ───────────────────────────────────────────────────────
      _SaveButton(
        palette: p,
        isOnboarding: widget.isOnboarding,
        saving: _saving,
        onTap: _save,
      ),
    ];
  }

  static const _goalOptions = {
    'lose_weight': 'Lose weight',
    'gain_weight': 'Gain weight',
    'maintain': 'Maintain weight',
  };

  static const _goalIcons = {
    'lose_weight': Icons.trending_down_rounded,
    'gain_weight': Icons.trending_up_rounded,
    'maintain': Icons.balance_rounded,
  };

  static const _goalColors = {
    'lose_weight': Color(0xFF06B6D4),
    'gain_weight': Color(0xFF10B981),
    'maintain': Color(0xFFF59E0B),
  };
}

// ─── Sliver AppBar ────────────────────────────────────────────────────────────

class _AppBarDelegate extends SliverPersistentHeaderDelegate {
  final _Palette palette;
  final BuildContext context;
  final double topPadding;

  const _AppBarDelegate({
    required this.palette,
    required this.context,
    required this.topPadding,
  });

  @override
  double get minExtent => 64 + topPadding;
  @override
  double get maxExtent => 64 + topPadding;

  @override
  Widget build(BuildContext ctx, double shrinkOffset, bool overlapsContent) {
    final p = palette;
    return Container(
      height: 64 + topPadding,
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
      ),
      padding: EdgeInsets.fromLTRB(16, topPadding, 16, 0),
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
          Text(
            'Fitness profile',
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
      old.palette.isDark != palette.isDark || old.topPadding != topPadding;
}

// ─── Page header ──────────────────────────────────────────────────────────────

class _PageHeader extends StatelessWidget {
  final _Palette palette;
  final bool isOnboarding;

  const _PageHeader({required this.palette, required this.isOnboarding});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: _accentStart.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.person_outline_rounded,
            color: _accentStart,
            size: 22,
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isOnboarding ? 'Tell us about yourself' : 'Update your details',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              isOnboarding
                  ? 'Personalizes your calories & plans'
                  : 'Changes will reflect on your dashboard',
              style: TextStyle(color: p.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ],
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

// ─── Settings card ────────────────────────────────────────────────────────────

class _SettingsCard extends StatelessWidget {
  final _Palette palette;
  final Widget child;

  const _SettingsCard({required this.palette, required this.child});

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
      child: ClipRRect(borderRadius: BorderRadius.circular(20), child: child),
    );
  }
}

// ─── Divider ──────────────────────────────────────────────────────────────────

class _Divider extends StatelessWidget {
  final _Palette palette;
  const _Divider({required this.palette});

  @override
  Widget build(BuildContext context) =>
      Divider(height: 0.5, thickness: 0.5, color: palette.divider, indent: 68);
}

// ─── Text field ───────────────────────────────────────────────────────────────

class _AppTextField extends StatelessWidget {
  final _Palette palette;
  final String label;
  final IconData icon;
  final Color iconColor;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? formatters;

  const _AppTextField({
    required this.palette,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.controller,
    required this.keyboardType,
    this.formatters,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Column(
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
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: formatters,
          style: TextStyle(color: p.textPrimary, fontSize: 15),
          decoration: InputDecoration(
            prefixIcon: Container(
              margin: const EdgeInsets.all(10),
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: iconColor, size: 16),
            ),
            filled: true,
            fillColor: p.fieldFill,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: p.fieldBorder, width: 0.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _accentStart, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Toggle chip ──────────────────────────────────────────────────────────────

class _ToggleChip extends StatelessWidget {
  final _Palette palette;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleChip({
    required this.palette,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? _accentStart.withValues(alpha: 0.12) : p.iconBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _accentStart : p.divider,
            width: selected ? 1.5 : 0.5,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected ? _accentStart : p.textSecondary,
              size: 20,
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: TextStyle(
                color: selected ? _accentStart : p.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Goal row ─────────────────────────────────────────────────────────────────

class _GoalRow extends StatelessWidget {
  final _Palette palette;
  final IconData icon;
  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _GoalRow({
    required this.palette,
    required this.icon,
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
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
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? _accentStart : p.textCaption,
                    width: selected ? 6 : 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Date row ─────────────────────────────────────────────────────────────────

class _DateRow extends StatelessWidget {
  final _Palette palette;
  final DateTime? date;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  const _DateRow({
    required this.palette,
    required this.date,
    required this.onPick,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: onPick,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: date != null
                    ? const Color(0xFFEF4444).withValues(alpha: 0.06)
                    : p.fieldFill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: date != null
                      ? const Color(0xFFEF4444).withValues(alpha: 0.40)
                      : p.fieldBorder,
                  width: date != null ? 1.5 : 0.5,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.calendar_month_outlined,
                      color: Color(0xFFEF4444),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Center(
                      heightFactor: 1,
                      child: Text(
                        date == null
                            ? 'Goal date — optional'
                            : 'Goal date: ${_ymd(date!)}',
                        style: TextStyle(
                          color: date == null
                              ? p.textCaption
                              : const Color(0xFFEF4444),
                          fontSize: 14,
                          fontWeight: date != null
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (onClear != null) ...[
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onClear,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: p.iconBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                Icons.close_rounded,
                color: p.textSecondary,
                size: 16,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Steps chip ───────────────────────────────────────────────────────────────

class _StepsChip extends StatelessWidget {
  final _Palette palette;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StepsChip({
    required this.palette,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? _accentStart.withValues(alpha: 0.12) : p.iconBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _accentStart : p.divider,
            width: selected ? 1.5 : 0.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? _accentStart : p.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ─── Save button ──────────────────────────────────────────────────────────────

class _SaveButton extends StatelessWidget {
  final _Palette palette;
  final bool isOnboarding;
  final bool saving;
  final VoidCallback onTap;

  const _SaveButton({
    required this.palette,
    required this.isOnboarding,
    required this.saving,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: saving ? null : onTap,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_accentStart, _accentEnd],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: _accentStart.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: saving
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isOnboarding ? 'Save & continue' : 'Save changes',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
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
