// نفس WatchDashboard في Swift بالضبط
class WearDashboardData {
  final int stepsToday;
  final int stepsGoal;
  final int waterMl;
  final int waterGoal;
  final int loggedCaloriesToday;
  final int caloriesGoal;
  final int streakDays;
  final String userName;
  final Map<String, dynamic>? macros;
  final Map<String, dynamic>? gamification;
  final Map<String, dynamic>? stepsBadges;

  WearDashboardData({
    required this.stepsToday,
    required this.stepsGoal,
    required this.waterMl,
    required this.waterGoal,
    required this.loggedCaloriesToday,
    required this.caloriesGoal,
    required this.streakDays,
    required this.userName,
    this.macros,
    this.gamification,
    this.stepsBadges,
  });

  factory WearDashboardData.fromJson(Map<String, dynamic> json) {
    return WearDashboardData(
      stepsToday: json['stepsToday'] ?? 0,
      stepsGoal: json['stepsGoal'] ?? 10000,
      waterMl: json['waterMl'] ?? 0,
      waterGoal: json['waterGoal'] ?? 2500,
      loggedCaloriesToday: json['loggedCaloriesToday'] ?? 0,
      caloriesGoal: json['caloriesGoal'] ?? 2000,
      streakDays: json['streakDays'] ?? 0,
      userName: json['userName'] ?? 'User',
      macros: json['macros'],
      gamification: json['gamification'],
      stepsBadges: json['stepsBadges'],
    );
  }

  // نفس demoDashboard() في Swift — بتشتغل بدون سيرفر
  static WearDashboardData demo() {
    return WearDashboardData(
      stepsToday: 7430,
      stepsGoal: 10000,
      waterMl: 1600,
      waterGoal: 2500,
      loggedCaloriesToday: 1420,
      caloriesGoal: 2000,
      streakDays: 5,
      userName: 'Preview',
      macros: {'protein': 85, 'carbs': 160, 'fats': 48},
      gamification: {'level': 3, 'xpTotal': 1240},
      stepsBadges: {'cal': 320, 'km': '5.2', 'min': 48},
    );
  }
}
