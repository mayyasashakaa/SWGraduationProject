import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/reminder_notification_service.dart';
import 'user_info_screen.dart';

String _weekdayName(int wd) {
  switch (wd) {
    case DateTime.monday:
      return 'Monday';
    case DateTime.tuesday:
      return 'Tuesday';
    case DateTime.wednesday:
      return 'Wednesday';
    case DateTime.thursday:
      return 'Thursday';
    case DateTime.friday:
      return 'Friday';
    case DateTime.saturday:
      return 'Saturday';
    case DateTime.sunday:
      return 'Sunday';
    default:
      return 'Sunday';
  }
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

// ─── Reminder accent colours ─────────────────────────────────────────────────
const _cWater = Color(0xFF4D9FFF);
const _cMeal = Color(0xFF00D9C5);
const _cWorkout = Color(0xFFFF8C42);
const _cWeight = Color(0xFFB87FFF);
const _cAccent = Color(0xFF00C48C);
const _cAccentD = Color(0xFF009E72);

// ─── Screen ──────────────────────────────────────────────────────────────────
class RemindersScreen extends StatefulWidget {
  final String token;
  final String userEmail;

  const RemindersScreen({
    super.key,
    required this.token,
    required this.userEmail,
  });

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  bool _loading = true;
  bool _saving = false;

  bool _waterOn = false;
  int _waterH0 = 9;
  int _waterH1 = 13;
  int _waterH2 = 18;

  bool _mealOn = false;
  int _mealH = 12;
  int _mealM = 30;

  bool _workoutOn = false;
  int _workoutH = 17;
  int _workoutM = 0;

  bool _weightOn = false;
  int _weightWd = DateTime.sunday;
  int _weightH = 10;
  int _weightM = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await ReminderNotificationService.loadSettings();
    if (!mounted) return;
    setState(() {
      _waterOn = s.waterOn;
      _waterH0 = s.waterH0;
      _waterH1 = s.waterH1;
      _waterH2 = s.waterH2;
      _mealOn = s.mealOn;
      _mealH = s.mealH;
      _mealM = s.mealM;
      _workoutOn = s.workoutOn;
      _workoutH = s.workoutH;
      _workoutM = s.workoutM;
      _weightOn = s.weightOn;
      _weightWd = s.weightWeekday;
      _weightH = s.weightH;
      _weightM = s.weightM;
      _loading = false;
    });
  }

  Future<void> _pickTime({
    required int initialH,
    required int initialM,
    required void Function(int h, int m) onPicked,
  }) async {
    final cs = Theme.of(context).colorScheme;
    final r = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialH, minute: initialM),
      builder: (ctx, child) => Theme(
        data: Theme.of(
          ctx,
        ).copyWith(colorScheme: cs.copyWith(primary: _cAccent)),
        child: child!,
      ),
    );
    if (r != null) onPicked(r.hour, r.minute);
  }

  Future<void> _pickWaterHour(int slot) async {
    final p = _Palette.of(context);
    final r = await showDialog<int>(
      context: context,
      builder: (ctx) => _PickerDialog(
        palette: p,
        title: 'Reminder ${slot + 1}',
        children: List.generate(
          24,
          (h) => _PickerOption(
            palette: p,
            label: _fmt(h, 0),
            onPressed: () => Navigator.pop(ctx, h),
          ),
        ),
      ),
    );
    if (r != null) {
      setState(() {
        if (slot == 0) {
          _waterH0 = r;
        } else if (slot == 1)
          _waterH1 = r;
        else
          _waterH2 = r;
      });
    }
  }

  Future<void> _save() async {
    if (!ReminderNotificationService.supported) {
      _showSnack('Reminders run on Android and iOS only (not web).');
      return;
    }
    setState(() => _saving = true);
    if (_waterOn || _mealOn || _workoutOn || _weightOn) {
      await ReminderNotificationService.requestPermissions();
    }
    await ReminderNotificationService.savePrefsAndReschedule(
      waterOn: _waterOn,
      waterH0: _waterH0,
      waterH1: _waterH1,
      waterH2: _waterH2,
      mealOn: _mealOn,
      mealH: _mealH,
      mealM: _mealM,
      workoutOn: _workoutOn,
      workoutH: _workoutH,
      workoutM: _workoutM,
      weightOn: _weightOn,
      weightWeekday: _weightWd,
      weightH: _weightH,
      weightM: _weightM,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    _showSnack('Reminders saved ✓');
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

  String _fmt(int h, int m) =>
      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

  // ── Responsive ──────────────────────────────────────────────────────────
  static double _hPad(double w) => w > 640 ? (w - 600) / 2 : 20.0;

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final loc = MaterialLocalizations.of(context);
    final sw = MediaQuery.of(context).size.width;
    final hp = _hPad(sw);

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: _loading
            ? Center(child: CircularProgressIndicator(color: _cAccent))
            : CustomScrollView(
                slivers: [
                  // ── AppBar (same as SettingsScreen) ────────────────────
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _AppBarDelegate(
                      palette: p,
                      onBack: () => Navigator.maybePop(context),
                    ),
                  ),

                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(hp, 20, hp, 48),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // ── Web warning ──────────────────────────────────
                        if (kIsWeb) ...[
                          _InfoBanner(
                            palette: p,
                            icon: Icons.warning_amber_rounded,
                            iconColor: const Color(0xFFFF8C42),
                            text:
                                'Notifications not available in browser. Use the Android or iOS app.',
                          ),
                          const SizedBox(height: 20),
                        ],

                        // ── Hydration ────────────────────────────────────
                        _SectionLabel(label: 'Hydration', palette: p),
                        const SizedBox(height: 10),
                        _SettingsCard(
                          palette: p,
                          children: [
                            _SwitchRow(
                              palette: p,
                              icon: Icons.water_drop_rounded,
                              iconColor: _cWater,
                              title: 'Water reminders',
                              subtitle:
                                  '${_fmt(_waterH0, 0)}  ·  ${_fmt(_waterH1, 0)}  ·  ${_fmt(_waterH2, 0)}',
                              value: _waterOn,
                              onChanged: (v) => setState(() => _waterOn = v),
                            ),
                            _Divider(palette: p),
                            _TileRow(
                              palette: p,
                              icon: Icons.access_time_rounded,
                              iconColor: _cWater,
                              title: 'Edit reminder times',
                              subtitle: 'Tap to set 3 daily times',
                              onTap: () async {
                                await _pickWaterHour(0);
                                await _pickWaterHour(1);
                                await _pickWaterHour(2);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // ── Meals ─────────────────────────────────────────
                        _SectionLabel(label: 'Meal Logging', palette: p),
                        const SizedBox(height: 10),
                        _SettingsCard(
                          palette: p,
                          children: [
                            _SwitchRow(
                              palette: p,
                              icon: Icons.restaurant_rounded,
                              iconColor: _cMeal,
                              title: 'Meal reminder',
                              subtitle: loc.formatTimeOfDay(
                                TimeOfDay(hour: _mealH, minute: _mealM),
                              ),
                              value: _mealOn,
                              onChanged: (v) => setState(() => _mealOn = v),
                            ),
                            _Divider(palette: p),
                            _TileRow(
                              palette: p,
                              icon: Icons.access_time_rounded,
                              iconColor: _cMeal,
                              title: 'Edit time',
                              subtitle:
                                  'Daily at ${loc.formatTimeOfDay(TimeOfDay(hour: _mealH, minute: _mealM))}',
                              onTap: () => _pickTime(
                                initialH: _mealH,
                                initialM: _mealM,
                                onPicked: (h, m) => setState(() {
                                  _mealH = h;
                                  _mealM = m;
                                }),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // ── Workout ───────────────────────────────────────
                        _SectionLabel(label: 'Workout', palette: p),
                        const SizedBox(height: 10),
                        _SettingsCard(
                          palette: p,
                          children: [
                            _SwitchRow(
                              palette: p,
                              icon: Icons.fitness_center_rounded,
                              iconColor: _cWorkout,
                              title: 'Workout reminder',
                              subtitle: loc.formatTimeOfDay(
                                TimeOfDay(hour: _workoutH, minute: _workoutM),
                              ),
                              value: _workoutOn,
                              onChanged: (v) => setState(() => _workoutOn = v),
                            ),
                            _Divider(palette: p),
                            _TileRow(
                              palette: p,
                              icon: Icons.access_time_rounded,
                              iconColor: _cWorkout,
                              title: 'Edit time',
                              subtitle:
                                  'Daily at ${loc.formatTimeOfDay(TimeOfDay(hour: _workoutH, minute: _workoutM))}',
                              onTap: () => _pickTime(
                                initialH: _workoutH,
                                initialM: _workoutM,
                                onPicked: (h, m) => setState(() {
                                  _workoutH = h;
                                  _workoutM = m;
                                }),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // ── Weight ────────────────────────────────────────
                        _SectionLabel(label: 'Weight Check-in', palette: p),
                        const SizedBox(height: 10),
                        _SettingsCard(
                          palette: p,
                          children: [
                            _SwitchRow(
                              palette: p,
                              icon: Icons.monitor_weight_rounded,
                              iconColor: _cWeight,
                              title: 'Weekly weigh-in',
                              subtitle:
                                  '${_weekdayName(_weightWd)}  ·  ${loc.formatTimeOfDay(TimeOfDay(hour: _weightH, minute: _weightM))}',
                              value: _weightOn,
                              onChanged: (v) => setState(() => _weightOn = v),
                            ),
                            _Divider(palette: p),
                            _TileRow(
                              palette: p,
                              icon: Icons.calendar_today_rounded,
                              iconColor: _cWeight,
                              title: 'Edit day & time',
                              subtitle: _weekdayName(_weightWd),
                              onTap: () async {
                                final p2 = _Palette.of(context);
                                final day = await showDialog<int>(
                                  context: context,
                                  builder: (ctx) => _PickerDialog(
                                    palette: p2,
                                    title: 'Day of week',
                                    children: [
                                      for (var d = 1; d <= 7; d++)
                                        _PickerOption(
                                          palette: p2,
                                          label: _weekdayName(d),
                                          onPressed: () =>
                                              Navigator.pop(ctx, d),
                                        ),
                                    ],
                                  ),
                                );
                                if (day != null) {
                                  setState(() => _weightWd = day);
                                }
                                await _pickTime(
                                  initialH: _weightH,
                                  initialM: _weightM,
                                  onPicked: (h, m) => setState(() {
                                    _weightH = h;
                                    _weightM = m;
                                  }),
                                );
                              },
                            ),
                            _Divider(palette: p),
                            _TileRow(
                              palette: p,
                              icon: Icons.person_search_rounded,
                              iconColor: _cWeight,
                              title: 'Update weight in Profile',
                              subtitle:
                                  'Log your weight from your profile page',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => UserInfoScreen(
                                    email: widget.userEmail,
                                    token: widget.token,
                                    isOnboarding: false,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // ── Info banner ───────────────────────────────────
                        _InfoBanner(
                          palette: p,
                          icon: Icons.info_outline_rounded,
                          iconColor: _cAccent,
                          text:
                              "Every week you'll get a notification to update your weight. Log it from your Profile.",
                        ),
                        const SizedBox(height: 32),

                        // ── Save button ───────────────────────────────────
                        _SaveButton(saving: _saving, onTap: _save),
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
            'Reminders',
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

// ─── Settings card (identical to SettingsScreen) ─────────────────────────────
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

// ─── Icon chip (identical to SettingsScreen) ─────────────────────────────────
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

// ─── Section label (identical to SettingsScreen) ─────────────────────────────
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

// ─── Tile row (identical to SettingsScreen) ───────────────────────────────────
class _TileRow extends StatelessWidget {
  final _Palette palette;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _TileRow({
    required this.palette,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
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
              _IconChip(icon: icon, color: iconColor, palette: p),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textCaption, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Switch row (identical to SettingsScreen) ────────────────────────────────
class _SwitchRow extends StatelessWidget {
  final _Palette palette;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.palette,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _IconChip(icon: icon, color: iconColor, palette: p),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(color: p.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: _cAccent,
            activeTrackColor: _cAccent.withOpacity(0.3),
          ),
        ],
      ),
    );
  }
}

// ─── Divider (identical to SettingsScreen) ────────────────────────────────────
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

// ─── Info banner ─────────────────────────────────────────────────────────────
class _InfoBanner extends StatelessWidget {
  final _Palette palette;
  final IconData icon;
  final Color iconColor;
  final String text;

  const _InfoBanner({
    required this.palette,
    required this.icon,
    required this.iconColor,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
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
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: p.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Save button (styled like SettingsScreen logout, but green) ───────────────
class _SaveButton extends StatelessWidget {
  final bool saving;
  final VoidCallback onTap;

  const _SaveButton({required this.saving, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(colors: [_cAccent, _cAccentD]),
          boxShadow: [
            BoxShadow(
              color: _cAccent.withOpacity(0.28),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FilledButton(
          onPressed: saving ? null : onTap,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Save Reminders',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: Colors.white,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ─── Picker dialog ────────────────────────────────────────────────────────────
class _PickerDialog extends StatelessWidget {
  final _Palette palette;
  final String title;
  final List<Widget> children;

  const _PickerDialog({
    required this.palette,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Dialog(
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: p.divider, width: 0.5),
                ),
              ),
              child: Text(
                title,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.45,
              ),
              child: SingleChildScrollView(child: Column(children: children)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Picker option ────────────────────────────────────────────────────────────
class _PickerOption extends StatelessWidget {
  final _Palette palette;
  final String label;
  final VoidCallback onPressed;

  const _PickerOption({
    required this.palette,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
