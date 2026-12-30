import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediscanner/models/illness_remedy_result.dart';
import 'package:mediscanner/models/medicine_analysis_result.dart';
import 'package:mediscanner/models/prescription_analysis_result.dart';
import 'package:mediscanner/services/sinhala_text_sanitizer.dart';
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

    test('SinhalaTextSanitizer fixes Bengali, Devanagari, Malayalam & Tamil script bleed inside Sinhala', () {
      // Exact screenshot issue: Bengali লে (U+09B2 U+09C7) leaked inside ප්‍රලේපය
      expect(
        SinhalaTextSanitizer.clean('සුදුළූණු සහ කහ ප්‍ර\u09B2\u09C7පය'),
        'සුදුළූණු සහ කහ ප්‍රලේපය',
      );

      // Devanagari ले (U+0932 U+0947) and औ (U+0914) leaked inside Sinhala
      expect(
        SinhalaTextSanitizer.clean('කහ ප්‍ර\u0932\u0947පය සහ \u0914ෂධ'),
        'කහ ප්‍රලේපය සහ ඖෂධ',
      );

      // Malayalam ലേ (U+0D32 U+0D47) leaked inside Sinhala
      expect(
        SinhalaTextSanitizer.clean('සිංහල ආ\u0D32\u0D47පය'),
        'සිංහල ආලේපය',
      );

      // Stray Myanmar / Cyrillic / Thai inside Sinhala is removed cleanly
      expect(
        SinhalaTextSanitizer.clean('වේදනාව \u101C\u0430අඩු කරයි'),
        'වේදනාව අඩු කරයි',
      );

      // Pure English & numbers remain completely untouched
      expect(
        SinhalaTextSanitizer.clean('Paracetamol 500mg (10-15 min)'),
        'Paracetamol 500mg (10-15 min)',
      );
    });

    test('SinhalaTextSanitizer composes broken vowel signs and strips archaic touching conjuncts', () {
      // Decomposed ේ (ෙ + ්) and ෝ (ෙ + ා + ්)
      expect(
        SinhalaTextSanitizer.clean('ප්‍රල\u0DD9\u0DCAපය ර\u0DD9\u0DCF\u0DCAග'),
        'ප්‍රලේපය රෝග',
      );
      // Archaic touching conjunct ත්‍ව -> clean ත්ව, while preserving rakaransaya ප්‍ර & yansaya ව්‍ය
      expect(
        SinhalaTextSanitizer.clean('ත\u0DCA\u200Dව ප්‍රලෙපය ව\u0DCA\u200Dය'),
        'ත්ව ප්‍රලේපය ව්‍ය',
      );
      // Missing ZWJ in rakaransaya + archaic ඏ
      expect(
        SinhalaTextSanitizer.clean('ප්රතිකාර ප්‍ර\u0D8Fපය'),
        'ප්‍රතිකාර ප්‍රලේපය',
      );
    });

    test('Cached & incoming models auto-sanitize leaked foreign characters on parse', () {
      final illness = IllnessRemedyResult.fromJson({
        'sinhala': {
          'illnessName': 'වැළමිට ඉදිමීම',
          'sinhalaRemedies': [
            {
              'name': 'සුදුළූණු සහ කහ ප්‍ර\u09B2\u09C7පය',
              'ingredients': ['කහ කුඩු'],
              'preparationAndUsage': 'ඉදිමුණු තැන බැද තබන්න.',
            }
          ],
        },
        'english': {
          'illnessName': 'Elbow Swelling',
        },
      });
      expect(illness.sinhala.sinhalaRemedies.first.name, 'සුදුළූණු සහ කහ ප්‍රලේපය');
      expect(illness.sinhala.sinhalaRemedies.first.preparationAndUsage, 'ඉදිමුණු තැන බැඳ තබන්න.');

      final med = MedicineAnalysisResult.fromJson({
        'sinhala': {
          'brandName': 'පැනඩෝ\u09B2\u09CD',
          'usageInstructions': 'වෛදය උපදෙස් අනුව',
        },
        'english': {'brandName': 'Panadol'},
      });
      expect(med.sinhala.brandName, 'පැනඩෝල්');
      expect(med.sinhala.usageInstructions, 'වෛද්‍ය උපදෙස් අනුව');

      final rx = PrescriptionAnalysisResult.fromJson({
        'medicines': [
          {
            'drugName': 'Amoxicillin',
            'instructionsSi': 'කෑමට පසු \u09B2බා ගන්න',
          }
        ],
        'clinicalNotesSi': 'වෛදය උපදෙස්',
      });
      expect(rx.medicines.first.instructionsSi, 'කෑමට පසු ලබා ගන්න');
      expect(rx.clinicalNotesSi, 'වෛද්‍ය උපදෙස්');
    });
  });
}
