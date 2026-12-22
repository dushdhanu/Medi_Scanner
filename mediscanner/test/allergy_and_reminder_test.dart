import 'package:flutter_test/flutter_test.dart';
import 'package:mediscanner/models/dose_reminder.dart';
import 'package:mediscanner/models/family_profile.dart';
import 'package:mediscanner/models/medicine_analysis_result.dart';
import 'package:mediscanner/services/allergy_guard_service.dart';
import 'package:mediscanner/services/database_service.dart';

void main() {
  MedicineAnalysisResult makeMed({
    required String brand,
    required String generic,
    List<String> precautions = const [],
  }) {
    return MedicineAnalysisResult(
      id: 'test_${brand.toLowerCase()}',
      timestamp: DateTime(2026, 12, 22),
      isMedicine: true,
      confidenceRating: 'High',
      packageType: 'Tablet',
      identifiedManufacturer: 'Test Pharma',
      sinhala: MedicineLanguageData(
        brandName: brand,
        genericName: generic,
        dosageStrength: '500mg',
        clinicalUses: const ['Test use'],
        usageInstructions: 'After meals',
        sideEffects: const ['Mild'],
        precautions: precautions,
        storageGuidelines: 'Cool dry place',
      ),
      english: MedicineLanguageData(
        brandName: brand,
        genericName: generic,
        dosageStrength: '500mg',
        clinicalUses: const ['Test use'],
        usageInstructions: 'After meals',
        sideEffects: const ['Mild'],
        precautions: precautions,
        storageGuidelines: 'Cool dry place',
      ),
      generalWarning: 'Consult a physician.',
    );
  }

  group('AllergyGuardService', () {
    test('returns unconfigured when profile has no allergies or conditions', () {
      final profile = FamilyProfile.defaultProfiles.first;
      final med = makeMed(brand: 'Panadol', generic: 'Paracetamol 500mg');
      final report = AllergyGuardService.evaluate(medicine: med, profile: profile);
      expect(report.isUnconfigured, isTrue);
      expect(report.hasConflict, isFalse);
    });

    test('detects Penicillin allergy against Augmentin / Co-Amoxiclav', () {
      final profile = FamilyProfile.defaultProfiles.first.copyWith(
        allergies: ['Penicillin'],
      );
      final med = makeMed(
        brand: 'Augmentin 625',
        generic: 'Amoxicillin 500mg + Clavulanic Acid 125mg',
      );
      final report = AllergyGuardService.evaluate(medicine: med, profile: profile);
      expect(report.hasConflict, isTrue);
      expect(report.isCritical, isTrue);
      expect(report.matches.first.category, 'allergy');
    });

    test('detects Pregnancy and Asthma conflicts against Ibuprofen', () {
      final profile = FamilyProfile.defaultProfiles[2].copyWith(
        conditions: ['Pregnancy', 'Asthma'],
      );
      final med = makeMed(brand: 'Brufen', generic: 'Ibuprofen 400mg');
      final report = AllergyGuardService.evaluate(medicine: med, profile: profile);
      expect(report.hasConflict, isTrue);
      expect(report.isCritical, isTrue);
      expect(report.matches.length, 2);
    });

    test('returns safe when medicine has no conflict with configured profile', () {
      final profile = FamilyProfile.defaultProfiles.first.copyWith(
        allergies: ['Penicillin'],
        conditions: ['Asthma'],
      );
      final med = makeMed(
        brand: 'Omeprazole',
        generic: 'Omeprazole 20mg',
      );
      final report = AllergyGuardService.evaluate(medicine: med, profile: profile);
      expect(report.isSafe, isTrue);
      expect(report.hasConflict, isFalse);
    });
  });

  group('DoseReminder model', () {
    test('roundtrips toMap/fromMap and formats time cleanly', () {
      final reminder = DoseReminder(
        id: 'rem_1',
        medicineName: 'Amoxicillin 500mg',
        medicineId: 'med_1',
        profileId: 'father',
        timeSlot: 'night',
        hour: 20,
        minute: 30,
        dosageNote: 'After dinner',
        isActive: true,
        notificationId: 42,
        createdAt: DateTime(2026, 12, 22, 8, 0),
      );

      final restored = DoseReminder.fromMap(reminder.toMap());
      expect(restored.id, 'rem_1');
      expect(restored.medicineName, 'Amoxicillin 500mg');
      expect(restored.medicineId, 'med_1');
      expect(restored.profileId, 'father');
      expect(restored.formattedTime, '08:30 PM');
      expect(restored.slotLabelSi, 'රාත්‍රී');
      expect(restored.resolvedPeriodKey, 'night');
    });

    test('formats daily log date as YYYY-MM-DD', () {
      expect(
        DatabaseService.formatLogDate(DateTime(2026, 4, 5)),
        '2026-04-05',
      );
    });
  });
}
