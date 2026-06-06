import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Local notification IDs reserved for Finesse reminders.
class ReminderIds {
  static const water0 = 100;
  static const water1 = 101;
  static const water2 = 102;
  static const meal = 200;
  static const workout = 300;
  static const weeklyWeight = 400;
  static const supportBase = 900;
}

/// Keys in [SharedPreferences].
class ReminderPrefsKeys {
  static const waterOn = 'rem_water_on';
  static const waterH0 = 'rem_water_h0';
  static const waterH1 = 'rem_water_h1';
  static const waterH2 = 'rem_water_h2';
  static const mealOn = 'rem_meal_on';
  static const mealH = 'rem_meal_h';
  static const mealM = 'rem_meal_m';
  static const workoutOn = 'rem_workout_on';
  static const workoutH = 'rem_workout_h';
  static const workoutM = 'rem_workout_m';
  static const weightOn = 'rem_weight_on';
  static const weightWeekday = 'rem_weight_wd';
  static const weightH = 'rem_weight_h';
  static const weightM = 'rem_weight_m';
}

/// Initializes the plugin, timezone, and schedules from saved prefs (mobile only).
class ReminderNotificationService {
  ReminderNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static final ValueNotifier<String?> tappedNotificationPayload =
      ValueNotifier<String?>(null);

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static const _channelId = 'finesse_reminders';
  static const _channelName = 'Finesse reminders';
  static const _channelDesc =
      'Water, meals, workout, and weekly weight check-ins';
  static const _supportChannelId = 'finesse_support';
  static const _supportChannelName = 'Finesse support chat';
  static const _supportChannelDesc =
      'New messages from coach, nutritionist, or admin';

  static Future<void> init() async {
    if (!supported) return;

    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (details) {
        if (details.payload != null) {
          tappedNotificationPayload.value = details.payload;
        }
      },
    );

    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp ?? false) {
      if (details?.notificationResponse?.payload != null) {
        tappedNotificationPayload.value =
            details!.notificationResponse!.payload;
      }
    }
  }

  /// Call from UI before scheduling (Android 13+ / iOS).
  static Future<bool> requestPermissions() async {
    if (!supported) return false;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final ok = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return ok ?? false;
    }
    return false;
  }

  static NotificationDetails _details() {
    const android = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
    );
    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return const NotificationDetails(android: android, iOS: ios);
  }

  static NotificationDetails _supportDetails() {
    const android = AndroidNotificationDetails(
      _supportChannelId,
      _supportChannelName,
      channelDescription: _supportChannelDesc,
      importance: Importance.high,
      priority: Priority.high,
    );
    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return const NotificationDetails(android: android, iOS: ios);
  }

  static Future<void> showSupportNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!supported) return;
    try {
      await _plugin.show(
        id: ReminderIds.supportBase + (id % 90),
        title: title,
        body: body,
        notificationDetails: _supportDetails(),
        payload: 'support_chat',
      );
    } catch (e, st) {
      debugPrint('support notification: $e $st');
    }
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  static tz.TZDateTime _nextWeekdayOccurrence(
    int weekday,
    int hour,
    int minute,
  ) {
    final now = tz.TZDateTime.now(tz.local);
    var day = tz.TZDateTime(tz.local, now.year, now.month, now.day);
    for (var i = 0; i < 370; i++) {
      final slot = tz.TZDateTime(
        tz.local,
        day.year,
        day.month,
        day.day,
        hour,
        minute,
      );
      if (slot.weekday == weekday && slot.isAfter(now)) {
        return slot;
      }
      day = day.add(const Duration(days: 1));
    }
    return _nextInstanceOfTime(hour, minute);
  }

  static Future<void> cancelAllReminders() async {
    if (!supported) return;
    for (final id in [
      ReminderIds.water0,
      ReminderIds.water1,
      ReminderIds.water2,
      ReminderIds.meal,
      ReminderIds.workout,
      ReminderIds.weeklyWeight,
    ]) {
      await _plugin.cancel(id: id);
    }
  }

  /// Reloads schedules from [SharedPreferences].
  static Future<void> rescheduleFromPrefs() async {
    if (!supported) return;
    await cancelAllReminders();
    final p = await SharedPreferences.getInstance();

    if (p.getBool(ReminderPrefsKeys.waterOn) ?? false) {
      final h0 = p.getInt(ReminderPrefsKeys.waterH0) ?? 9;
      final h1 = p.getInt(ReminderPrefsKeys.waterH1) ?? 13;
      final h2 = p.getInt(ReminderPrefsKeys.waterH2) ?? 18;
      await _scheduleDaily(
        ReminderIds.water0,
        'Water reminder',
        'Time to drink water — stay hydrated.',
        h0,
        0,
      );
      await _scheduleDaily(
        ReminderIds.water1,
        'Water reminder',
        'Have you had enough water today?',
        h1,
        0,
      );
      await _scheduleDaily(
        ReminderIds.water2,
        'Water reminder',
        'One more glass before the day ends.',
        h2,
        0,
      );
    }

    if (p.getBool(ReminderPrefsKeys.mealOn) ?? false) {
      final h = p.getInt(ReminderPrefsKeys.mealH) ?? 12;
      final m = p.getInt(ReminderPrefsKeys.mealM) ?? 30;
      await _scheduleDaily(
        ReminderIds.meal,
        'Meals',
        'Log your meal in Finesse and stay on track.',
        h,
        m,
      );
    }

    if (p.getBool(ReminderPrefsKeys.workoutOn) ?? false) {
      final h = p.getInt(ReminderPrefsKeys.workoutH) ?? 17;
      final m = p.getInt(ReminderPrefsKeys.workoutM) ?? 0;
      await _scheduleDaily(
        ReminderIds.workout,
        'Workout',
        'Ready for today\'s workout? Open Finesse to start.',
        h,
        m,
      );
    }

    if (p.getBool(ReminderPrefsKeys.weightOn) ?? false) {
      final wd = p.getInt(ReminderPrefsKeys.weightWeekday) ?? DateTime.sunday;
      final h = p.getInt(ReminderPrefsKeys.weightH) ?? 10;
      final m = p.getInt(ReminderPrefsKeys.weightM) ?? 0;
      final when = _nextWeekdayOccurrence(wd, h, m);
      try {
        await _plugin.zonedSchedule(
          id: ReminderIds.weeklyWeight,
          scheduledDate: when,
          notificationDetails: _details(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: 'Weekly weigh-in',
          body:
              'How much do you weigh this week? Update it in Profile on Finesse.',
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      } catch (e, st) {
        debugPrint('weekly weight schedule: $e $st');
      }
    }
  }

  static Future<void> _scheduleDaily(
    int id,
    String title,
    String body,
    int hour,
    int minute,
  ) async {
    final when = _nextInstanceOfTime(hour, minute);
    try {
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: when,
        notificationDetails: _details(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e, st) {
      debugPrint('schedule $id: $e $st');
    }
  }

  /// Persist prefs and reschedule (call after user taps Save on reminders screen).
  static Future<void> savePrefsAndReschedule({
    required bool waterOn,
    required int waterH0,
    required int waterH1,
    required int waterH2,
    required bool mealOn,
    required int mealH,
    required int mealM,
    required bool workoutOn,
    required int workoutH,
    required int workoutM,
    required bool weightOn,
    required int weightWeekday,
    required int weightH,
    required int weightM,
  }) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(ReminderPrefsKeys.waterOn, waterOn);
    await p.setInt(ReminderPrefsKeys.waterH0, waterH0.clamp(0, 23));
    await p.setInt(ReminderPrefsKeys.waterH1, waterH1.clamp(0, 23));
    await p.setInt(ReminderPrefsKeys.waterH2, waterH2.clamp(0, 23));
    await p.setBool(ReminderPrefsKeys.mealOn, mealOn);
    await p.setInt(ReminderPrefsKeys.mealH, mealH.clamp(0, 23));
    await p.setInt(ReminderPrefsKeys.mealM, mealM.clamp(0, 59));
    await p.setBool(ReminderPrefsKeys.workoutOn, workoutOn);
    await p.setInt(ReminderPrefsKeys.workoutH, workoutH.clamp(0, 23));
    await p.setInt(ReminderPrefsKeys.workoutM, workoutM.clamp(0, 59));
    await p.setBool(ReminderPrefsKeys.weightOn, weightOn);
    await p.setInt(ReminderPrefsKeys.weightWeekday, weightWeekday.clamp(1, 7));
    await p.setInt(ReminderPrefsKeys.weightH, weightH.clamp(0, 23));
    await p.setInt(ReminderPrefsKeys.weightM, weightM.clamp(0, 59));
    await rescheduleFromPrefs();
  }

  static Future<ReminderSettings> loadSettings() async {
    final p = await SharedPreferences.getInstance();
    return ReminderSettings(
      waterOn: p.getBool(ReminderPrefsKeys.waterOn) ?? false,
      waterH0: p.getInt(ReminderPrefsKeys.waterH0) ?? 9,
      waterH1: p.getInt(ReminderPrefsKeys.waterH1) ?? 13,
      waterH2: p.getInt(ReminderPrefsKeys.waterH2) ?? 18,
      mealOn: p.getBool(ReminderPrefsKeys.mealOn) ?? false,
      mealH: p.getInt(ReminderPrefsKeys.mealH) ?? 12,
      mealM: p.getInt(ReminderPrefsKeys.mealM) ?? 30,
      workoutOn: p.getBool(ReminderPrefsKeys.workoutOn) ?? false,
      workoutH: p.getInt(ReminderPrefsKeys.workoutH) ?? 17,
      workoutM: p.getInt(ReminderPrefsKeys.workoutM) ?? 0,
      weightOn: p.getBool(ReminderPrefsKeys.weightOn) ?? false,
      weightWeekday:
          p.getInt(ReminderPrefsKeys.weightWeekday) ?? DateTime.sunday,
      weightH: p.getInt(ReminderPrefsKeys.weightH) ?? 10,
      weightM: p.getInt(ReminderPrefsKeys.weightM) ?? 0,
    );
  }
}

class ReminderSettings {
  final bool waterOn;
  final int waterH0;
  final int waterH1;
  final int waterH2;
  final bool mealOn;
  final int mealH;
  final int mealM;
  final bool workoutOn;
  final int workoutH;
  final int workoutM;
  final bool weightOn;
  final int weightWeekday;
  final int weightH;
  final int weightM;

  ReminderSettings({
    required this.waterOn,
    required this.waterH0,
    required this.waterH1,
    required this.waterH2,
    required this.mealOn,
    required this.mealH,
    required this.mealM,
    required this.workoutOn,
    required this.workoutH,
    required this.workoutM,
    required this.weightOn,
    required this.weightWeekday,
    required this.weightH,
    required this.weightM,
  });
}
