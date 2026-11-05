import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to manage application-wide theme modes (Light, Dark, System)
/// with persistence in SharedPreferences and instant reactive updates.
class ThemeService {
  static const String _themePrefKey = 'medscan_theme_mode';
  static final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier<ThemeMode>(ThemeMode.system);

  /// Load persisted theme setting upon app launch
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMode = prefs.getString(_themePrefKey);
      if (savedMode == 'light') {
        themeModeNotifier.value = ThemeMode.light;
      } else if (savedMode == 'dark') {
        themeModeNotifier.value = ThemeMode.dark;
      } else {
        themeModeNotifier.value = ThemeMode.system;
      }
    } catch (_) {
      themeModeNotifier.value = ThemeMode.system;
    }
  }

  /// Update theme mode and persist to storage
  static Future<void> setThemeMode(ThemeMode mode) async {
    themeModeNotifier.value = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mode == ThemeMode.light) {
        await prefs.setString(_themePrefKey, 'light');
      } else if (mode == ThemeMode.dark) {
        await prefs.setString(_themePrefKey, 'dark');
      } else {
        await prefs.setString(_themePrefKey, 'system');
      }
    } catch (_) {}
  }

  /// Cycle through System -> Light -> Dark -> System
  static Future<void> cycleTheme() async {
    switch (themeModeNotifier.value) {
      case ThemeMode.system:
        await setThemeMode(ThemeMode.light);
        break;
      case ThemeMode.light:
        await setThemeMode(ThemeMode.dark);
        break;
      case ThemeMode.dark:
        await setThemeMode(ThemeMode.system);
        break;
    }
  }

  /// Human-readable label for the current theme mode
  static String getLabel(ThemeMode mode, {bool isSinhala = false}) {
    switch (mode) {
      case ThemeMode.light:
        return isSinhala ? 'දීප්තිමත් මාදිලිය (Light)' : 'Light Mode';
      case ThemeMode.dark:
        return isSinhala ? 'අඳුරු මාදිලිය (Dark)' : 'Dark Mode';
      case ThemeMode.system:
        return isSinhala ? 'පද්ධතිය අනුව (System)' : 'System Default';
    }
  }
}

