import 'dart:async' show unawaited;
import 'dart:convert' show jsonDecode;
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'admin/admin_shell_screen.dart';
import 'admin/admin_ui_shared.dart';
import 'admin/staff_support_inbox_screen.dart';
import 'support_chat_screen.dart';
import 'ai_coach_screen.dart';
import 'pro_subscription_screen.dart';
import '../services/subscription_service.dart';
import 'challenges_screen.dart';
import 'community_screen.dart';
import 'meal_plan_screen.dart';
import 'progress_tracking_screen.dart';
import 'settings_screen.dart';
import 'profile_screen.dart';
import '../widgets/profile_avatar.dart';
import 'water_tracker_screen.dart';
import 'reminders_screen.dart';
import 'weight_progress_screen.dart';
import 'workout_plan_screen.dart';
import 'workout_session_screen.dart';
import '../services/auth_prefs.dart';
import 'services/meal_intake_service.dart';
import 'services/support_notification_service.dart';
import 'services/reminder_notification_service.dart';
import '../services/steps_health_service.dart';
import '../services/watch_session_sync.dart';
import '../services/workout_generator_api.dart';
import '../services/subscription_service.dart'
    show SubscriptionService, SubscriptionInfo;
import 'notifications_screen.dart';
import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';
import '../widgets/meal_log_tile.dart';

final String baseUrl = kIsWeb
    ? "http://localhost:5000"
    : "http://192.168.88.10:5000";

// ─── Accent (shared) ──────────────────────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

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

// ─── Hover-aware tap widget ───────────────────────────────────────────────────
/// Wraps any child with a hover highlight (desktop/web) + scale on press (mobile).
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
    final p = _Palette.of(context);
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

// ─── helpers ─────────────────────────────────────────────────────────────────
int _workoutGoalMinutesForGoal(String? goal) {
  switch (goal) {
    case "lose_weight":
      return 40;
    case "gain_weight":
      return 35;
    case "maintain":
      return 28;
    default:
      return 30;
  }
}

double _calorieProgressForGoal(int consumed, int target, String? goal) {
  final t = target < 1 ? 1 : target;
  final c = consumed < 0 ? 0 : consumed;
  if (goal == "lose_weight") {
    if (c <= t) return (c / t).clamp(0.0, 1.0);
    return (t / c).clamp(0.0, 1.0);
  }
  return (c / t).clamp(0.0, 1.0);
}

List<Map<String, dynamic>> _suggestedMealsForGoal(
  String? goal,
  int dailyTarget,
) {
  final t = dailyTarget < 1200 ? 1200 : dailyTarget;
  int p(int pct) => ((t * pct) / 100).round();
  switch (goal) {
    case "gain_weight":
      return [
        {
          "meal_type": "breakfast",
          "name": "Oats, eggs & banana",
          "calories": p(26),
        },
        {
          "meal_type": "lunch",
          "name": "Rice bowl with chicken & olive oil",
          "calories": p(32),
        },
        {
          "meal_type": "dinner",
          "name": "Salmon, potato & vegetables",
          "calories": p(30),
        },
        {
          "meal_type": "snack",
          "name": "Greek yogurt, nuts & fruit",
          "calories": p(12),
        },
      ];
    case "maintain":
      return [
        {
          "meal_type": "breakfast",
          "name": "Whole-grain toast, eggs & fruit",
          "calories": p(25),
        },
        {
          "meal_type": "lunch",
          "name": "Balanced plate: protein, grains, salad",
          "calories": p(35),
        },
        {
          "meal_type": "dinner",
          "name": "Lean protein with rice or pasta & veg",
          "calories": p(32),
        },
        {"meal_type": "snack", "name": "Fruit or yogurt", "calories": p(8)},
      ];
    default:
      return [
        {
          "meal_type": "breakfast",
          "name": "High-protein yogurt & berries",
          "calories": p(22),
        },
        {
          "meal_type": "lunch",
          "name": "Grilled chicken salad (light dressing)",
          "calories": p(34),
        },
        {
          "meal_type": "dinner",
          "name": "Baked fish or tofu with vegetables",
          "calories": p(32),
        },
        {
          "meal_type": "snack",
          "name": "Cottage cheese or apple",
          "calories": p(12),
        },
      ];
  }
}

Map<int, Map<String, dynamic>> _intakeByMealId(List<dynamic> log) {
  final m = <int, Map<String, dynamic>>{};
  for (final r in log) {
    final map = Map<String, dynamic>.from(r as Map);
    final mid = map["meal_id"];
    if (mid != null) {
      final id = mid is num ? mid.toInt() : int.tryParse(mid.toString());
      if (id != null && !m.containsKey(id)) m[id] = map;
    }
  }
  return m;
}

List<Map<String, dynamic>> _customIntakes(List<dynamic> log) {
  final out = <Map<String, dynamic>>[];
  for (final r in log) {
    final map = Map<String, dynamic>.from(r as Map);
    if (map["meal_id"] == null) out.add(map);
  }
  return out;
}

String _weightTrendCaption(String? goal, List<double> weights) {
  if (weights.length < 2) {
    switch (goal) {
      case "lose_weight":
        return "Log weight regularly to see if you are trending down.";
      case "gain_weight":
        return "Log weight to confirm you are trending up over time.";
      case "maintain":
        return "Log weight to keep an eye on stability around your set point.";
      default:
        return "Log weight to track changes over time.";
    }
  }
  final delta = weights.last - weights.first;
  switch (goal) {
    case "lose_weight":
      if (delta < -0.15)
        return "Trend supports your loss goal (weight moving down).";
      if (delta > 0.15)
        return "Weight is creeping up — check portions vs your calorie target.";
      return "Fairly flat — small deficit and consistency help gradual loss.";
    case "gain_weight":
      if (delta > 0.15)
        return "Trend supports your gain goal (weight moving up).";
      if (delta < -0.15)
        return "Weight is down — try hitting your higher calorie target daily.";
      return "Stable — add calories or training if you want the scale to rise.";
    default:
      if (delta.abs() < 0.4) return "Stable range — fits a maintenance goal.";
      if (delta > 0)
        return "Up slightly — adjust if you want to stay at the same weight.";
      return "Down slightly — eat a bit more if maintenance is the priority.";
  }
}

// ─── screen ───────────────────────────────────────────────────────────────────

enum _NavItem {
  overview,
  meals,
  workout,
  water,
  progress,
  challenges,
  community,
  aiCoach,
  settings,
}

class HomeScreen extends StatefulWidget {
  final String token;
  const HomeScreen({super.key, required this.token});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool isLoading = true;
  String? error;
  Map<String, dynamic>? dashboard;
  bool? _healthStepsSynced;
  _NavItem _activeNav = _NavItem.overview;
  bool _sidebarExpanded = true;
  SubscriptionInfo? _subscription;

  @override
  void initState() {
    super.initState();
    _fetchDashboard();
    _fetchSubscription();
    unawaited(SupportNotificationService.start(widget.token));
    unawaited(WatchSessionSync.push(token: widget.token));
    ReminderNotificationService.tappedNotificationPayload.addListener(
      _onNotificationPayloadChanged,
    );
    _onNotificationPayloadChanged();
  }

  void _onNotificationPayloadChanged() {
    final payload = ReminderNotificationService.tappedNotificationPayload.value;
    if (payload == 'support_chat') {
      ReminderNotificationService.tappedNotificationPayload.value =
          null; // clear it
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Find the goMessages() function equivalent
        final vr =
            dashboard?["user"]?["role"]?.toString().toLowerCase() ?? "user";
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => finesseStaffHubEligible(vr)
                ? StaffSupportInboxScreen(token: widget.token, viewerRole: vr)
                : SupportChatScreen(token: widget.token),
          ),
        );
      });
    }
  }

  Future<void> _fetchSubscription() async {
    final response = await SubscriptionService.fetchStatus(widget.token);

    setState(() {
      _subscription = response.subscription;
    });
  }

  @override
  void dispose() {
    ReminderNotificationService.tappedNotificationPayload.removeListener(
      _onNotificationPayloadChanged,
    );
    unawaited(SupportNotificationService.stop());
    super.dispose();
  }

  Future<void> _fetchDashboard({bool skipHealthSync = false}) async {
    setState(() {
      isLoading = true;
      error = null;
    });
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/api/auth/dashboard"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${widget.token}",
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final u = data["user"];
        if (u is Map && u["role"] != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            AuthPrefs.userRoleKey,
            u["role"].toString().toLowerCase(),
          );
        }
        setState(() {
          dashboard = data;
        });
      } else {
        final data = jsonDecode(response.body);
        setState(() {
          error = data["message"] ?? "Failed to load dashboard";
        });
      }
    } catch (e) {
      setState(() {
        error = "Could not connect to server.";
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        if (!skipHealthSync) unawaited(_syncStepsFromHealth());
      }
    }
  }

  Future<void> _syncStepsFromHealth() async {
    final steps = await StepsHealthService.readTodaySteps();
    if (!mounted) return;
    if (steps == null) {
      setState(() => _healthStepsSynced = false);
      return;
    }
    final uploaded = await StepsHealthService.uploadTodaySteps(
      baseUrl: baseUrl,
      token: widget.token,
      steps: steps,
    );
    if (!mounted) return;
    if (!uploaded) {
      setState(() => _healthStepsSynced = false);
      return;
    }
    setState(() => _healthStepsSynced = true);
    await _fetchDashboard(skipHealthSync: true);
  }

  // ── derived helpers ──────────────────────────────────────────────────────────
  int _dailyTargetFromProfile(Map<String, dynamic>? u) {
    if (u == null) return 2000;
    final w = double.tryParse(u["weight"]?.toString() ?? "") ?? 70;
    final h = double.tryParse(u["height"]?.toString() ?? "") ?? 170;
    final age = int.tryParse(u["age"]?.toString() ?? "") ?? 30;
    final male = u["gender"] == "male";
    final bmr = male
        ? 10 * w + 6.25 * h - 5 * age + 5
        : 10 * w + 6.25 * h - 5 * age - 161;
    final tdee = bmr * 1.375;
    final pace = u["goal_pace"]?.toString() ?? "moderate";
    var loseDef = 500;
    var gainSur = 300;
    if (pace == "slow") {
      loseDef = 350;
      gainSur = 200;
    }
    if (pace == "fast") {
      loseDef = 750;
      gainSur = 500;
    }
    switch (u["goal"]) {
      case "lose_weight":
        return math.max(1200, (tdee - loseDef).round());
      case "gain_weight":
        return (tdee + gainSur).round();
      default:
        return tdee.round();
    }
  }

  String _goalReadable(dynamic goal) {
    switch (goal) {
      case "lose_weight":
        return "Lose Weight";
      case "gain_weight":
        return "Gain Weight";
      case "maintain":
        return "Maintain Weight";
      default:
        return "Your fitness journey";
    }
  }

  String _goalProgressCaption(String? goal) {
    switch (goal) {
      case "lose_weight":
        return "Stay within your calorie target for a steady deficit.";
      case "gain_weight":
        return "Hit your calorie target to support muscle gain.";
      case "maintain":
        return "Eat close to your maintenance calories to keep weight stable.";
      default:
        return "Align meals with your maintenance calories.";
    }
  }

  String _aiHint(String? goal) {
    switch (goal) {
      case "lose_weight":
        return "What low-calorie dinner can I cook tonight?";
      case "gain_weight":
        return "High-protein snacks after a workout?";
      default:
        return "What can I cook with eggs and spinach?";
    }
  }

  List<Map<String, dynamic>> _fallbackExercises(String? goal) {
    switch (goal) {
      case "lose_weight":
        return [
          {"name": "Jumping jacks", "minutes": 6},
          {"name": "Bodyweight circuit", "minutes": 12},
          {"name": "Brisk walk / incline", "minutes": 22},
        ];
      case "gain_weight":
        return [
          {"name": "Squats", "minutes": 10},
          {"name": "Romanian deadlift", "minutes": 10},
          {"name": "Bench or push-ups", "minutes": 10},
          {"name": "Rows & accessories", "minutes": 5},
        ];
      case "maintain":
        return [
          {"name": "Dynamic warm-up", "minutes": 5},
          {"name": "Bike or jog", "minutes": 15},
          {"name": "Core & mobility", "minutes": 8},
        ];
      default:
        return [
          {"name": "Full-body circuit", "minutes": 10},
          {"name": "Cardio", "minutes": 12},
          {"name": "Stretch", "minutes": 8},
        ];
    }
  }

  IconData _mealIcon(String type) {
    switch (type) {
      case "breakfast":
        return Icons.free_breakfast_outlined;
      case "lunch":
        return Icons.lunch_dining;
      case "dinner":
        return Icons.dinner_dining;
      case "snack":
        return Icons.cookie_outlined;
      default:
        return Icons.restaurant_outlined;
    }
  }

  // ── build ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= 720;

    final user = dashboard?["user"] as Map<String, dynamic>?;
    final meals = (dashboard?["todayMeals"] as List<dynamic>?) ?? [];
    final water = dashboard?["water"] as Map<String, dynamic>? ?? {};
    final challenges = (dashboard?["activeChallenges"] as List<dynamic>?) ?? [];
    final nutrition = dashboard?["nutrition"] as Map<String, dynamic>?;
    final mealIntakeLog = (dashboard?["mealIntakeLog"] as List<dynamic>?) ?? [];
    final intakeByMeal = _intakeByMealId(mealIntakeLog);
    final customIntakes = _customIntakes(mealIntakeLog);

    final String userName = user?["name"] ?? "Athlete";
    final String? rawGoal = user?["goal"] as String?;
    final String userGoalLabel = _goalReadable(rawGoal);

    final int calorieTarget =
        (nutrition?["dailyTarget"] as num?)?.toInt() ??
        _dailyTargetFromProfile(user);
    final int caloriesConsumed =
        (nutrition?["consumedToday"] as num?)?.toInt() ?? 0;
    final int remainingCalories =
        (nutrition?["remainingCalories"] as num?)?.toInt() ??
        (calorieTarget - caloriesConsumed).clamp(0, 999999);

    final int workoutGoalMins =
        (dashboard?["workoutGoalMinutes"] as num?)?.toInt() ??
        _workoutGoalMinutesForGoal(rawGoal);
    final bool usingSuggestedMeals = meals.isEmpty;
    final List<dynamic> displayMeals = usingSuggestedMeals
        ? _suggestedMealsForGoal(rawGoal, calorieTarget)
        : meals;

    final int waterTodayMl =
        int.tryParse((water["today_ml"] ?? 0).toString()) ?? 0;
    final int goalMl =
        int.tryParse((water["goal_ml"] ?? 2000).toString()) ?? 2000;
    final int goalCups =
        int.tryParse((water["goal_cups"] ?? 8).toString()) ?? 8;
    final int mlPerCup =
        int.tryParse((water["ml_per_cup"] ?? 250).toString()) ?? 250;
    final int cupsDrunk = water["cups_drunk"] != null
        ? int.tryParse(water["cups_drunk"].toString()) ??
              (waterTodayMl / mlPerCup).floor()
        : (waterTodayMl / mlPerCup).floor().clamp(0, goalCups);

    final tw = dashboard?["todayWorkout"] as Map<String, dynamic>?;
    final rawEx = tw?["exercises"] as List<dynamic>?;
    List<Map<String, dynamic>> exercises;
    int workoutMinutes;
    if (rawEx != null && rawEx.isNotEmpty) {
      exercises = rawEx
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      workoutMinutes =
          (tw?["totalMinutes"] as num?)?.toInt() ??
          exercises.fold<int>(
            0,
            (s, e) => s + ((e["minutes"] as num?)?.toInt() ?? 0),
          );
    } else {
      exercises = _fallbackExercises(rawGoal);
      workoutMinutes = exercises.fold<int>(
        0,
        (s, e) => s + ((e["minutes"] as num?)?.toInt() ?? 0),
      );
    }
    final bool workoutFromDb = rawEx != null && rawEx.isNotEmpty;

    var progressRows =
        (dashboard?["progress"] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [];
    progressRows.sort(
      (a, b) => (a["record_date"] ?? "").toString().compareTo(
        (b["record_date"] ?? "").toString(),
      ),
    );

    final double calProgress = calorieTarget > 0
        ? ((nutrition?["calorieProgress"] as num?)?.toDouble() ??
              _calorieProgressForGoal(caloriesConsumed, calorieTarget, rawGoal))
        : 0;
    final double waterProgress = goalMl > 0
        ? (waterTodayMl / goalMl).clamp(0.0, 1.0)
        : 0;
    final activity = dashboard?["activity"] as Map<String, dynamic>?;
    final int stepsToday =
        int.tryParse((activity?["stepsToday"] ?? 0).toString()) ?? 0;
    final int stepsGoal =
        int.tryParse((activity?["stepsGoal"] ?? 8000).toString()) ?? 8000;
    final double stepsProgress =
        (activity?["progress"] as num?)?.toDouble() ??
        (stepsGoal > 0 ? (stepsToday / stepsGoal).clamp(0.0, 1.0) : 0.0);
    final workoutBlock = dashboard?["workout"] as Map<String, dynamic>?;
    final int workoutCompletedMins =
        (workoutBlock?["completedMinutes"] as num?)?.toInt() ??
        (dashboard?["workoutCompletedMinutes"] as num?)?.toInt() ??
        0;
    final double workoutProgress = workoutGoalMins > 0
        ? (workoutCompletedMins / workoutGoalMins).clamp(0.0, 1.0)
        : 0;

    // ── nav callbacks ────────────────────────────────────────────────────────
    void goMeals() => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MealPlanScreen(
          token: widget.token,
          meals: displayMeals,
          intakeLog: mealIntakeLog,
          onRefresh: _fetchDashboard,
          suggestedPlan: usingSuggestedMeals,
        ),
      ),
    );
    void goWorkout() => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WorkoutSessionScreen(
          token: widget.token,
          exercises: exercises,
          totalMinutes: workoutMinutes,
          goalMinutes: workoutGoalMins,
          isSuggestedPlan: !workoutFromDb,
          onLogged: _fetchDashboard,
        ),
      ),
    );
    void goWeekPlan() => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => WorkoutPlanScreen(token: widget.token)),
    );
    void goProgress() => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProgressTrackingScreen(token: widget.token),
      ),
    ).then((_) => _fetchDashboard());
    void goWeight() => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WeightProgressScreen(token: widget.token),
      ),
    ).then((_) => _fetchDashboard());
    void goChallenges() => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChallengesScreen(token: widget.token)),
    ).then((_) => _fetchDashboard());
    void goCommunity() => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CommunityScreen(token: widget.token)),
    ).then((_) => _fetchDashboard());
    void goAi() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              AiCoachScreen(token: widget.token, goalHint: _aiHint(rawGoal)),
        ),
      );
    }

    void goNotifications() => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationScreen(token: widget.token),
      ),
    ).then((_) => _fetchDashboard());

    void goProfile() => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(token: widget.token)),
    ).then((_) => _fetchDashboard());
    void goSettings() => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          token: widget.token,
          email: user?["email"] as String? ?? "",
          userName: userName,
          userRole: user?["role"]?.toString(),
        ),
      ),
    );
    void goWater() => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WaterTrackerScreen(
          token: widget.token,
          initialMl: waterTodayMl,
          goalMl: goalMl,
          mlPerCup: mlPerCup,
        ),
      ),
    ).then((_) => _fetchDashboard());
    void goReminders() => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RemindersScreen(
          token: widget.token,
          userEmail: user?["email"] as String? ?? "",
        ),
      ),
    );
    void goAdmin() {
      final vr = user?["role"]?.toString().toLowerCase() ?? "admin";
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AdminShellScreen(token: widget.token, viewerRole: vr),
        ),
      );
    }

    void goMessages() {
      final vr = user?["role"]?.toString().toLowerCase() ?? "user";
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => finesseStaffHubEligible(vr)
              ? StaffSupportInboxScreen(token: widget.token, viewerRole: vr)
              : SupportChatScreen(token: widget.token),
        ),
      );
    }

    final body = _DashboardBody(
      isLoading: isLoading,
      error: error,
      onRetry: _fetchDashboard,
      user: user,
      dashboard: dashboard,
      userName: userName,
      rawGoal: rawGoal,
      userGoalLabel: userGoalLabel,
      calorieTarget: calorieTarget,

      caloriesConsumed: caloriesConsumed,
      remainingCalories: remainingCalories,
      calProgress: calProgress,
      nutrition: nutrition,
      cupsDrunk: cupsDrunk,
      goalCups: goalCups,
      waterProgress: waterProgress,
      waterTodayMl: waterTodayMl,
      goalMl: goalMl,
      mlPerCup: mlPerCup,
      stepsToday: stepsToday,
      stepsGoal: stepsGoal,
      stepsProgress: stepsProgress,
      healthStepsSynced: _healthStepsSynced,
      workoutGoalMins: workoutGoalMins,
      workoutMinutes: workoutMinutes,
      workoutCompletedMins: workoutCompletedMins,
      workoutProgress: workoutProgress,
      exercises: exercises,
      workoutFromDb: workoutFromDb,
      progressRows: progressRows,
      challenges: challenges,
      displayMeals: displayMeals,
      mealIntakeLog: mealIntakeLog,
      intakeByMeal: intakeByMeal,
      customIntakes: customIntakes,
      usingSuggestedMeals: usingSuggestedMeals,
      goalProgressCaption: _goalProgressCaption(rawGoal),
      aiHint: _aiHint(rawGoal),
      token: widget.token,
      mealIconOf: _mealIcon,
      onRefresh: _fetchDashboard,
      onGoMeals: goMeals,
      onGoWorkout: goWorkout,
      onGoWeekPlan: goWeekPlan,
      onGoProgress: goProgress,
      onGoWeight: goWeight,
      onGoChallenges: goChallenges,
      onGoAi: goAi,
      onGoWater: goWater,
      onGoReminders: goReminders,
      onOpenGeneratedWorkout: _openGeneratedWorkout,
      onGoProfile: goProfile,
    );

    if (isWide) {
      return Scaffold(
        backgroundColor: p.scaffold,
        body: ClipRect(
          child: Row(
            children: [
              _DesktopSidebar(
                palette: p,
                expanded: _sidebarExpanded,
                onToggle: () =>
                    setState(() => _sidebarExpanded = !_sidebarExpanded),
                active: _activeNav,
                userName: userName,
                userGoalLabel: userGoalLabel,
                avatarLetter: userName.isNotEmpty ? userName[0] : "?",
                profileImageDataUrl: user?["profile_image"]?.toString(),
                userRole: user?["role"]?.toString(),
                showAdmin:
                    user != null &&
                    finesseStaffHubEligible(user["role"]?.toString()),
                onNav: (item) {
                  setState(() => _activeNav = item);
                  switch (item) {
                    case _NavItem.overview:
                      _fetchDashboard();
                      break;
                    case _NavItem.meals:
                      goMeals();
                      break;
                    case _NavItem.workout:
                      goWorkout();
                      break;
                    case _NavItem.water:
                      goWater();
                      break;
                    case _NavItem.progress:
                      goProgress();
                      break;
                    case _NavItem.challenges:
                      goChallenges();
                      break;
                    case _NavItem.community:
                      goCommunity();
                      break;
                    case _NavItem.aiCoach:
                      goAi();
                      break;
                    case _NavItem.settings:
                      goSettings();
                      break;
                  }
                },
                onProfile: goProfile,
                onAdmin: goAdmin,
                onSettings: goSettings,
              ),
              Expanded(
                child: Column(
                  children: [
                    _TopBar(
                      palette: p,
                      userName: userName,
                      userGoalLabel: userGoalLabel,
                      avatarLetter: userName.isNotEmpty ? userName[0] : "?",
                      profileImageDataUrl: user?["profile_image"]?.toString(),
                      calorieTarget: calorieTarget,
                      remainingCalories: remainingCalories,
                      onProfile: goProfile,
                      onMessages: goMessages,
                      onNotifications: goNotifications,
                      onSettings: goSettings,
                      onRefresh: _fetchDashboard,
                    ),
                    Expanded(child: body),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: p.scaffold,
      body: Column(
        children: [
          _TopBar(
            palette: p,
            userName: userName,
            userGoalLabel: userGoalLabel,
            avatarLetter: userName.isNotEmpty ? userName[0] : "?",
            profileImageDataUrl: user?["profile_image"]?.toString(),
            calorieTarget: calorieTarget,
            remainingCalories: remainingCalories,
            onProfile: goProfile,
            onMessages: goMessages,
            onNotifications: goNotifications,
            onSettings: goSettings,
            onRefresh: _fetchDashboard,
          ),
          Expanded(child: body),
        ],
      ),
      bottomNavigationBar: _MobileBottomNav(
        palette: p,
        active: _activeNav,
        onNav: (item) {
          setState(() => _activeNav = item);
          switch (item) {
            case _NavItem.meals:
              goMeals();
              break;
            case _NavItem.workout:
              goWorkout();
              break;
            case _NavItem.water:
              goWater();
              break;
            case _NavItem.progress:
              goProgress();
              break;
            case _NavItem.challenges:
              goChallenges();
              break;
            case _NavItem.community:
              goCommunity();
              break;
            case _NavItem.aiCoach:
              goAi();
              break;
            case _NavItem.settings:
              goSettings();
              break;
            default:
              break;
          }
        },
      ),
    );
  }

  Future<void> _openGeneratedWorkout({
    required String experience,
    required int workoutGoalMins,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    Map<String, dynamic>? pack;
    try {
      pack = await WorkoutGeneratorApi.generate(
        widget.token,
        experience: experience,
      );
    } catch (_) {
      pack = null;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    if (pack == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text("Network error — try again.")),
      );
      return;
    }
    final rawList = pack["exercises"] as List<dynamic>? ?? [];
    final exList = rawList
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final mins = (pack["totalMinutes"] as num?)?.toInt() ?? 0;
    if (exList.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text("No workout available.")),
      );
      return;
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => WorkoutSessionScreen(
          token: widget.token,
          exercises: exList,
          totalMinutes: mins > 0 ? mins : workoutGoalMins,
          goalMinutes: workoutGoalMins,
          isSuggestedPlan: true,
          onLogged: _fetchDashboard,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// TOP BAR  ─ palette-aware, replaces the hardcoded light-only header
// ═══════════════════════════════════════════════════════════════════════════════

class _TopBar extends StatelessWidget {
  final _Palette palette;
  final String userName, userGoalLabel, avatarLetter;
  final String? profileImageDataUrl;
  final int calorieTarget, remainingCalories;
  final VoidCallback onProfile,
      onMessages,
      onNotifications,
      onSettings,
      onRefresh;

  const _TopBar({
    required this.palette,
    required this.userName,
    required this.userGoalLabel,
    required this.avatarLetter,
    this.profileImageDataUrl,
    required this.calorieTarget,
    required this.remainingCalories,
    required this.onProfile,
    required this.onMessages,
    required this.onNotifications,
    required this.onSettings,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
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
              // Avatar
              _Tappable(
                onTap: onProfile,
                borderRadius: BorderRadius.circular(40),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: ProfileAvatar(
                    profileImageDataUrl: profileImageDataUrl,
                    radius: 20,
                    letter: avatarLetter,
                    backgroundColor: _accentStart.withValues(alpha: 0.12),
                    foregroundColor: _accentStart,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Name + calories
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Hey, $userName 👋",
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.bolt_rounded, size: 13, color: _accentStart),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            "$remainingCalories / $calorieTarget kcal",
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Refresh
              _Tappable(
                onTap: onRefresh,
                child: Container(
                  width: 36,
                  height: 36,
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
              const SizedBox(width: 8),
              _Tappable(
                onTap: onNotifications,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.notifications_outlined,
                    color: const Color(0xFFF59E0B),
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _Tappable(
                onTap: onMessages,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: const Color(0xFF06B6D4),
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _Tappable(
                onTap: onSettings,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.settings_outlined,
                    color: p.textSecondary,
                    size: 18,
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

// ═══════════════════════════════════════════════════════════════════════════════
// DESKTOP SIDEBAR  ─ palette-aware + hover on nav tiles
// ═══════════════════════════════════════════════════════════════════════════════

class _DesktopSidebar extends StatelessWidget {
  final _Palette palette;
  final bool expanded;
  final VoidCallback onToggle;
  final _NavItem active;
  final String userName, userGoalLabel, avatarLetter;
  final String? profileImageDataUrl, userRole;
  final bool showAdmin;
  final void Function(_NavItem) onNav;
  final VoidCallback onProfile, onAdmin, onSettings;

  const _DesktopSidebar({
    required this.palette,
    required this.expanded,
    required this.onToggle,
    required this.active,
    required this.userName,
    required this.userGoalLabel,
    required this.avatarLetter,
    this.profileImageDataUrl,
    this.userRole,
    required this.showAdmin,
    required this.onNav,
    required this.onProfile,
    required this.onAdmin,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final w = expanded ? 220.0 : 88.0;

    Widget navTile(_NavItem item, IconData icon, String label) {
      final sel = active == item;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: _Tappable(
          onTap: () => onNav(item),
          borderRadius: BorderRadius.circular(14),
          hoverColor: sel
              ? Colors.transparent
              : _accentStart.withValues(alpha: 0.07),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(
              gradient: sel
                  ? const LinearGradient(colors: [_accentStart, _accentEnd])
                  : null,
              borderRadius: BorderRadius.circular(14),
              boxShadow: sel
                  ? [
                      BoxShadow(
                        color: _accentStart.withValues(alpha: 0.30),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: expanded ? 14 : 16,
                vertical: 12,
              ),
              child: Row(
                mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color: sel ? Colors.white : p.textSecondary,
                  ),
                  if (expanded) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: sel ? Colors.white : p.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      width: w,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(right: BorderSide(color: p.divider, width: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.30 : 0.06),
            blurRadius: 24,
            offset: const Offset(4, 0),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Logo row
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 14, 8, 10),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final showText = expanded && constraints.maxWidth > 80;
                  return Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [_accentStart, _accentEnd],
                          ),
                        ),
                        child: const Icon(
                          Icons.fitness_center_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      if (showText) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Finesse",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: p.textPrimary,
                              letterSpacing: -0.4,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                          ),
                        ),
                      ] else
                        const Spacer(),
                      _Tappable(
                        onTap: onToggle,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: p.iconBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            expanded ? Icons.chevron_left : Icons.chevron_right,
                            color: p.textCaption,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            // Profile tile
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: _Tappable(
                onTap: onProfile,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    mainAxisSize: expanded
                        ? MainAxisSize.max
                        : MainAxisSize.min,
                    children: [
                      ProfileAvatar(
                        profileImageDataUrl: profileImageDataUrl,
                        radius: 20,
                        letter: avatarLetter,
                        backgroundColor: _accentStart.withValues(alpha: 0.12),
                        foregroundColor: _accentStart,
                      ),
                      if (expanded) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                              Text(
                                userGoalLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: p.textCaption,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.edit_outlined,
                          size: 14,
                          color: p.textCaption,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Divider(
              height: 1,
              thickness: 0.5,
              color: p.divider,
              indent: 16,
              endIndent: 16,
            ),
            const SizedBox(height: 4),
            // Nav items
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (expanded) _sidebarLabel("MAIN", p),
                    navTile(
                      _NavItem.overview,
                      Icons.dashboard_rounded,
                      "Overview",
                    ),
                    navTile(
                      _NavItem.meals,
                      Icons.restaurant_menu_rounded,
                      "Meals",
                    ),
                    navTile(
                      _NavItem.workout,
                      Icons.fitness_center_rounded,
                      "Workout",
                    ),
                    navTile(_NavItem.water, Icons.water_drop_outlined, "Water"),
                    if (expanded) _sidebarLabel("TRACK", p),
                    navTile(
                      _NavItem.progress,
                      Icons.insights_rounded,
                      "Progress",
                    ),
                    navTile(
                      _NavItem.challenges,
                      Icons.emoji_events_rounded,
                      "Challenges",
                    ),
                    navTile(
                      _NavItem.community,
                      Icons.people_rounded,
                      "Community",
                    ),
                    if (expanded) _sidebarLabel("TOOLS", p),
                    navTile(
                      _NavItem.aiCoach,
                      Icons.auto_awesome_rounded,
                      "AI Coach",
                    ),
                  ],
                ),
              ),
            ),
            Divider(
              height: 1,
              thickness: 0.5,
              color: p.divider,
              indent: 16,
              endIndent: 16,
            ),
            if (showAdmin)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: _Tappable(
                  onTap: onAdmin,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: expanded ? 14 : 16,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisSize: expanded
                          ? MainAxisSize.max
                          : MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.admin_panel_settings_rounded,
                          size: 20,
                          color: _accentStart,
                        ),
                        if (expanded) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Admin Panel",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _accentStart,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            navTile(_NavItem.settings, Icons.settings_outlined, "Settings"),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _sidebarLabel(String text, _Palette p) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        color: p.textCaption,
      ),
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// MOBILE BOTTOM NAV  ─ palette-aware
// ═══════════════════════════════════════════════════════════════════════════════

class _MobileBottomNav extends StatelessWidget {
  final _Palette palette;
  final _NavItem active;
  final void Function(_NavItem) onNav;

  const _MobileBottomNav({
    required this.palette,
    required this.active,
    required this.onNav,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;

    Widget item(_NavItem nav, IconData icon, String label) {
      final sel = active == nav;
      return Expanded(
        child: _Tappable(
          onTap: () => onNav(nav),
          borderRadius: BorderRadius.circular(0),
          hoverColor: _accentStart.withValues(alpha: 0.05),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: sel
                        ? _accentStart.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    icon,
                    size: 22,
                    color: sel ? _accentStart : p.textCaption,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: sel ? _accentStart : p.textCaption,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(top: BorderSide(color: p.divider, width: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            item(_NavItem.overview, Icons.dashboard_rounded, "Home"),
            item(_NavItem.meals, Icons.restaurant_menu_rounded, "Meals"),
            item(_NavItem.workout, Icons.fitness_center_rounded, "Workout"),
            item(_NavItem.community, Icons.people_rounded, "Community"),
            item(_NavItem.aiCoach, Icons.auto_awesome_rounded, "AI Coach"),
            item(_NavItem.settings, Icons.settings_outlined, "More"),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DASHBOARD BODY  ─ all interactive elements wrapped in _Tappable
// ═══════════════════════════════════════════════════════════════════════════════

class _DashboardBody extends StatelessWidget {
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final Map<String, dynamic>? user, dashboard, nutrition;
  final String userName, userGoalLabel;
  final String? rawGoal;
  final int calorieTarget, caloriesConsumed, remainingCalories;
  final double calProgress;
  final int cupsDrunk, goalCups;
  final double waterProgress;
  final int waterTodayMl, goalMl, mlPerCup;
  final int stepsToday, stepsGoal;
  final double stepsProgress;
  final bool? healthStepsSynced;
  final int workoutGoalMins, workoutMinutes, workoutCompletedMins;
  final double workoutProgress;
  final List<Map<String, dynamic>> exercises;
  final bool workoutFromDb;
  final List<Map<String, dynamic>> progressRows;
  final List<dynamic> challenges, displayMeals, mealIntakeLog;
  final Map<int, Map<String, dynamic>> intakeByMeal;
  final List<Map<String, dynamic>> customIntakes;
  final bool usingSuggestedMeals;
  final String goalProgressCaption, aiHint, token;
  final IconData Function(String) mealIconOf;
  final VoidCallback onRefresh, onGoMeals, onGoWorkout, onGoWeekPlan;
  final VoidCallback onGoProgress, onGoWeight, onGoChallenges;
  final VoidCallback onGoAi, onGoWater, onGoReminders, onGoProfile;
  final Future<void> Function({
    required String experience,
    required int workoutGoalMins,
  })
  onOpenGeneratedWorkout;

  const _DashboardBody({
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.user,
    required this.dashboard,
    required this.userName,
    required this.rawGoal,
    required this.userGoalLabel,
    required this.calorieTarget,
    required this.caloriesConsumed,
    required this.remainingCalories,
    required this.calProgress,
    required this.nutrition,
    required this.cupsDrunk,
    required this.goalCups,
    required this.waterProgress,
    required this.waterTodayMl,
    required this.goalMl,
    required this.mlPerCup,
    required this.stepsToday,
    required this.stepsGoal,
    required this.stepsProgress,
    required this.healthStepsSynced,
    required this.workoutGoalMins,
    required this.workoutMinutes,
    required this.workoutCompletedMins,
    required this.workoutProgress,
    required this.exercises,
    required this.workoutFromDb,
    required this.progressRows,
    required this.challenges,
    required this.displayMeals,
    required this.mealIntakeLog,
    required this.intakeByMeal,
    required this.customIntakes,
    required this.usingSuggestedMeals,
    required this.goalProgressCaption,
    required this.aiHint,
    required this.token,
    required this.mealIconOf,
    required this.onRefresh,
    required this.onGoMeals,
    required this.onGoWorkout,
    required this.onGoWeekPlan,
    required this.onGoProgress,
    required this.onGoWeight,
    required this.onGoChallenges,
    required this.onGoAi,
    required this.onGoWater,
    required this.onGoReminders,
    required this.onOpenGeneratedWorkout,
    required this.onGoProfile,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) return _LoadingView();
    if (error != null) return _ErrorView(error: error!, onRetry: onRetry);
    final isMobile = MediaQuery.of(context).size.width <= 600;

    return RefreshIndicator(
      color: _accentStart,
      onRefresh: () async => onRefresh(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _StatCardsRow(
                  caloriesConsumed: caloriesConsumed,
                  calorieTarget: calorieTarget,
                  calProgress: calProgress,
                  cupsDrunk: cupsDrunk,
                  goalCups: goalCups,
                  waterProgress: waterProgress,
                  workoutCompletedMins: workoutCompletedMins,
                  workoutGoalMins: workoutGoalMins,
                  workoutProgress: workoutProgress,
                  stepsToday: stepsToday,
                  stepsGoal: stepsGoal,
                  stepsProgress: stepsProgress,
                  showSteps: isMobile,
                  onTapWater: onGoWater,
                  onTapWorkout: onGoWorkout,
                ),
                const SizedBox(height: 16),
                _MotivationStrip(text: goalProgressCaption),

                Builder(
                  builder: (context) {
                    final sub = SubscriptionService.fromDashboard(dashboard);
                    if (sub == null || sub.isPro || !sub.needsUpgrade) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Material(
                        color: const Color(0xFF7C6EFA).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProSubscriptionScreen(
                                token: token,
                                initial: sub,
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.lock_rounded,
                                  color: Color(0xFF7C6EFA),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    sub.reason == 'trial_expired'
                                        ? 'انتهت تجربتك المجانية — اشترك في Pro للمتابعة'
                                        : 'اشترك في Pro لفتح المميزات',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),

                if (dashboard?["progressInsight"] != null) ...[
                  const SizedBox(height: 12),
                  _HomeInsightCard(
                    data: Map<String, dynamic>.from(
                      dashboard!["progressInsight"] as Map,
                    ),
                  ),
                ],
                if (dashboard?["gamification"] != null) ...[
                  const SizedBox(height: 10),
                  _GamificationHomeCard(
                    data: Map<String, dynamic>.from(
                      dashboard!["gamification"] as Map,
                    ),
                  ),
                ],
                if (nutrition != null &&
                    ((nutrition!["bmr"] != null) ||
                        (nutrition!["tdee"] != null))) ...[
                  const SizedBox(height: 10),
                  _MetabolicSnapshotCard(
                    bmr: (nutrition!["bmr"] as num?)?.toDouble(),
                    tdee: (nutrition!["tdee"] as num?)?.toDouble(),
                    dailyTarget: calorieTarget,
                  ),
                ],
                const SizedBox(height: 18),
                _GenerateWorkoutButton(
                  onPressed: () async {
                    final exp = await showModalBottomSheet<String>(
                      context: context,
                      showDragHandle: true,
                      builder: (ctx) => SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              leading: const Icon(Icons.spa_outlined),
                              title: const Text("Beginner · easier moves"),
                              onTap: () => Navigator.pop(ctx, "beginner"),
                            ),
                            ListTile(
                              leading: const Icon(Icons.trending_flat),
                              title: const Text("Intermediate · balanced"),
                              onTap: () => Navigator.pop(ctx, "intermediate"),
                            ),
                            ListTile(
                              leading: const Icon(Icons.whatshot),
                              title: const Text("Advanced · more volume"),
                              onTap: () => Navigator.pop(ctx, "advanced"),
                            ),
                          ],
                        ),
                      ),
                    );
                    if (exp == null) return;
                    await onOpenGeneratedWorkout(
                      experience: exp,
                      workoutGoalMins: workoutGoalMins,
                    );
                  },
                ),
                const SizedBox(height: 20),
                _TwoColOrStack(
                  left: _MealsSectionCard(
                    token: token,
                    displayMeals: displayMeals,
                    mealIntakeLog: mealIntakeLog,
                    intakeByMeal: intakeByMeal,
                    customIntakes: customIntakes,
                    usingSuggestedMeals: usingSuggestedMeals,
                    calorieTarget: calorieTarget,
                    caloriesConsumed: caloriesConsumed,
                    rawGoal: rawGoal,
                    mealIconOf: mealIconOf,
                    onChanged: onRefresh,
                    onFullPlan: onGoMeals,
                  ),
                  right: _WorkoutSectionCard(
                    exercises: exercises,
                    workoutMinutes: workoutMinutes,
                    workoutFromDb: workoutFromDb,
                    onStart: onGoWorkout,
                    onWeekPlan: onGoWeekPlan,
                  ),
                ),
                const SizedBox(height: 16),
                _TwoColOrStack(
                  left: _WeightChartCard(
                    progressRows: progressRows,
                    fallbackWeight:
                        double.tryParse(user?["weight"]?.toString() ?? "") ??
                        70,
                    userGoal: rawGoal,
                    onTrack: onGoWeight,
                  ),
                  right: _AiCoachHomeCard(hint: aiHint, onTap: onGoAi),
                ),
                const SizedBox(height: 16),
                _WaterCard(
                  cupsDrunk: cupsDrunk,
                  goalCups: goalCups,
                  waterProgress: waterProgress,
                  onAdd: onGoWater,
                ),
                const SizedBox(height: 14),
                if (isMobile) ...[
                  _StepsCard(
                    stepsToday: stepsToday,
                    stepsGoal: stepsGoal,
                    stepsProgress: stepsProgress,
                  ),
                  const SizedBox(height: 16),
                ],
                _SectionHeader(
                  title: "Challenges",
                  icon: Icons.emoji_events_rounded,
                  iconColor: const Color(0xFFEAB308),
                  actionLabel: "Browse all",
                  onAction: onGoChallenges,
                ),
                const SizedBox(height: 10),
                if (challenges.isEmpty)
                  const _EmptyHint(
                    text: "No active challenges. Join one to stay motivated!",
                  )
                else
                  ...challenges.map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ChallengeTile(
                        challenge: c as Map<String, dynamic>,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                _SectionHeader(
                  title: "Quick actions",
                  icon: Icons.bolt_rounded,
                  iconColor: _accentStart,
                ),
                const SizedBox(height: 12),
                _QuickActionsGrid(
                  onEditProfile: user == null ? null : onGoProfile,
                  onReminders: user == null ? null : onGoReminders,
                  onWeekPlan: onGoWeekPlan,
                  onProgress: onGoProgress,
                  onChallenges: user == null ? null : onGoChallenges,
                  onLogMeal: onGoMeals,
                  onWorkout: onGoWorkout,
                  onAi: onGoAi,
                ),
                const SizedBox(height: 28),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ── two-col on wide, stacked on narrow ────────────────────────────────────────
class _TwoColOrStack extends StatelessWidget {
  final Widget left, right;
  const _TwoColOrStack({required this.left, required this.right});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width > 640) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: left),
            const SizedBox(width: 14),
            Expanded(child: right),
          ],
        ),
      );
    }
    return Column(children: [left, const SizedBox(height: 14), right]);
  }
}

// ══════════════════════════════════════════════════════════
// All remaining widgets below are unchanged from original
// except _FilledBtn / _OutlineBtn / _IconOutlineBtn which
// now use _Tappable internally for hover.
// ══════════════════════════════════════════════════════════

class _StatCardsRow extends StatelessWidget {
  final int caloriesConsumed,
      calorieTarget,
      cupsDrunk,
      goalCups,
      workoutCompletedMins,
      workoutGoalMins,
      stepsToday,
      stepsGoal;
  final double calProgress, waterProgress, workoutProgress, stepsProgress;
  final bool showSteps;
  final VoidCallback onTapWater, onTapWorkout;

  const _StatCardsRow({
    required this.caloriesConsumed,
    required this.calorieTarget,
    required this.calProgress,
    required this.cupsDrunk,
    required this.goalCups,
    required this.waterProgress,
    required this.workoutCompletedMins,
    required this.workoutGoalMins,
    required this.workoutProgress,
    required this.stepsToday,
    required this.stepsGoal,
    required this.stepsProgress,
    required this.showSteps,
    required this.onTapWater,
    required this.onTapWorkout,
  });

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      _StatCard(
        icon: Icons.local_fire_department_rounded,
        label: "Calories",
        value: "$caloriesConsumed",
        sub: "/ $calorieTarget",
        progress: calProgress,
        accent: caloriesConsumed > calorieTarget
            ? const Color(0xFFEF4444)
            : const Color(0xFF14B8A6),
      ),
      _StatCard(
        icon: Icons.water_drop_rounded,
        label: "Water",
        value: "$cupsDrunk",
        sub: "/ $goalCups cups",
        progress: waterProgress,
        accent: const Color(0xFF38BDF8),
        onTap: onTapWater,
      ),
      _StatCard(
        icon: Icons.directions_run_rounded,
        label: "Workout",
        value: "$workoutCompletedMins",
        sub: "/ $workoutGoalMins min",
        progress: workoutProgress,
        accent: const Color(0xFFF59E0B),
        onTap: onTapWorkout,
      ),
      if (showSteps)
        _StatCard(
          icon: Icons.directions_walk_rounded,
          label: "Steps",
          value: "$stepsToday",
          sub: "/ $stepsGoal",
          progress: stepsProgress,
          accent: const Color(0xFF4ADE80),
        ),
    ];
    return LayoutBuilder(
      builder: (ctx, box) {
        final n = cards.length;
        const gap = 10.0;
        if (n > 3) {
          final cardW = (box.maxWidth - gap) / 2;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: cards.map((c) => SizedBox(width: cardW, child: c)).toList(),
          );
        }
        final cardW = (box.maxWidth - gap * (n - 1)) / n;
        return Row(
          children: [
            for (int i = 0; i < n; i++) ...[
              if (i > 0) SizedBox(width: gap),
              SizedBox(width: cardW, child: cards[i]),
            ],
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label, value, sub;
  final double progress;
  final Color accent;
  final VoidCallback? onTap;
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    required this.progress,
    required this.accent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final pct = (progress * 100).round();
    return _Tappable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      hoverColor: accent.withValues(alpha: 0.07),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.2)),
          boxShadow: p.isDark
              ? null
              : [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.10),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 16, color: accent),
                ),
                Text(
                  "$pct%",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: p.textPrimary,
                letterSpacing: -0.5,
                height: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: p.textCaption,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 4,
                backgroundColor: accent.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation(accent),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: p.textCaption,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MotivationStrip extends StatelessWidget {
  final String text;
  const _MotivationStrip({required this.text});
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _accentStart.withValues(alpha: p.isDark ? 0.10 : 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _accentStart.withValues(alpha: p.isDark ? 0.30 : 0.20),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _accentStart.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 18,
              color: _accentStart,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.4,
                color: p.isDark ? _accentEnd : _accentStart,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GenerateWorkoutButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _GenerateWorkoutButton({required this.onPressed});
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return _Tappable(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(14),
      hoverColor: _accentStart.withValues(alpha: 0.07),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: _accentStart.withValues(alpha: p.isDark ? 0.08 : 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _accentStart.withValues(alpha: 0.40),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.auto_fix_high_rounded,
              size: 18,
              color: _accentStart,
            ),
            const SizedBox(width: 8),
            const Text(
              "Generate my workout",
              style: TextStyle(
                color: _accentStart,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _SectionHeader({
    required this.title,
    required this.icon,
    required this.iconColor,
    this.actionLabel,
    this.onAction,
  });
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Row(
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
        if (actionLabel != null && onAction != null)
          _Tappable(
            onTap: onAction,
            borderRadius: BorderRadius.circular(8),
            hoverColor: iconColor.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(
                actionLabel!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: iconColor,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Returns a warning message when calories are exceeded, null otherwise.
Future<String?> _calorieOverageWarning(
  int consumed,
  int target,
  String? goal,
) async {
  if (consumed <= target) return null;
  final diff = consumed - target;

  // ← اقرأ اللغة المخزنة
  final prefs = await SharedPreferences.getInstance();
  final lang = prefs.getString('finesse_language') ?? 'en';
  final isAr = lang == 'ar';

  switch (goal) {
    case "lose_weight":
      return isAr
          ? "أكلت زيادة kcal زيادة عن هدفك اليومي 🔴 — حاول تقلل بالوجبة الجاية عشان توصل لهدف خسارة الوزن."
          : "You ate extra kcal over your daily goal 🔴 — try to eat less next meal to reach your weight loss goal.";
    case "gain_weight":
      return isAr
          ? "أكلت زيادة kcal زيادة عن هدفك — تأكد إن الزيادة من بروتين مش من سكر أو دهون."
          : "You ate extra kcal over your goal — make sure the extra comes from protein, not sugar or fat.";
    default:
      return isAr
          ? "أكلت زيادة kcal زيادة عن هدفك اليومي — حاول تتحرك أكثر أو تخفف بالوجبة الجاية."
          : "You ate extra kcal over your daily goal — try to move more or eat less next meal.";
  }
}

class _MealsSectionCard extends StatelessWidget {
  final String token;
  final List<dynamic> displayMeals, mealIntakeLog;
  final Map<int, Map<String, dynamic>> intakeByMeal;
  final List<Map<String, dynamic>> customIntakes;
  final bool usingSuggestedMeals;
  final int calorieTarget;
  final int caloriesConsumed;
  final String? rawGoal;
  final IconData Function(String) mealIconOf;
  final VoidCallback onChanged, onFullPlan;
  const _MealsSectionCard({
    required this.token,
    required this.displayMeals,
    required this.mealIntakeLog,
    required this.intakeByMeal,
    required this.customIntakes,
    required this.usingSuggestedMeals,
    required this.calorieTarget,
    required this.caloriesConsumed,
    required this.rawGoal,
    required this.mealIconOf,
    required this.onChanged,
    required this.onFullPlan,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeader(
            title: "Meals today",
            icon: Icons.restaurant_rounded,
            iconColor: const Color(0xFFEA580C),
          ),
          const SizedBox(height: 12),
          FutureBuilder<String?>(
            future: _calorieOverageWarning(
              caloriesConsumed,
              calorieTarget,
              rawGoal,
            ),
            builder: (ctx, snapshot) {
              final warning = snapshot.data;
              if (warning == null) return const SizedBox.shrink();
              final isAr = Localizations.localeOf(ctx).languageCode == 'ar';
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(
                    0xFFEF4444,
                  ).withValues(alpha: p.isDark ? 0.12 : 0.07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.warning_amber_rounded,
                        size: 17,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr
                                ? "تجاوزت الكالوريز المحسوبة!"
                                : "Daily calorie limit exceeded!",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFFEF4444),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            warning,
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          if (usingSuggestedMeals)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: const Color(
                  0xFFF59E0B,
                ).withValues(alpha: p.isDark ? 0.10 : 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.30),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 16,
                    color: Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Suggested for your goal — tap to log.",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ...displayMeals.take(3).map((m) {
            final map = m as Map<String, dynamic>;
            final midRaw = map["meal_id"];
            final mealId = midRaw is num
                ? midRaw.toInt()
                : int.tryParse(midRaw?.toString() ?? "");
            final planned = (map["calories"] as num?)?.toInt() ?? 0;
            final cat = map["category_name"]?.toString();
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MealLogTile(
                token: token,
                icon: mealIconOf((map["meal_type"] ?? "").toString()),
                mealType: (map["meal_type"] ?? "").toString(),
                name: (map["name"] ?? "").toString(),
                plannedCalories: planned,
                categoryName: (cat != null && cat.isNotEmpty) ? cat : null,
                mealId: mealId,
                isSuggested: usingSuggestedMeals,
                loggedIntake: mealId != null ? intakeByMeal[mealId] : null,
                onChanged: onChanged,
              ),
            );
          }),
          if (customIntakes.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 6, top: 2),
              child: Text(
                "Other foods logged",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.textCaption,
                ),
              ),
            ),
            ...customIntakes.map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _CustomIntakeChip(
                  label: (e["note"]?.toString() ?? "").isEmpty
                      ? "Snack / other"
                      : e["note"].toString(),
                  calories: (e["calories"] as num?)?.toInt() ?? 0,
                  onRemove: () async {
                    final id = e["intake_id"];
                    final iid = id is num
                        ? id.toInt()
                        : int.tryParse(id?.toString() ?? "");
                    if (iid == null) return;
                    final ok = await MealIntakeService.deleteEntry(
                      token: token,
                      intakeId: iid,
                    );
                    if (ok) onChanged();
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _OutlineBtn(
                  label: "Log extra",
                  icon: Icons.add_rounded,
                  color: const Color(0xFFEA580C),
                  onTap: () => showCustomMealIntakeSheet(
                    context: context,
                    token: token,
                    onChanged: onChanged,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _FilledBtn(
                  label: "Full plan",
                  icon: Icons.menu_book_rounded,
                  color: const Color(0xFF059669),
                  onTap: onFullPlan,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WorkoutSectionCard extends StatelessWidget {
  final List<Map<String, dynamic>> exercises;
  final int workoutMinutes;
  final bool workoutFromDb;
  final VoidCallback onStart, onWeekPlan;
  const _WorkoutSectionCard({
    required this.exercises,
    required this.workoutMinutes,
    required this.workoutFromDb,
    required this.onStart,
    required this.onWeekPlan,
  });
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final preview = exercises.take(4).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeader(
            title: "Today's workout",
            icon: Icons.fitness_center_rounded,
            iconColor: const Color(0xFFF59E0B),
          ),
          const SizedBox(height: 12),
          if (!workoutFromDb)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                "No saved plan — showing goal-aligned suggestion.",
                style: TextStyle(fontSize: 12, color: p.textCaption),
              ),
            ),
          ...preview.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF59E0B),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      (e["name"] ?? "").toString(),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  if ((e["minutes"] as num?) != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        "${e["minutes"]}m",
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _FilledBtn(
                  label: "Start · ~$workoutMinutes min",
                  icon: Icons.play_arrow_rounded,
                  color: _accentStart,
                  onTap: onStart,
                ),
              ),
              const SizedBox(width: 10),
              _IconOutlineBtn(
                icon: Icons.calendar_view_week_rounded,
                color: const Color(0xFFF59E0B),
                onTap: onWeekPlan,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaterCard extends StatelessWidget {
  final int cupsDrunk, goalCups;
  final double waterProgress;
  final VoidCallback onAdd;
  const _WaterCard({
    required this.cupsDrunk,
    required this.goalCups,
    required this.waterProgress,
    required this.onAdd,
  });
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    const accent = Color(0xFF0EA5E9);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accent.withValues(alpha: p.isDark ? 0.30 : 0.25),
        ),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: accent.withValues(alpha: 0.07),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  value: waterProgress.clamp(0.0, 1.0),
                  strokeWidth: 7,
                  backgroundColor: accent.withValues(alpha: 0.15),
                  color: accent,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.water_drop_rounded, color: accent, size: 22),
                  Text(
                    "${(waterProgress * 100).round()}%",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Hydration",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "$cupsDrunk of $goalCups cups today",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.isDark
                        ? const Color(0xFF7DD3FC)
                        : const Color(0xFF0369A1),
                  ),
                ),
                const SizedBox(height: 12),
                _FilledBtn(
                  label: "Add a cup",
                  icon: Icons.add_rounded,
                  color: accent,
                  onTap: onAdd,
                  compact: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepsCard extends StatelessWidget {
  final int stepsToday, stepsGoal;
  final double stepsProgress;
  const _StepsCard({
    required this.stepsToday,
    required this.stepsGoal,
    required this.stepsProgress,
  });
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    const accent = Color(0xFF22C55E);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accent.withValues(alpha: p.isDark ? 0.30 : 0.25),
        ),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: accent.withValues(alpha: 0.07),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  value: stepsProgress.clamp(0.0, 1.0),
                  strokeWidth: 7,
                  backgroundColor: accent.withValues(alpha: 0.15),
                  color: accent,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.directions_walk_rounded,
                    color: accent,
                    size: 22,
                  ),
                  Text(
                    "${(stepsProgress * 100).round()}%",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Steps today",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "$stepsToday / $stepsGoal steps",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.isDark
                        ? const Color(0xFF86EFAC)
                        : const Color(0xFF15803D),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Synced from Apple Health or Google Health Connect.",
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.25,
                    color: p.textCaption,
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

class _QuickActionsGrid extends StatelessWidget {
  final VoidCallback? onEditProfile, onReminders, onChallenges;
  final VoidCallback onWeekPlan, onProgress, onLogMeal, onWorkout, onAi;
  const _QuickActionsGrid({
    required this.onEditProfile,
    required this.onReminders,
    required this.onWeekPlan,
    required this.onProgress,
    required this.onChallenges,
    required this.onLogMeal,
    required this.onWorkout,
    required this.onAi,
  });

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final items = [
      _QAItem("Profile", Icons.person, const Color(0xFF6366F1), onEditProfile),
      _QAItem(
        "Reminders",
        Icons.notifications,
        const Color(0xFFF59E0B),
        onReminders,
      ),
      _QAItem("Week Plan", Icons.calendar_view_week, _accentStart, onWeekPlan),
      _QAItem("Progress", Icons.insights, const Color(0xFF8B5CF6), onProgress),
      _QAItem(
        "Challenges",
        Icons.emoji_events,
        const Color(0xFFEAB308),
        onChallenges,
      ),
      _QAItem(
        "Meals",
        Icons.restaurant_menu,
        const Color(0xFFEA580C),
        onLogMeal,
      ),
      _QAItem(
        "Workout",
        Icons.fitness_center,
        const Color(0xFFEC4899),
        onWorkout,
      ),
      _QAItem("AI Coach", Icons.auto_awesome, const Color(0xFF06B6D4), onAi),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isWide ? 8 : 4,
        mainAxisSpacing: isWide ? 12 : 10,
        crossAxisSpacing: isWide ? 12 : 10,
        childAspectRatio: isWide ? 1.0 : 0.78,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final enabled = item.onTap != null;
        return Opacity(
          opacity: enabled ? 1.0 : 0.45,
          child: _Tappable(
            onTap: item.onTap,
            borderRadius: BorderRadius.circular(14),
            hoverColor: item.color.withValues(alpha: 0.08),
            child: Container(
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: item.color.withValues(alpha: 0.22),
                  width: 0.5,
                ),
                boxShadow: p.isDark
                    ? null
                    : [
                        BoxShadow(
                          color: item.color.withValues(alpha: 0.07),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.all(isWide ? 6 : 9),
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      item.icon,
                      color: item.color,
                      size: isWide ? 18 : 24,
                    ),
                  ),
                  SizedBox(height: isWide ? 4 : 6),
                  Text(
                    item.label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isWide ? 10 : 10.5,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _QAItem {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  const _QAItem(this.label, this.icon, this.color, this.onTap);
}

class _WeightChartCard extends StatelessWidget {
  final List<Map<String, dynamic>> progressRows;
  final double fallbackWeight;
  final String? userGoal;
  final VoidCallback onTrack;
  const _WeightChartCard({
    required this.progressRows,
    required this.fallbackWeight,
    this.userGoal,
    required this.onTrack,
  });
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final weights = progressRows.isEmpty
        ? [fallbackWeight]
        : progressRows
              .map(
                (r) =>
                    double.tryParse((r["weight"] ?? "").toString()) ??
                    fallbackWeight,
              )
              .toList();
    var minW = weights.reduce(math.min);
    var maxW = weights.reduce(math.max);
    if ((maxW - minW).abs() < 0.5) {
      minW -= 2;
      maxW += 2;
    } else {
      minW -= 1;
      maxW += 1;
    }
    final spots = <FlSpot>[
      for (var i = 0; i < weights.length; i++) FlSpot(i.toDouble(), weights[i]),
    ];
    return Container(
      height: 220,
      padding: const EdgeInsets.all(16),
      decoration: _cardDeco(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            title: "Weight",
            icon: Icons.show_chart_rounded,
            iconColor: const Color(0xFF6366F1),
            actionLabel: "Track",
            onAction: onTrack,
          ),
          const SizedBox(height: 4),
          Text(
            _weightTrendCaption(userGoal, weights),
            style: TextStyle(fontSize: 11, height: 1.3, color: p.textCaption),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8, top: 8),
              child: LineChart(
                LineChartData(
                  minY: minW,
                  maxY: maxW,
                  gridData: FlGridData(
                    show: true,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: p.divider, strokeWidth: 1),
                    drawVerticalLine: false,
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 36,
                        getTitlesWidget: (v, m) => Text(
                          v.toStringAsFixed(0),
                          style: TextStyle(fontSize: 10, color: p.textCaption),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, m) => Text(
                          "${v.toInt() + 1}",
                          style: TextStyle(fontSize: 10, color: p.textCaption),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: const Color(0xFF6366F1),
                      barWidth: 2.5,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: const Color(0xFF6366F1).withValues(alpha: 0.08),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiCoachHomeCard extends StatelessWidget {
  final String hint;
  final VoidCallback onTap;
  const _AiCoachHomeCard({required this.hint, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return _Tappable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      hoverColor: const Color(0xFF6366F1).withValues(alpha: 0.06),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(
              0xFF6366F1,
            ).withValues(alpha: p.isDark ? 0.35 : 0.20),
          ),
          boxShadow: p.isDark
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.07),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.smart_toy_outlined,
                    color: Color(0xFF6366F1),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "AI Coach",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: p.textCaption,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.iconBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                ),
              ),
              child: Text(
                "\"$hint\"",
                style: TextStyle(
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                  color: p.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: _FilledBtn(
                label: "Ask AI",
                icon: Icons.send_rounded,
                color: const Color(0xFF6366F1),
                onTap: onTap,
                compact: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Buttons with built-in hover ────────────────────────────────────────────────
class _FilledBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool compact;
  const _FilledBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.compact = false,
  });
  @override
  Widget build(BuildContext context) => _Tappable(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    hoverColor: color.withValues(alpha: 0.15),
    child: Container(
      padding: EdgeInsets.symmetric(
        vertical: compact ? 9 : 11,
        horizontal: compact ? 14 : 16,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 16 : 18, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    ),
  );
}

class _OutlineBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _OutlineBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => _Tappable(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    hoverColor: color.withValues(alpha: 0.08),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    ),
  );
}

class _IconOutlineBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _IconOutlineBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => _Tappable(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    hoverColor: color.withValues(alpha: 0.08),
    child: Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.40)),
      ),
      child: Icon(icon, size: 20, color: color),
    ),
  );
}

// ── Remaining unchanged widgets ───────────────────────────────────────────────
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
            "Loading your day…",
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
            _FilledBtn(
              label: "Retry",
              icon: Icons.refresh_rounded,
              color: _accentStart,
              onTap: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeInsightCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _HomeInsightCard({required this.data});
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final headline = (data["headline"] ?? "").toString();
    final body = (data["body"] ?? "").toString();
    final tone = (data["tone"] ?? "neutral").toString();
    Color border = p.divider;
    if (tone == "positive")
      border = const Color(0xFF22C55E).withValues(alpha: 0.35);
    if (tone == "warn")
      border = const Color(0xFFF59E0B).withValues(alpha: 0.40);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights_rounded, size: 18, color: _accentStart),
              const SizedBox(width: 8),
              Text(
                "Progress tip",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.textCaption,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            headline,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: p.textPrimary,
            ),
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              body,
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: p.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GamificationHomeCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _GamificationHomeCard({required this.data});
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final level = (data["level"] ?? 1).toString();
    final title = (data["levelTitle"] ?? "Beginner").toString();
    final xp = (data["xpTotal"] ?? data["xp_total"] ?? 0).toString();
    final streak = (data["streakDays"] ?? data["streak_days"] ?? 0).toString();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _accentStart.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _accentStart.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          const Text("🔥", style: TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Level $level · $title",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
                Text(
                  "$xp XP · $streak day streak",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.military_tech_rounded, color: _accentStart, size: 26),
        ],
      ),
    );
  }
}

class _MetabolicSnapshotCard extends StatelessWidget {
  final double? bmr, tdee;
  final int dailyTarget;
  const _MetabolicSnapshotCard({
    required this.bmr,
    required this.tdee,
    required this.dailyTarget,
  });
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final b = bmr != null ? "${bmr!.toStringAsFixed(0)} kcal" : "—";
    final t = tdee != null ? "${tdee!.toStringAsFixed(0)} kcal" : "—";
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.divider, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Energy math",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: p.textCaption,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "BMR ~ $b · TDEE ~ $t · Target ~ $dailyTarget kcal/day",
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.35,
              color: p.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomIntakeChip extends StatelessWidget {
  final String label;
  final int calories;
  final VoidCallback onRemove;
  const _CustomIntakeChip({
    required this.label,
    required this.calories,
    required this.onRemove,
  });
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF10B981).withValues(alpha: 0.30),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.restaurant_rounded,
            size: 16,
            color: Color(0xFF10B981),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                Text(
                  "$calories kcal",
                  style: TextStyle(fontSize: 11, color: p.textCaption),
                ),
              ],
            ),
          ),
          _Tappable(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: const Icon(
                Icons.close_rounded,
                size: 16,
                color: Color(0xFFEF4444),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChallengeTile extends StatelessWidget {
  final Map<String, dynamic> challenge;
  const _ChallengeTile({required this.challenge});
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final title = (challenge["title"] ?? "").toString();
    final progress =
        int.tryParse((challenge["progress_percentage"] ?? 0).toString()) ?? 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDeco(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAB308).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.flag_rounded,
                  color: Color(0xFFB45309),
                  size: 17,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title.isEmpty ? "Challenge" : title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              Text(
                "$progress%",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: p.textCaption,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress.clamp(0, 100) / 100.0,
              backgroundColor: p.iconBg,
              valueColor: const AlwaysStoppedAnimation<Color>(_accentStart),
              minHeight: 5,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;
  const _EmptyHint({required this.text});
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: p.iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: p.textCaption,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: p.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
