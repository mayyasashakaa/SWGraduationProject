import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'FinesseWearAPI.dart';
import 'WearDashboardData.dart';

// ═══════════════════════════════════════════
// FINESSE BRAND COLORS
// ═══════════════════════════════════════════
class FC {
  static const accent = Color(0xFF7C6EFA);
  static const accentEnd = Color(0xFF9B6EFA);
  static const bg = Color(0xFF0F0F14);
  static const card = Color(0xFF1E1E2E);
  static const iconBg = Color(0xFF252535);
  static const teal = Color(0xFF14B8A6);
  static const blue = Color(0xFF38BDF8);
  static const amber = Color(0xFFF59E0B);
  static const green = Color(0xFF4ADE80);
  static const pink = Color(0xFFEC4899);
  static const textPrim = Color(0xDEFFFFFF);
  static const textSec = Color(0x99FFFFFF);
  static const textHint = Color(0x55FFFFFF);
  static const divider = Color(0x0FFFFFFF);
}

// ═══════════════════════════════════════════
// WEAR SAFE AREA — يقطع الزوايا الدائرية
// ═══════════════════════════════════════════
class _WearSafeArea extends StatelessWidget {
  final Widget child;
  const _WearSafeArea({required this.child});

  @override
  Widget build(BuildContext context) {
    // نحصل على حجم الشاشة الفعلي
    final size = MediaQuery.of(context).size;
    final isRound =
        size.width == size.height; // الساعة الدائرية width == height

    if (isRound) {
      // نحسب padding آمن بناءً على نصف القطر
      final safeInset = size.width * 0.12; // 12% من كل جهة
      return ClipOval(
        child: Container(
          color: FC.bg,
          padding: EdgeInsets.all(safeInset),
          child: child,
        ),
      );
    }

    // ساعة مربعة — padding عادي
    return Container(
      color: FC.bg,
      padding: const EdgeInsets.all(8),
      child: child,
    );
  }
}

// ═══════════════════════════════════════════
// MAIN TAB VIEW
// ═══════════════════════════════════════════
class WearMainTabView extends StatefulWidget {
  const WearMainTabView({super.key});

  @override
  State<WearMainTabView> createState() => _WearMainTabViewState();
}

class _WearMainTabViewState extends State<WearMainTabView> {
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final api = context.read<FinesseWearAPI>();
      api.fetchDashboard();
      api.fetchCoachTip();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FC.bg,
      body: GestureDetector(
        onHorizontalDragEnd: (details) {
          if (details.primaryVelocity! < 0) {
            // swipe left — next page
            _pageController.nextPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          } else if (details.primaryVelocity! > 0) {
            // swipe right — previous page
            _pageController.previousPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          }
        },
        child: PageView(
          controller: _pageController,
          physics: const ClampingScrollPhysics(),
          children: const [
            WearDashboardScreen(),
            WearStepsScreen(),
            WearWaterScreen(),
            WearCaloriesScreen(),
            WearCoachScreen(),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════
// SCREEN 1: DASHBOARD
// ═══════════════════════════════════════════
class WearDashboardScreen extends StatelessWidget {
  const WearDashboardScreen({super.key});

  String _formatSteps(int s) =>
      s >= 1000 ? '${s ~/ 1000}.${(s % 1000) ~/ 100}k' : '$s';

  @override
  Widget build(BuildContext context) {
    final api = context.watch<FinesseWearAPI>();

    return _WearSafeArea(
      child: api.isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: FC.accent,
                strokeWidth: 2,
              ),
            )
          : api.dashboard == null
              ? const Center(
                  child: Text(
                    'No data',
                    style: TextStyle(color: FC.textHint, fontSize: 10),
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Logo row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: FC.accent,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Icon(
                            Icons.bolt,
                            size: 8,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Finesse',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: FC.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hey, ${api.dashboard!.userName}',
                      style: const TextStyle(fontSize: 8, color: FC.textHint),
                    ),

                    if (api.errorMessage != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        api.errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 7, color: FC.pink),
                      ),
                    ],

                    const SizedBox(height: 4),
                    const Divider(color: FC.divider, height: 1),
                    const SizedBox(height: 4),

                    // Mini stat cards
                    Row(
                      children: [
                        Expanded(
                          child: _MiniStatCard(
                            icon: Icons.directions_walk,
                            value: _formatSteps(api.dashboard!.stepsToday),
                            label: 'steps',
                            color: FC.amber,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _MiniStatCard(
                            icon: Icons.water_drop,
                            value:
                                '${api.dashboard!.waterMl ~/ 250}/${api.dashboard!.waterGoal ~/ 250}',
                            label: 'cups',
                            color: FC.blue,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _MiniStatCard(
                            icon: Icons.local_fire_department,
                            value: '${api.dashboard!.loggedCaloriesToday}',
                            label: 'kcal',
                            color: FC.teal,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Streak pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: FC.accent.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: FC.accent.withOpacity(0.25),
                          width: 0.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.local_fire_department,
                            size: 8,
                            color: FC.amber,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${api.dashboard!.streakDays} day streak',
                            style: const TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                              color: FC.accent,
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

// ═══════════════════════════════════════════
// SCREEN 2: STEPS
// ═══════════════════════════════════════════
class WearStepsScreen extends StatelessWidget {
  const WearStepsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.watch<FinesseWearAPI>();
    final d = api.dashboard;

    return _WearSafeArea(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ScreenHeader(
            icon: Icons.directions_walk,
            title: 'Steps',
            color: FC.amber,
          ),
          if (d != null) ...[
            const SizedBox(height: 4),
            Text(
              '${d.stepsToday}',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w100,
                color: FC.textPrim,
              ),
            ),
            Text(
              'of ${d.stepsGoal}',
              style: const TextStyle(fontSize: 7, color: FC.textHint),
            ),
            const SizedBox(height: 3),
            _ProgressBar(
              value: d.stepsToday.toDouble(),
              max: d.stepsGoal.toDouble(),
              color: FC.amber,
            ),
            const SizedBox(height: 2),
            Text(
              '${(d.stepsToday / d.stepsGoal * 100).toInt()}%',
              style: const TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.bold,
                color: FC.amber,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: _SmallBadge(
                    label: 'Cal',
                    value: '${d.stepsBadges?['cal'] ?? 0}',
                    color: FC.teal,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _SmallBadge(
                    label: 'Km',
                    value: '${d.stepsBadges?['km'] ?? '0.0'}',
                    color: FC.textSec,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _SmallBadge(
                    label: 'Min',
                    value: '${d.stepsBadges?['min'] ?? 0}',
                    color: FC.green,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
// SCREEN 3: WATER
// ═══════════════════════════════════════════
class WearWaterScreen extends StatelessWidget {
  const WearWaterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.watch<FinesseWearAPI>();
    final d = api.dashboard;

    return _WearSafeArea(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ScreenHeader(
            icon: Icons.water_drop,
            title: 'Water',
            color: FC.blue,
          ),
          if (d != null) ...[
            const SizedBox(height: 4),
            Text(
              '${(d.waterMl / 1000).toStringAsFixed(1)} L',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w100,
                color: FC.blue,
              ),
            ),
            Text(
              'of ${(d.waterGoal / 1000).toStringAsFixed(1)} L',
              style: const TextStyle(fontSize: 7, color: FC.textHint),
            ),
            const SizedBox(height: 3),
            _ProgressBar(
              value: d.waterMl.toDouble(),
              max: d.waterGoal.toDouble(),
              color: FC.blue,
            ),
            const SizedBox(height: 2),
            Text(
              '${(d.waterMl / d.waterGoal * 100).toInt()}%',
              style: const TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.bold,
                color: FC.blue,
              ),
            ),
            const SizedBox(height: 5),
            GestureDetector(
              onTap: () => api.addWater(),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: FC.blue.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: FC.blue.withOpacity(0.25),
                    width: 0.5,
                  ),
                ),
                child: const Text(
                  '+ Add glass',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: FC.blue,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
// SCREEN 4: CALORIES
// ═══════════════════════════════════════════
class WearCaloriesScreen extends StatelessWidget {
  const WearCaloriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.watch<FinesseWearAPI>();
    final d = api.dashboard;

    return _WearSafeArea(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ScreenHeader(
            icon: Icons.local_fire_department,
            title: 'Calories',
            color: FC.teal,
          ),
          if (d != null) ...[
            const SizedBox(height: 4),
            Text(
              '${d.loggedCaloriesToday}',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w100,
                color: FC.teal,
              ),
            ),
            Text(
              'of ${d.caloriesGoal} kcal',
              style: const TextStyle(fontSize: 7, color: FC.textHint),
            ),
            const SizedBox(height: 3),
            _ProgressBar(
              value: d.loggedCaloriesToday.toDouble(),
              max: d.caloriesGoal.toDouble(),
              color: FC.teal,
            ),
            const SizedBox(height: 2),
            Builder(
              builder: (_) {
                final remaining = d.caloriesGoal - d.loggedCaloriesToday;
                return Text(
                  '$remaining kcal left',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                    color: remaining > 0 ? FC.green : FC.pink,
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: _SmallBadge(
                    label: 'P',
                    value: '${d.macros?['protein'] ?? 0}g',
                    color: FC.blue,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _SmallBadge(
                    label: 'C',
                    value: '${d.macros?['carbs'] ?? 0}g',
                    color: FC.amber,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _SmallBadge(
                    label: 'F',
                    value: '${d.macros?['fats'] ?? 0}g',
                    color: FC.pink,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
// SCREEN 5: AI COACH
// ═══════════════════════════════════════════
class WearCoachScreen extends StatelessWidget {
  const WearCoachScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.watch<FinesseWearAPI>();

    return _WearSafeArea(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ScreenHeader(
            icon: Icons.psychology,
            title: 'AI Coach',
            color: FC.accent,
          ),
          const SizedBox(height: 4),
          const Divider(color: FC.divider, height: 1),
          const SizedBox(height: 4),

          // Tip card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: FC.card,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: FC.accent.withOpacity(0.20),
                width: 0.5,
              ),
            ),
            child: Text(
              api.coachTip,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 8, color: FC.textSec),
            ),
          ),
          const SizedBox(height: 4),

          // Refresh button
          GestureDetector(
            onTap: () => api.fetchCoachTip(),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.refresh, size: 9, color: FC.accent),
                SizedBox(width: 3),
                Text(
                  'Refresh',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                    color: FC.accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),

          // XP badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: FC.accent.withOpacity(0.10),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, size: 7, color: FC.amber),
                const SizedBox(width: 3),
                Builder(
                  builder: (_) {
                    final level = api.dashboard?.gamification?['level'] ?? 1;
                    final xp = api.dashboard?.gamification?['xpTotal'] ?? 0;
                    return Text(
                      'Lv$level · $xp XP',
                      style: const TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        color: FC.accentEnd,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
// REUSABLE COMPONENTS
// ═══════════════════════════════════════════
class _ScreenHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;

  const _ScreenHeader({
    required this.icon,
    required this.title,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 10, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _MiniStatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: FC.card,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 9, color: color),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.bold,
              color: FC.textPrim,
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 6, color: FC.textHint)),
        ],
      ),
    );
  }
}

class _SmallBadge extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SmallBadge({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: FC.card,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 6, color: FC.textHint)),
          Text(
            value,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double value;
  final double max;
  final Color color;

  const _ProgressBar({
    required this.value,
    required this.max,
    required this.color,
  });

  double get progress => (value / max).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          height: 3,
          child: Stack(
            children: [
              Container(
                height: 3,
                decoration: BoxDecoration(
                  color: FC.card,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Container(
                height: 3,
                width: constraints.maxWidth * progress,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
