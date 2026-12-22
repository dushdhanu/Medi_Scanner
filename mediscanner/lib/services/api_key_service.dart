import 'package:flutter/services.dart' show rootBundle;

/// Loads the Gemini API key directly from the project's root `.env` configuration.
class ApiKeyService {
  // Compile-time key injected via --dart-define-from-file=.env or --dart-define
  static const String defaultKey =
      String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');

  static String? _cachedEnvFileKey;
  static bool _envLoaded = false;

  /// Parse GEMINI_API_KEY directly from the bundled root `.env` file
  static Future<String> _loadKeyFromEnvAsset() async {
    if (_envLoaded) return _cachedEnvFileKey ?? '';
    _envLoaded = true;
    try {
      final raw = await rootBundle.loadString('.env');
      for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
        final line = rawLine.trim();
        if (line.isEmpty || line.startsWith('#')) continue;
        final eqIndex = line.indexOf('=');
        if (eqIndex <= 0) continue;
        final k = line.substring(0, eqIndex).trim();
        if (k == 'GEMINI_API_KEY') {
          var v = line.substring(eqIndex + 1).trim();
          if ((v.startsWith('"') && v.endsWith('"')) ||
              (v.startsWith("'") && v.endsWith("'"))) {
            v = v.substring(1, v.length - 1).trim();
          }
          _cachedEnvFileKey = v;
          return v;
        }
      }
    } catch (_) {
      // .env asset not available
    }
    return '';
  }

  /// Get the active Gemini API key strictly from `.env`
  static Future<String> getApiKey() async {
    if (defaultKey.trim().isNotEmpty) {
      return defaultKey.trim();
    }
    final envKey = await _loadKeyFromEnvAsset();
    return envKey.trim();
  }

  /// Check whether a Gemini API key is configured in `.env`
  static Future<bool> hasApiKey() async {
    final key = await getApiKey();
    return key.isNotEmpty;
  }
}
