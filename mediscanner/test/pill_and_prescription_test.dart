import 'package:flutter_test/flutter_test.dart';
import 'package:mediscanner/models/prescription_analysis_result.dart';

void main() {
  group('Enhanced PrescriptionAnalysisResult', () {
    test('parses comprehensive bilingual uses, side effects, appearance & pill match', () {
      final json = {
        'doctorOrClinicName': 'Colombo Medical Clinic',
        'prescriptionDate': '2026-12-22',
        'patientName': 'Kasun',
        'pillMatchSummaryEn': 'Your white round tablet matches Paracetamol 500mg.',
        'pillMatchSummarySi': 'ඔබේ සුදු රවුම් පෙත්ත පැරසිටමෝල් 500mg සමඟ ගැලපේ.',
        'clinicalNotesEn': 'Complete the full 5-day course.',
        'clinicalNotesSi': 'දින 5 සම්පූර්ණ මාත්‍රාව ලබා ගන්න.',
        'medicines': [
          {
            'drugName': 'Amoxicillin',
            'genericName': 'Amoxicillin Trihydrate',
            'dosageStrength': '500mg cap',
            'frequencyCode': 't.d.s.',
            'instructionsEn': 'Take 1 capsule 3 times daily',
            'instructionsSi': 'දිනකට තුන් වරක් කරල් 1 බැගින් ගන්න',
            'mealTiming': 'After meals',
            'mealTimingSi': 'කෑමට පසු',
            'duration': '5 days',
            'durationSi': 'දින 5ක්',
            'clinicalUsesEn': ['Bacterial throat infection'],
            'clinicalUsesSi': ['බැක්ටීරියා උගුරේ ආසාදන සඳහා'],
            'sideEffectsEn': ['Mild nausea'],
            'sideEffectsSi': ['සුළු ඔක්කාරය'],
            'specialPrecautions': 'Finish full antibiotic course',
            'specialPrecautionsSi': 'ප්‍රතිජීවක මාත්‍රාව සම්පූර්ණ කරන්න',
            'foodAdviceEn': 'Drink plenty of water',
            'foodAdviceSi': 'වතුර වැඩිපුර බොන්න',
            'pillAppearanceEn': 'Red and yellow capsule',
            'pillAppearanceSi': 'රතු සහ කහ කරල',
            'spcAlternative': 'Amoxicillin SPC 500mg',
            'isMatchedToScannedPill': true,
          },
        ],
      };

      final parsed = PrescriptionAnalysisResult.fromJson(json);
      expect(parsed.medicines.length, 1);
      expect(parsed.pillMatchSummarySi, contains('පැරසිටමෝල්'));

      final med = parsed.medicines.first;
      expect(med.isMatchedToScannedPill, isTrue);
      expect(med.clinicalUsesSi.first, contains('බැක්ටීරියා'));
      expect(med.sideEffectsEn.first, 'Mild nausea');
      expect(med.pillAppearanceSi, 'රතු සහ කහ කරල');
      expect(med.spcAlternative, 'Amoxicillin SPC 500mg');
      expect(med.suggestedTimes.length, 3);

      // Roundtrip serialization check
      final restored = PrescriptionAnalysisResult.fromJsonString(parsed.toJsonString());
      expect(restored.medicines.first.isMatchedToScannedPill, isTrue);
      expect(restored.medicines.first.foodAdviceSi, 'වතුර වැඩිපුර බොන්න');
    });
  });
}
