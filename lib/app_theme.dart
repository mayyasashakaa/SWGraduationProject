import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppThemeController {
  AppThemeController._();

  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(
    ThemeMode.system,
  );

  static const String _darkKey = 'finesse_theme_dark';

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();

    if (!p.containsKey(_darkKey)) {
      themeMode.value = ThemeMode.light;
      return;
    }

    final dark = p.getBool(_darkKey) ?? false;
    themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
  }

  static Future<void> setDarkMode(bool dark) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_darkKey, dark);
    themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
  }

  static Future<void> useSystemTheme() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_darkKey);
    themeMode.value = ThemeMode.system;
  }

  static Future<bool?> isDarkOverride() async {
    final p = await SharedPreferences.getInstance();
    if (!p.containsKey(_darkKey)) return null;
    return p.getBool(_darkKey);
  }
}
