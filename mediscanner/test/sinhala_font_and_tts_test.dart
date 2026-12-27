import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediscanner/services/tts_service.dart';
import 'package:mediscanner/theme/app_theme.dart';

void main() {
  group('Sinhala typography & TTS safety', () {
    test('AppTheme.sinhalaText uses bundled NotoSansSinhala without negative spacing or synthetic w800', () {
      final style = AppTheme.sinhalaText(
        fontSize: 16,
        fontWeight: FontWeight.w900,
        height: 1.1,
        letterSpacing: -0.5,
      );

      expect(style.fontFamily, 'NotoSansSinhala');
      expect(style.fontWeight, FontWeight.w700);
      expect(style.letterSpacing, isNull);
      expect(style.height, greaterThanOrEqualTo(1.45));
    });

    test('TtsService.sanitizeForSpeech strips emojis and bullets while preserving Sinhala', () {
      final cleaned = TtsService.sanitizeForSpeech(
        '⚠️ ඖෂධයේ නම: • පැනඩෝල් 500mg ✨ කෑමට පසු ගන්න',
      );
      expect(cleaned, contains('ඖෂධයේ නම'));
      expect(cleaned, contains('පැනඩෝල් 500mg'));
      expect(cleaned, isNot(contains('⚠️')));
      expect(cleaned, isNot(contains('✨')));
      expect(cleaned, isNot(contains('•')));
    });
  });
}
