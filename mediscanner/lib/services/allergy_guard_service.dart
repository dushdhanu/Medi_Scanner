import '../models/family_profile.dart';
import '../models/medicine_analysis_result.dart';

enum SafetyConflictSeverity {
  critical,
  caution,
  safe,
  unconfigured,
}

class SafetyConflictMatch {
  final String triggerName;
  final String category; // 'allergy' or 'condition'
  final SafetyConflictSeverity severity;
  final String titleEn;
  final String titleSi;
  final String explanationEn;
  final String explanationSi;

  const SafetyConflictMatch({
    required this.triggerName,
    required this.category,
    required this.severity,
    required this.titleEn,
    required this.titleSi,
    required this.explanationEn,
    required this.explanationSi,
  });
}

class AllergyGuardReport {
  final FamilyProfile profile;
  final SafetyConflictSeverity severity;
  final List<SafetyConflictMatch> matches;

  const AllergyGuardReport({
    required this.profile,
    required this.severity,
    required this.matches,
  });

  bool get hasConflict => matches.isNotEmpty;
  bool get isCritical => severity == SafetyConflictSeverity.critical;
  bool get isSafe => severity == SafetyConflictSeverity.safe;
  bool get isUnconfigured => severity == SafetyConflictSeverity.unconfigured;
}

/// Evaluates medicines against a family member's saved allergies & health conditions
/// using deterministic clinical drug-class rules + extracted precautions/warnings.
class AllergyGuardService {
  static const Map<String, List<String>> _allergyKeywords = {
    'penicillin': [
      'penicillin',
      'amoxicillin',
      'amoxycillin',
      'ampicillin',
      'augmentin',
      'co-amoxiclav',
      'amoxiclav',
      'cloxacillin',
      'flucloxacillin',
      'piperacillin',
      'amoxil',
      'පෙනිසිලින්',
      'ඇමොක්සිසිලින්',
    ],
    'sulfa drugs': [
      'sulfa',
      'sulfamethoxazole',
      'cotrimoxazole',
      'co-trimoxazole',
      'bactrim',
      'septrin',
      'sulfasalazine',
      'sulfadiazine',
      'celecoxib',
      'glibenclamide',
      'gliclazide',
      'සල්ෆා',
    ],
    'nsaids': [
      'ibuprofen',
      'diclofenac',
      'naproxen',
      'mefenamic',
      'ponstan',
      'ketoprofen',
      'piroxicam',
      'celecoxib',
      'etoricoxib',
      'meloxicam',
      'indomethacin',
      'voltaren',
      'brufen',
      'aspirin',
      'nsaid',
      'ඉබියුප්‍රොෆෙන්',
      'ඩයික්ලොෆෙනැක්',
    ],
    'aspirin': [
      'aspirin',
      'ecosprin',
      'disprin',
      'acetylsalicylic',
      'salicylate',
      'ඇස්පිරින්',
    ],
    'paracetamol': [
      'paracetamol',
      'acetaminophen',
      'panadol',
      'calpol',
      'panadeine',
      'piriton plus',
      'පැරසිටමෝල්',
      'පැනඩෝල්',
    ],
    'cephalosporins': [
      'cephalexin',
      'cefalexin',
      'cefuroxime',
      'cefixime',
      'ceftriaxone',
      'cefaclor',
      'cefadroxil',
      'cefpodoxime',
      'zinacef',
      'සෙෆලොස්පොරින්',
    ],
    'codeine / opioids': [
      'codeine',
      'tramadol',
      'morphine',
      'oxycodone',
      'pethidine',
      'panadeine',
      'opioid',
      'කෝඩීන්',
    ],
    'lactose': [
      'lactose',
      'dairy',
      'milk sugar',
      'ලැක්ටෝස්',
    ],
  };

  static const Map<String, List<String>> _conditionDrugKeywords = {
    'pregnancy': [
      'ibuprofen',
      'diclofenac',
      'naproxen',
      'mefenamic',
      'aspirin',
      'tetracycline',
      'doxycycline',
      'ciprofloxacin',
      'levofloxacin',
      'ofloxacin',
      'warfarin',
      'enalapril',
      'lisinopril',
      'losartan',
      'valsartan',
      'atorvastatin',
      'simvastatin',
      'rosuvastatin',
      'methotrexate',
      'isotretinoin',
      'valproate',
      'misoprostol',
    ],
    'breastfeeding': [
      'codeine',
      'tramadol',
      'aspirin',
      'tetracycline',
      'doxycycline',
      'chloramphenicol',
      'ciprofloxacin',
      'amiodarone',
      'lithium',
      'ergotamine',
    ],
    'asthma': [
      'ibuprofen',
      'diclofenac',
      'naproxen',
      'mefenamic',
      'aspirin',
      'nsaid',
      'propranolol',
      'timolol',
      'carvedilol',
      'atenolol',
    ],
    'gastritis': [
      'ibuprofen',
      'diclofenac',
      'naproxen',
      'mefenamic',
      'aspirin',
      'nsaid',
      'prednisolone',
      'dexamethasone',
      'hydrocortisone',
      'ketoprofen',
      'piroxicam',
      'iron',
      'ferrous',
    ],
    'kidney disease': [
      'ibuprofen',
      'diclofenac',
      'naproxen',
      'mefenamic',
      'nsaid',
      'metformin',
      'gentamicin',
      'amikacin',
      'vancomycin',
      'lithium',
      'spironolactone',
      'acyclovir',
    ],
    'liver disease': [
      'paracetamol',
      'acetaminophen',
      'panadol',
      'atorvastatin',
      'simvastatin',
      'rosuvastatin',
      'methotrexate',
      'isoniazid',
      'rifampicin',
      'valproate',
      'ketoconazole',
      'amiodarone',
    ],
    'hypertension': [
      'ibuprofen',
      'diclofenac',
      'naproxen',
      'nsaid',
      'pseudoephedrine',
      'phenylephrine',
      'prednisolone',
      'dexamethasone',
      'caffeine',
    ],
    'diabetes': [
      'prednisolone',
      'dexamethasone',
      'hydrocortisone',
      'betamethasone',
      'corticosteroid',
      'syrup',
      'cough syrup',
    ],
    'heart disease': [
      'ibuprofen',
      'diclofenac',
      'naproxen',
      'celecoxib',
      'etoricoxib',
      'pseudoephedrine',
      'phenylephrine',
      'salbutamol',
      'domperidone',
    ],
    'g6pd deficiency': [
      'cotrimoxazole',
      'sulfamethoxazole',
      'bactrim',
      'septrin',
      'nitrofurantoin',
      'ciprofloxacin',
      'primaquine',
      'dapsone',
      'aspirin',
    ],
  };

  static const Map<String, List<String>> _conditionPrecautionHints = {
    'pregnancy': ['pregnan', 'expectant', 'trimester', 'ගර්භණී', 'ගර්භනී'],
    'breastfeeding': ['breastfeed', 'lactat', 'nursing mother', 'මව්කිරි'],
    'asthma': ['asthma', 'bronchospasm', 'ඇදුම'],
    'gastritis': ['ulcer', 'gastric', 'gastritis', 'stomach bleed', 'ආමාශ', 'ගැස්ට්‍රයිටිස්'],
    'kidney disease': ['kidney', 'renal', 'වකුගඩු'],
    'liver disease': ['liver', 'hepatic', 'අක්මා', 'අක්මාව'],
    'hypertension': ['hypertension', 'high blood pressure', 'රුධිර පීඩන'],
    'diabetes': ['diabet', 'blood sugar', 'glucose', 'දියවැඩියා'],
    'heart disease': ['heart', 'cardiac', 'arrhythmia', 'හෘද'],
    'g6pd deficiency': ['g6pd', 'hemoly', 'haemoly'],
  };

  /// Evaluate a scanned or saved medicine against a family member's medical profile
  static AllergyGuardReport evaluate({
    required MedicineAnalysisResult medicine,
    required FamilyProfile profile,
  }) {
    if (!profile.hasHealthGuard) {
      return AllergyGuardReport(
        profile: profile,
        severity: SafetyConflictSeverity.unconfigured,
        matches: const [],
      );
    }

    final matches = <SafetyConflictMatch>[];

    // Core medicine identity text (brand + generic + formulation)
    final drugIdentityText = [
      medicine.english.brandName,
      medicine.english.genericName,
      medicine.sinhala.brandName,
      medicine.sinhala.genericName,
      medicine.packageType,
    ].join(' ').toLowerCase();

    // Broader clinical warning text (precautions + dietary + side effects)
    final precautionText = [
      ...medicine.english.precautions,
      ...medicine.sinhala.precautions,
      ...medicine.english.dietaryWarnings,
      ...medicine.sinhala.dietaryWarnings,
      medicine.english.usageInstructions,
    ].join(' ').toLowerCase();

    // 1. Check Allergies (CRITICAL risk)
    for (final allergy in profile.allergies) {
      final normalized = allergy.trim().toLowerCase();
      if (normalized.isEmpty) continue;

      final keywords = <String>{normalized};
      // Include drug-class synonyms if it matches a known preset
      for (final entry in _allergyKeywords.entries) {
        if (normalized.contains(entry.key) || entry.key.contains(normalized)) {
          keywords.addAll(entry.value);
        }
      }

      String? hitKeyword;
      for (final kw in keywords) {
        if (kw.length >= 3 && drugIdentityText.contains(kw)) {
          hitKeyword = kw;
          break;
        }
      }

      if (hitKeyword != null) {
        matches.add(
          SafetyConflictMatch(
            triggerName: allergy,
            category: 'allergy',
            severity: SafetyConflictSeverity.critical,
            titleEn: 'ALLERGY ALERT: $allergy',
            titleSi: 'අසාත්මිකතා අනතුරු ඇඟවීම: $allergy',
            explanationEn:
                '${profile.nameEn} has a recorded allergy to "$allergy". This medicine (${medicine.english.genericName}) contains or belongs to a conflicting class ("$hitKeyword"). Do NOT take without doctor approval.',
            explanationSi:
                '${profile.nameSi} ට "$allergy" අසාත්මිකතාවයක් සටහන් කර ඇත. මෙම ඖෂධයේ (${medicine.sinhala.genericName}) ඊට ගැටෙන රසායනික ද්‍රව්‍ය අඩංගු විය හැක. වෛද්‍ය උපදෙස් නොමැතිව ගැනීමෙන් වළකින්න!',
          ),
        );
      }
    }

    // 2. Check Chronic & Clinical Conditions
    for (final condition in profile.conditions) {
      final normalized = condition.trim().toLowerCase();
      if (normalized.isEmpty) continue;

      List<String> directDrugKeywords = [];
      List<String> precautionHints = [normalized];

      for (final entry in _conditionDrugKeywords.entries) {
        if (normalized.contains(entry.key) || entry.key.contains(normalized)) {
          directDrugKeywords = entry.value;
          break;
        }
      }
      for (final entry in _conditionPrecautionHints.entries) {
        if (normalized.contains(entry.key) || entry.key.contains(normalized)) {
          precautionHints = entry.value;
          break;
        }
      }

      String? matchedDrug;
      for (final kw in directDrugKeywords) {
        if (drugIdentityText.contains(kw)) {
          matchedDrug = kw;
          break;
        }
      }

      bool matchedPrecaution = false;
      if (matchedDrug == null) {
        for (final hint in precautionHints) {
          if (hint.length >= 4 && precautionText.contains(hint)) {
            matchedPrecaution = true;
            break;
          }
        }
      }

      if (matchedDrug != null || matchedPrecaution) {
        final isHighRiskCondition = normalized.contains('pregnan') ||
            normalized.contains('g6pd') ||
            (matchedDrug != null &&
                (normalized.contains('asthma') ||
                    normalized.contains('kidney') ||
                    normalized.contains('liver')));

        matches.add(
          SafetyConflictMatch(
            triggerName: condition,
            category: 'condition',
            severity: isHighRiskCondition
                ? SafetyConflictSeverity.critical
                : SafetyConflictSeverity.caution,
            titleEn: 'Condition Caution: $condition',
            titleSi: 'සෞඛ්‍ය තත්ත්ව අවවාදය: $condition',
            explanationEn: matchedDrug != null
                ? '${profile.nameEn} has "$condition" recorded. Active ingredient "$matchedDrug" may carry risks or require dose adjustment for this condition. Consult your doctor first.'
                : 'This medicine\'s clinical precautions specifically mention "$condition", which is listed in ${profile.nameEn}\'s health profile. Verify safety with a doctor or pharmacist.',
            explanationSi: matchedDrug != null
                ? '${profile.nameSi} ගේ සෞඛ්‍ය වාර්තාවේ "$condition" සඳහන්ව ඇත. මෙම ඖෂධය එම තත්ත්වයට අවදානම් හෝ මාත්‍රාව වෙනස් කළ යුතු විය හැක. වෛද්‍යවරයෙකුගෙන් විමසන්න.'
                : 'මෙම ඖෂධයේ පූර්වාරක්ෂාවන්හි "$condition" තත්ත්වය පිළිබඳව අවවාද සඳහන්ව ඇත. භාවිතයට පෙර වෛද්‍ය උපදෙස් ලබාගන්න.',
          ),
        );
      }
    }

    if (matches.isEmpty) {
      return AllergyGuardReport(
        profile: profile,
        severity: SafetyConflictSeverity.safe,
        matches: const [],
      );
    }

    final hasCritical =
        matches.any((m) => m.severity == SafetyConflictSeverity.critical);
    return AllergyGuardReport(
      profile: profile,
      severity: hasCritical
          ? SafetyConflictSeverity.critical
          : SafetyConflictSeverity.caution,
      matches: matches,
    );
  }

  /// Build concise patient profile context for Gemini Vision prompt injection
  static String buildGeminiProfileContext(FamilyProfile? profile) {
    if (profile == null || !profile.hasHealthGuard) return '';
    final buffer = StringBuffer();
    buffer.writeln('\nPATIENT SAFETY PROFILE (${profile.nameEn}):');
    if (profile.allergies.isNotEmpty) {
      buffer.writeln('- Recorded Allergies: ${profile.allergies.join(', ')}');
    }
    if (profile.conditions.isNotEmpty) {
      buffer.writeln('- Recorded Conditions: ${profile.conditions.join(', ')}');
    }
    buffer.writeln(
      'If this medicine conflicts with any recorded allergy or condition above, prominently list a clear warning at the very top of both Sinhala and English "precautions" arrays.',
    );
    return buffer.toString();
  }
}
