import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum TtsState { playing, stopped, paused }

class TtsService {
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;
  TtsService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  TtsState _state = TtsState.stopped;
  bool _isInitialized = false;
  bool _engineConfigured = false;
  String? _resolvedSinhalaLocale;
  Map<String, String>? _resolvedSinhalaVoice;

  TtsState get state => _state;
  bool get isSpeaking => _state == TtsState.playing;

  VoidCallback? onStateChanged;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      // On Android, prefer Google Speech Services which includes natural Sinhala (si-LK)
      if (!kIsWeb && Platform.isAndroid && !_engineConfigured) {
        try {
          final engines = await _flutterTts.getEngines;
          if (engines is List) {
            final googleEngine = engines
                .map((e) => e.toString())
                .where((e) => e.toLowerCase().contains('google'))
                .toList();
            if (googleEngine.isNotEmpty) {
              await _flutterTts.setEngine(googleEngine.first);
            }
          }
          _engineConfigured = true;
        } catch (_) {}
      }

      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
      await _flutterTts.setSpeechRate(kIsWeb ? 0.92 : 0.46);

      if (!kIsWeb && Platform.isIOS) {
        try {
          await _flutterTts.setSharedInstance(true);
          await _flutterTts.setIosAudioCategory(
            IosTextToSpeechAudioCategory.playback,
            [
              IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
              IosTextToSpeechAudioCategoryOptions.allowBluetooth,
            ],
            IosTextToSpeechAudioMode.spokenAudio,
          );
        } catch (_) {}
      }

      _flutterTts.setStartHandler(() {
        _state = TtsState.playing;
        onStateChanged?.call();
      });

      _flutterTts.setCompletionHandler(() {
        _state = TtsState.stopped;
        onStateChanged?.call();
      });

      _flutterTts.setCancelHandler(() {
        _state = TtsState.stopped;
        onStateChanged?.call();
      });

      _flutterTts.setErrorHandler((msg) {
        _state = TtsState.stopped;
        onStateChanged?.call();
      });

      _flutterTts.setPauseHandler(() {
        _state = TtsState.paused;
        onStateChanged?.call();
      });

      _isInitialized = true;
    } catch (_) {
      // Ignored if platform does not support TTS
    }
  }

  /// Locate the best available Sinhala locale and voice on the current device
  Future<bool> _configureSinhalaVoice() async {
    // 1. Check exact language availability across common Android/iOS/Web tags
    const candidates = ['si-LK', 'si_LK', 'si'];
    for (final tag in candidates) {
      try {
        final available = await _flutterTts.isLanguageAvailable(tag);
        if (available == true || available == 1) {
          _resolvedSinhalaLocale = tag;
          break;
        }
      } catch (_) {}
    }

    // 2. Scan full language list case-insensitively (handles OEM variants like 'si-LK' / 'si_LK')
    if (_resolvedSinhalaLocale == null) {
      try {
        final languages = await _flutterTts.getLanguages;
        if (languages is List) {
          for (final item in languages) {
            final lang = item.toString().trim();
            final lower = lang.toLowerCase();
            if (lower == 'si' ||
                lower.startsWith('si-') ||
                lower.startsWith('si_') ||
                lower.contains('sinhala')) {
              _resolvedSinhalaLocale = lang;
              break;
            }
          }
        }
      } catch (_) {}
    }

    // 3. Scan installed voices for a Sinhala voice and bind explicitly
    try {
      final voices = await _flutterTts.getVoices;
      if (voices is List) {
        for (final v in voices) {
          if (v is Map) {
            final name = v['name']?.toString() ?? '';
            final locale = v['locale']?.toString() ?? '';
            final locLower = locale.toLowerCase();
            final nameLower = name.toLowerCase();
            if (locLower == 'si' ||
                locLower.startsWith('si-') ||
                locLower.startsWith('si_') ||
                nameLower.contains('sinhala') ||
                nameLower.contains('si-lk')) {
              _resolvedSinhalaVoice = {'name': name, 'locale': locale};
              _resolvedSinhalaLocale ??= locale;
              break;
            }
          }
        }
      }
    } catch (_) {}

    // Always request si-LK even if engine didn't list it upfront — never switch Sinhala text to en-US!
    final targetLocale = _resolvedSinhalaLocale ?? 'si-LK';
    try {
      await _flutterTts.setLanguage(targetLocale);
    } catch (_) {}

    if (_resolvedSinhalaVoice != null) {
      try {
        await _flutterTts.setVoice(_resolvedSinhalaVoice!);
      } catch (_) {}
    }

    return _resolvedSinhalaLocale != null || _resolvedSinhalaVoice != null;
  }

  /// Strip emojis and markdown symbols that can make Sinhala TTS stall or go silent
  static String sanitizeForSpeech(String raw) {
    return raw
        .replaceAll(RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]', unicode: true), ' ')
        .replaceAll(RegExp(r'[•*_#`~|]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Speak text aloud in Sinhala or English.
  /// Returns an optional user-facing notice if the device lacks an offline Sinhala voice pack.
  Future<String?> speak({
    required String text,
    required bool isSinhala,
  }) async {
    try {
      await init();
      await stop();

      final cleaned = sanitizeForSpeech(text);
      if (cleaned.isEmpty) return null;

      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      String? warningNotice;
      if (isSinhala) {
        await _flutterTts.setSpeechRate(kIsWeb ? 0.9 : 0.45);
        final foundSiVoice = await _configureSinhalaVoice();
        if (!foundSiVoice) {
          warningNotice = kIsWeb
              ? 'Browser එකේ සිංහල හඬ (Sinhala TTS voice) install වී නොමැති නම් හඬ නොඇසිය හැක. Android දුරකථනයේ Google Speech Services හරහා සිංහල හඬ ක්‍රියා කරයි.'
              : 'ඔබගේ දුරකථනයේ සිංහල හඬ download වී නැති නම්: Settings → Text-to-Speech → Speech Services by Google → Sinhala (Sri Lanka) install කරන්න.';
        }
      } else {
        await _flutterTts.setSpeechRate(kIsWeb ? 0.95 : 0.5);
        await _flutterTts.setLanguage('en-US');
      }

      // Limit single utterance length to prevent Android TTS buffer overflow
      final spokenText = cleaned.length > 3500
          ? cleaned.substring(0, 3500)
          : cleaned;

      _state = TtsState.playing;
      onStateChanged?.call();

      final result = await _flutterTts.speak(spokenText);
      if (result == 0) {
        _state = TtsState.stopped;
        onStateChanged?.call();
      }

      return warningNotice;
    } catch (_) {
      _state = TtsState.stopped;
      onStateChanged?.call();
      return isSinhala
          ? 'සිංහල හඬ ධාවනය කිරීමට නොහැකි විය. කරුණාකර දුරකථනයේ TTS settings පරීක්ෂා කරන්න.'
          : 'Could not start audio playback on this device.';
    }
  }

  Future<void> pause() async {
    try {
      await _flutterTts.pause();
      _state = TtsState.paused;
      onStateChanged?.call();
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _flutterTts.stop();
      _state = TtsState.stopped;
      onStateChanged?.call();
    } catch (_) {}
  }
}
