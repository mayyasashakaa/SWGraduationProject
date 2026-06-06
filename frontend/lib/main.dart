import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'app_theme.dart';
import 'services/reminder_notification_service.dart';
import 'theme/finesse_brand.dart';
import 'theme/finesse_theme.dart';
import 'Landing_page.dart';
import 'firebase_options.dart';
import 'services/watch_session_sync.dart';
import 'splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AppThemeController.load();
  await ReminderNotificationService.init();
  await ReminderNotificationService.rescheduleFromPrefs();
  await WatchSessionSync.syncFromPrefs();
  runApp(const FinesseApp());
}

class FinesseApp extends StatelessWidget {
  const FinesseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppThemeController.themeMode,
      builder: (context, mode, _) {
        final lightScheme = ColorScheme.fromSeed(
          seedColor: FinesseBrand.accent,
          brightness: Brightness.light,
        );
        final darkScheme = FinesseTheme.finesseDarkColorScheme();
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: lightScheme,
            scaffoldBackgroundColor: lightScheme.surface,
            appBarTheme: AppBarTheme(
              backgroundColor: lightScheme.surface,
              foregroundColor: lightScheme.onSurface,
              surfaceTintColor: Colors.transparent,
            ),
            cardTheme: CardThemeData(
              color: lightScheme.surfaceContainerLow,
              elevation: 0,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: darkScheme,
            scaffoldBackgroundColor: darkScheme.surface,
            appBarTheme: AppBarTheme(
              backgroundColor: darkScheme.surface,
              foregroundColor: darkScheme.onSurface,
              surfaceTintColor: Colors.transparent,
            ),
            cardTheme: CardThemeData(
              color: darkScheme.surfaceContainerLow,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: darkScheme.outline.withValues(alpha: 0.35),
                ),
              ),
            ),
            dividerTheme: DividerThemeData(
              color: darkScheme.outline.withValues(alpha: 0.28),
              thickness: 1,
            ),
            iconTheme: IconThemeData(color: darkScheme.onSurfaceVariant),
            listTileTheme: ListTileThemeData(
              iconColor: darkScheme.primary.withValues(alpha: 0.95),
              textColor: darkScheme.onSurface,
            ),
            snackBarTheme: SnackBarThemeData(
              backgroundColor: darkScheme.inverseSurface,
              contentTextStyle: TextStyle(color: darkScheme.onInverseSurface),
              actionTextColor: darkScheme.primary,
              behavior: SnackBarBehavior.floating,
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: darkScheme.surfaceContainerHighest.withValues(
                alpha: 0.92,
              ),
              labelStyle: TextStyle(color: darkScheme.onSurfaceVariant),
              hintStyle: TextStyle(
                color: darkScheme.onSurfaceVariant.withValues(alpha: 0.75),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: darkScheme.outline.withValues(alpha: 0.45),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: darkScheme.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: darkScheme.primary, width: 2),
              ),
            ),
            switchTheme: SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return darkScheme.primary;
                }
                return darkScheme.outline;
              }),
              trackColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return darkScheme.primary.withValues(alpha: 0.35);
                }
                return darkScheme.surfaceContainerHighest;
              }),
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: darkScheme.surfaceContainerHigh,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: darkScheme.outline.withValues(alpha: 0.4),
                ),
              ),
            ),
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}
