import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage {
  english,
  sinhala,
}

/// App-wide language controller cleanly separating English Medium & Sinhala Medium.
class LanguageService {
  static const String _prefKey = 'mediscan_app_language_v1';

  static final ValueNotifier<AppLanguage> languageNotifier =
      ValueNotifier<AppLanguage>(AppLanguage.english);

  static AppLanguage get current => languageNotifier.value;
  static bool get isSinhala => languageNotifier.value == AppLanguage.sinhala;
  static bool get isEnglish => languageNotifier.value == AppLanguage.english;

  /// Shorthand bilingual selector returning ONLY the active medium's string
  static String tr(String en, String si) => isSinhala ? si : en;

  /// Load persisted language preference on startup
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved == 'sinhala') {
        languageNotifier.value = AppLanguage.sinhala;
      } else {
        languageNotifier.value = AppLanguage.english;
      }
    } catch (_) {
      languageNotifier.value = AppLanguage.english;
    }
  }

  /// Switch medium (English or Sinhala) and persist immediately
  static Future<void> setLanguage(AppLanguage language) async {
    languageNotifier.value = language;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefKey,
        language == AppLanguage.sinhala ? 'sinhala' : 'english',
      );
    } catch (_) {}
  }

  /// Toggle between English and Sinhala
  static Future<void> toggle() {
    return setLanguage(
      isSinhala ? AppLanguage.english : AppLanguage.sinhala,
    );
  }
}
