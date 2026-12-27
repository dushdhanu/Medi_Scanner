import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/family_profile.dart';
import '../models/illness_remedy_result.dart';
import '../models/medicine_analysis_result.dart';
import '../models/prescription_analysis_result.dart';
import 'allergy_guard_service.dart';
import 'api_key_service.dart';

class GeminiServiceException implements Exception {
  final String message;
  final String? code;

  const GeminiServiceException(this.message, {this.code});

  @override
  String toString() => message;
}

class GeminiService {
  /// Benchmarked ultra-fast Gemini Flash-Lite vision models (1.5s–5.5s response).
  /// Replaces slow thinking/pro models that previously caused 3–4 minute waits.
  static const List<String> _candidateModels = [
    'gemini-3.5-flash-lite',
    'gemini-flash-lite-latest',
    'gemini-3.1-flash-lite',
    'gemini-3.1-flash-lite-preview',
    'gemini-flash-latest',
  ];

  static String? _cachedWorkingModel = 'gemini-3.5-flash-lite';

  static const Duration _fastPerModelTimeout = Duration(seconds: 16);
  static const Duration _prescriptionPerModelTimeout = Duration(seconds: 20);
  static const Duration _overallDeadline = Duration(seconds: 28);

  static const String _systemInstruction = '''
You are an expert Sri Lankan clinical pharmacist, pharmaceutical vision OCR specialist, and bilingual medical communicator.
Analyze the medicine image (tablet, capsule, blister strip, syrup bottle, ointment tube, inhaler, or box) and accurately extract:
1. Brand name, Generic active ingredient(s), Dosage strength, Package type, Manufacturer, Expiry date, Batch number.
2. Primary clinical uses (2-3 crisp bullets), concise safe usage instructions, common side effects (2-3 crisp bullets), essential precautions (2-3 crisp bullets), storage guidelines, label readability notice (if anything is blurry/obscured), Sri Lankan SPC / Rajya Osu Sala generic alternative, and dietary/drink warnings (1-3 crisp bullets).

SPEED & CLARITY RULE: Be concise and accurate (1 crisp line per bullet) so responses return rapidly without fluff.

Provide complete data in TWO languages:
1. Sinhala (සිංහල): Natural Sri Lankan clinical Sinhala.
2. English: Clear clinical medical English.

OUTPUT FORMAT (STRICT VALID JSON ONLY):
{
  "isMedicine": true,
  "confidenceRating": "High" | "Moderate" | "Low" | "Uncertain",
  "packageType": "Tablet/Capsule" | "Blister Pack" | "Syrup Bottle" | "Ointment Tube" | "Other",
  "identifiedManufacturer": "Manufacturer Name or Unknown",
  "expiryDate": "MM/YYYY or null",
  "batchNumber": "Batch number or null",
  "sinhala": {
    "brandName": "වෙළඳ නාමය (සිංහලෙන්)",
    "genericName": "ක්‍රියාකාරී ද්‍රව්‍ය සහ මාත්‍රාව",
    "dosageStrength": "මාත්‍රාව",
    "clinicalUses": ["භාවිතය 1", "භාවිතය 2"],
    "usageInstructions": "භාවිතය සඳහා කෙටි පැහැදිලි උපදෙස්",
    "sideEffects": ["අතුරු ආබාධය 1", "අතුරු ආබාධය 2"],
    "precautions": ["පූර්වාරක්ෂාව 1", "පූර්වාරක්ෂාව 2"],
    "storageGuidelines": "ගබඩා කිරීමේ උපදෙස්",
    "unreadableNotice": "අපැහැදිලි කොටස් ඇත්නම් පමණක් සටහනක් (නැත්නම් null)",
    "spcGenericAlternative": "රාජ්‍ය ඔසු සල / SPC ආදේශකය",
    "dietaryWarnings": ["ආහාර/පාන අවවාදය"]
  },
  "english": {
    "brandName": "Brand Name",
    "genericName": "Generic active ingredient(s)",
    "dosageStrength": "Dosage Strength",
    "clinicalUses": ["Indication 1", "Indication 2"],
    "usageInstructions": "Concise usage instructions",
    "sideEffects": ["Side effect 1", "Side effect 2"],
    "precautions": ["Precaution 1", "Precaution 2"],
    "storageGuidelines": "Storage guidelines",
    "unreadableNotice": "Notice if text is blurry/obscured, else null",
    "spcGenericAlternative": "SPC / Rajya Osu Sala generic alternative",
    "dietaryWarnings": ["Dietary/drink warning"]
  },
  "generalWarning": "Medical Disclaimer: Always consult a licensed physician or pharmacist before taking any medicine."
}

If the image is NOT a medicine or too blurry, set "isMedicine": false, "confidenceRating": "Uncertain".
STRICT LOOSE PILL SAFETY RULE: If the photo shows a loose, unmarked/plain tablet or capsule WITHOUT clearly legible printed/engraved imprint letters, numbers, or brand logos, DO NOT GUESS with high confidence. Set "confidenceRating": "Uncertain" (or "Low"), state clearly in "unreadableNotice" (Sinhala & English) that unmarked loose pills cannot be safely confirmed from a photo alone, and ask the user to upload their Doctor's Prescription (වෛද්‍ය බෙහෙත් තුණ්ඩුව) or blister strip.
''';

  /// Prioritized list of fast verified models to try
  static List<String> _getModelsToTry() {
    if (_cachedWorkingModel != null) {
      return [
        _cachedWorkingModel!,
        ..._candidateModels.where((m) => m != _cachedWorkingModel),
      ];
    }
    return List<String>.from(_candidateModels);
  }

  /// Check whether an error indicates an unavailable, busy, or timed-out model
  static bool _isModelUnavailableOrBusy(String msg) {
    return msg.contains('not found') ||
        msg.contains('not supported') ||
        msg.contains('no longer available') ||
        msg.contains('deprecated') ||
        msg.contains('update your code') ||
        msg.contains('503') ||
        msg.contains('high demand') ||
        msg.contains('unavailable') ||
        msg.contains('server error') ||
        msg.contains('overloaded') ||
        msg.contains('timeout') ||
        msg.contains('timed out') ||
        msg.contains('connection closed') ||
        msg.contains('404');
  }

  /// Shared fast-failover runner guaranteeing sub-30s completion with automatic model fallback
  static Future<String> _generateFast({
    required String apiKey,
    required List<Content> contents,
    required bool expectJson,
    double temperature = 0.15,
    int maxOutputTokens = 2048,
    Duration? perModelTimeout,
  }) async {
    final modelsToTry = _getModelsToTry();
    final deadline = DateTime.now().add(_overallDeadline);
    final singleTimeout = perModelTimeout ?? _fastPerModelTimeout;
    String? lastError;

    int i = 0;
    while (i < modelsToTry.length) {
      final remaining = deadline.difference(DateTime.now());
      if (remaining.inMilliseconds <= 1500) {
        break;
      }

      final modelName = modelsToTry[i];
      i++;

      final effectiveTimeout =
          remaining < singleTimeout ? remaining : singleTimeout;

      try {
        final model = GenerativeModel(
          model: modelName,
          apiKey: apiKey,
          generationConfig: GenerationConfig(
            temperature: temperature,
            maxOutputTokens: maxOutputTokens,
            responseMimeType: expectJson ? 'application/json' : null,
          ),
        );

        final response = await model
            .generateContent(contents)
            .timeout(effectiveTimeout);

        final rawText = response.text;
        if (rawText == null || rawText.trim().isEmpty) {
          lastError = 'Empty response from $modelName';
          continue;
        }

        // Remember the fastest working model for immediate next scans
        _cachedWorkingModel = modelName;
        return rawText;
      } on TimeoutException {
        lastError = '$modelName timed out after ${effectiveTimeout.inSeconds}s';
        // Immediately rotate away from slow cached model
        if (_cachedWorkingModel == modelName) {
          _cachedWorkingModel = null;
        }
        continue;
      } on GenerativeAIException catch (e) {
        final msg = e.message.toLowerCase();
        if (msg.contains('api_key') ||
            msg.contains('unauthorized') ||
            msg.contains('invalid api key')) {
          throw const GeminiServiceException(
            'The configured Gemini API key in .env is invalid or unauthorized.',
            code: 'INVALID_API_KEY',
          );
        }
        if (msg.contains('quota') ||
            msg.contains('resource_exhausted') ||
            msg.contains('rate limit')) {
          throw const GeminiServiceException(
            'Gemini API rate limit reached. Please wait a few seconds and try again.',
            code: 'QUOTA_EXCEEDED',
          );
        }
        if (_isModelUnavailableOrBusy(msg)) {
          lastError = e.message;
          if (_cachedWorkingModel == modelName) {
            _cachedWorkingModel = null;
          }
          continue;
        }
        throw GeminiServiceException(
          'Gemini Vision error: ${e.message}',
          code: 'GEMINI_ERROR',
        );
      } catch (e) {
        if (e is GeminiServiceException) rethrow;
        final errStr = e.toString().toLowerCase();
        if (_isModelUnavailableOrBusy(errStr)) {
          lastError = e.toString();
          if (_cachedWorkingModel == modelName) {
            _cachedWorkingModel = null;
          }
          continue;
        }
        throw GeminiServiceException(
          'Network error connecting to Gemini AI: $e. Please check your internet connection.',
          code: 'NETWORK_OR_UNKNOWN',
        );
      }
    }

    throw GeminiServiceException(
      'Scan took too long or servers are busy ($lastError). Please check your internet connection and tap scan again.',
      code: 'TIMEOUT_OR_UNAVAILABLE',
    );
  }

  /// Analyze the medicine image using ultra-fast Gemini Vision Flash-Lite
  static Future<MedicineAnalysisResult> analyzeMedicineImage({
    required Uint8List imageBytes,
    required String mimeType,
    String? customApiKey,
    String? localImagePath,
    FamilyProfile? activeProfile,
  }) async {
    final apiKey = (customApiKey != null && customApiKey.trim().isNotEmpty)
        ? customApiKey.trim()
        : await ApiKeyService.getApiKey();

    if (apiKey.isEmpty) {
      throw const GeminiServiceException(
        'Gemini API key is missing in the .env file. Please verify GEMINI_API_KEY in .env.',
        code: 'MISSING_API_KEY',
      );
    }

    final profileContext =
        AllergyGuardService.buildGeminiProfileContext(activeProfile);
    final promptText = TextPart(
      '$_systemInstruction\n\nAnalyze this medicine image quickly and accurately. Output strict concise JSON.$profileContext',
    );

    final rawText = await _generateFast(
      apiKey: apiKey,
      expectJson: true,
      temperature: 0.1,
      maxOutputTokens: 2048,
      contents: [
        Content.multi([promptText, DataPart(mimeType, imageBytes)]),
      ],
    );

    try {
      final decoded = jsonDecode(_extractJson(rawText));
      if (decoded is! Map<String, dynamic>) {
        throw const GeminiServiceException(
          'Unexpected data format returned from AI model. Please try again.',
          code: 'INVALID_JSON_STRUCTURE',
        );
      }
      return MedicineAnalysisResult.fromJson(
        decoded,
        imagePath: localImagePath,
      ).copyWith(
        profileId: activeProfile?.id ?? 'self',
      );
    } on FormatException catch (e) {
      throw GeminiServiceException(
        'Failed to parse medical insight data: ${e.message}. Please try scanning again.',
        code: 'PARSE_ERROR',
      );
    }
  }

  /// Analyze drug-to-drug interactions rapidly using Flash-Lite vision
  static Future<String> checkDrugInteraction({
    required Uint8List bytesA,
    required Uint8List bytesB,
    String? customApiKey,
  }) async {
    final apiKey = (customApiKey != null && customApiKey.trim().isNotEmpty)
        ? customApiKey.trim()
        : await ApiKeyService.getApiKey();

    if (apiKey.isEmpty) {
      throw const GeminiServiceException(
        'Gemini API key is missing in the .env file. Please verify GEMINI_API_KEY in .env.',
        code: 'MISSING_API_KEY',
      );
    }

    const prompt = '''
You are an expert clinical pharmacologist.
Analyze these two medicine images (Medicine 1 and Medicine 2) concisely.
Identify active ingredients and determine any Drug-to-Drug Interaction (DDI) or danger if taken together.

Format concisely in TWO sections:
1. සිංහලෙන් (Sinhala):
- ඖෂධ 1 සහ ඖෂධ 2 හි ක්‍රියාකාරී ද්‍රව්‍ය
- අන්තර්ක්‍රියා අවදානම් මට්ටම: [ආරක්ෂිතයි / ප්‍රවේශම් වන්න / ඉතා අනතුරුදායකයි]
- කෙටි වෛද්‍ය පැහැදිලි කිරීම සහ නිර්දේශ

2. In English:
- Identified compounds
- Interaction Risk Level: [Safe / Moderate Caution / Severe Danger]
- Concise clinical explanation & pharmacist recommendation

Finish with a brief medical disclaimer.
''';

    return _generateFast(
      apiKey: apiKey,
      expectJson: false,
      temperature: 0.15,
      maxOutputTokens: 1400,
      contents: [
        Content.multi([
          TextPart(prompt),
          DataPart('image/jpeg', bytesA),
          DataPart('image/jpeg', bytesB),
        ]),
      ],
    );
  }

  /// Dedicated Loose Pill / Capsule Identifier using fast Gemini Vision Flash-Lite
  static Future<MedicineAnalysisResult> identifyLoosePill({
    required Uint8List frontImageBytes,
    Uint8List? backImageBytes,
    String mimeType = 'image/jpeg',
    String? imprintHint,
    String? shapeHint,
    String? colorHint,
    String? scoreLineHint,
    String? localImagePath,
    FamilyProfile? activeProfile,
    String? customApiKey,
  }) async {
    final apiKey = (customApiKey != null && customApiKey.trim().isNotEmpty)
        ? customApiKey.trim()
        : await ApiKeyService.getApiKey();

    if (apiKey.isEmpty) {
      throw const GeminiServiceException(
        'Gemini API key is missing in the .env file. Please verify GEMINI_API_KEY in .env.',
        code: 'MISSING_API_KEY',
      );
    }

    final clueLines = <String>[];
    if (imprintHint != null && imprintHint.trim().isNotEmpty) {
      clueLines.add('- Imprint Code: "${imprintHint.trim()}"');
    }
    if (shapeHint != null && shapeHint.trim().isNotEmpty) {
      clueLines.add('- Shape: ${shapeHint.trim()}');
    }
    if (colorHint != null && colorHint.trim().isNotEmpty) {
      clueLines.add('- Color: ${colorHint.trim()}');
    }
    if (scoreLineHint != null && scoreLineHint.trim().isNotEmpty) {
      clueLines.add('- Score Line: ${scoreLineHint.trim()}');
    }

    final cluesText = clueLines.isEmpty
        ? 'Inspect the photograph(s) carefully.'
        : 'USER VISUAL CLUES:\n${clueLines.join('\n')}';

    final profileContext =
        AllergyGuardService.buildGeminiProfileContext(activeProfile);

    final pillPrompt = '''
$_systemInstruction

SPECIALIZED TASK: LOOSE PILL / TABLET / CAPSULE IDENTIFICATION
Inspecting close-up image(s) of a loose pill/capsule (front${backImageBytes != null ? ' & back' : ''}).
$cluesText
$profileContext

CLINICAL SAFETY RULES (MUST FOLLOW):
1. Check stamped/printed imprint letters, numbers, logos, capsule color, score line, and shape.
2. ONLY assign "confidenceRating": "High" or "Moderate" when the imprint/logo/capsule marking is clearly legible and matches a known drug.
3. If PLAIN / UNMARKED, blurry, or ambiguous:
   - MUST set "confidenceRating": "Uncertain" (or "Low"). NEVER guess!
   - "sinhala.brandName": "තහවුරු නොකළ පෙත්ත" | "english.brandName": "Unverified Loose Pill (Confirmation Needed)".
   - "sinhala.unreadableNotice": "මෙම පෙත්තේ පැහැදිලි අකුරු හෝ අංක සලකුණක් හඳුනාගත නොහැක. සලකුණක් නැති තනි පෙති ඡායාරූපයකින් පමණක් 100% තහවුරු කිරීම අනතුරුදායකයි. කරුණාකර වෛද්‍ය බෙහෙත් තුණ්ඩුව (Prescription) ලබා දී තහවුරු කරගන්න."
   - "english.unreadableNotice": "No clear imprint marking detected. Plain unmarked pills cannot be safely confirmed by photo alone. Please upload your Doctor's Prescription or check with a pharmacist."
4. Set "packageType": "Loose Tablet/Capsule".
Output STRICT concise JSON only.
''';

    final rawText = await _generateFast(
      apiKey: apiKey,
      expectJson: true,
      temperature: 0.1,
      maxOutputTokens: 2048,
      contents: [
        Content.multi([
          TextPart(pillPrompt),
          DataPart(mimeType, frontImageBytes),
          if (backImageBytes != null) DataPart(mimeType, backImageBytes),
        ]),
      ],
    );

    try {
      final decoded = jsonDecode(_extractJson(rawText));
      if (decoded is! Map<String, dynamic>) {
        throw const GeminiServiceException(
          'Unexpected data format returned from AI model. Please try again.',
          code: 'INVALID_JSON_STRUCTURE',
        );
      }
      return MedicineAnalysisResult.fromJson(
        decoded,
        imagePath: localImagePath,
      ).copyWith(
        profileId: activeProfile?.id ?? 'self',
      );
    } on FormatException catch (e) {
      throw GeminiServiceException(
        'Failed to parse loose pill response: ${e.message}',
        code: 'PILL_ID_PARSE_ERROR',
      );
    }
  }

  /// Decipher handwritten doctor's prescriptions rapidly with full bilingual details
  static Future<PrescriptionAnalysisResult> analyzePrescriptionImage({
    required Uint8List imageBytes,
    String? imagePath,
    Uint8List? referencePillBytes,
    String? referencePillHint,
    FamilyProfile? activeProfile,
    String? customApiKey,
  }) async {
    final apiKey = (customApiKey != null && customApiKey.trim().isNotEmpty)
        ? customApiKey.trim()
        : await ApiKeyService.getApiKey();

    if (apiKey.isEmpty) {
      throw const GeminiServiceException(
        'Gemini API key is missing in the .env file. Please verify GEMINI_API_KEY in .env.',
        code: 'MISSING_API_KEY',
      );
    }

    final profileContext =
        AllergyGuardService.buildGeminiProfileContext(activeProfile);
    final pillCrossCheckBlock = referencePillBytes != null
        ? '''
EXTRA CROSS-MATCH TASK:
Image 2 shows an UNVERIFIED LOOSE PILL${referencePillHint != null && referencePillHint.isNotEmpty ? ' ($referencePillHint)' : ''}.
Compare its appearance against every prescribed medicine. If one matches, set "isMatchedToScannedPill": true and explain clearly in "pillMatchSummaryEn" and "pillMatchSummarySi".
'''
        : '';

    final prescriptionPrompt = '''
You are a senior Sri Lankan clinical pharmacist & handwritten prescription OCR expert.
$profileContext
$pillCrossCheckBlock

Examine Image 1 (handwritten prescription) and extract Doctor/Clinic, Date, Patient Name, and EVERY prescribed medicine with concise, complete Sinhala & English details:
- drugName, genericName, dosageStrength, frequencyCode (o.d./mane/nocte/b.d./t.d.s./q.d.s./p.r.n.), instructionsEn, instructionsSi, mealTiming, mealTimingSi, duration, durationSi, clinicalUsesEn (2 items), clinicalUsesSi (2 items), sideEffectsEn (2 items), sideEffectsSi (2 items), specialPrecautions, specialPrecautionsSi, foodAdviceEn, foodAdviceSi, pillAppearanceEn, pillAppearanceSi, spcAlternative, isMatchedToScannedPill.

Return STRICT VALID concise JSON ONLY:
{
  "doctorOrClinicName": string or null,
  "prescriptionDate": string or null,
  "patientName": string or null,
  "medicines": [
    {
      "drugName": "string",
      "genericName": "string",
      "dosageStrength": "string",
      "frequencyCode": "string",
      "instructionsEn": "string",
      "instructionsSi": "string",
      "mealTiming": "string",
      "mealTimingSi": "string",
      "duration": "string",
      "durationSi": "string",
      "clinicalUsesEn": ["string"],
      "clinicalUsesSi": ["string"],
      "sideEffectsEn": ["string"],
      "sideEffectsSi": ["string"],
      "specialPrecautions": "string or null",
      "specialPrecautionsSi": "string or null",
      "foodAdviceEn": "string or null",
      "foodAdviceSi": "string or null",
      "pillAppearanceEn": "string or null",
      "pillAppearanceSi": "string or null",
      "spcAlternative": "string or null",
      "isMatchedToScannedPill": false
    }
  ],
  "clinicalNotesEn": "Brief overall summary",
  "clinicalNotesSi": "කෙටි සමස්ත වෛද්‍ය උපදෙස්",
  "pillMatchSummaryEn": string or null,
  "pillMatchSummarySi": string or null,
  "generalWarning": "Always verify handwritten prescriptions with a licensed pharmacist."
}
''';

    final rawText = await _generateFast(
      apiKey: apiKey,
      expectJson: true,
      temperature: 0.15,
      maxOutputTokens: 2800,
      perModelTimeout: _prescriptionPerModelTimeout,
      contents: [
        Content.multi([
          TextPart(prescriptionPrompt),
          DataPart('image/jpeg', imageBytes),
          if (referencePillBytes != null)
            DataPart('image/jpeg', referencePillBytes),
        ]),
      ],
    );

    try {
      final decoded = jsonDecode(_extractJson(rawText)) as Map<String, dynamic>;
      return PrescriptionAnalysisResult.fromJson(
        decoded,
        imagePath: imagePath,
      );
    } on FormatException catch (e) {
      throw GeminiServiceException(
        'Failed to parse prescription data: ${e.message}',
        code: 'PRESCRIPTION_PARSE_ERROR',
      );
    }
  }

  /// Provide comprehensive illness details, instant relief & authentic Sri Lankan Sinhala remedies
  static Future<IllnessRemedyResult> analyzeIllnessAndRemedies({
    required String query,
    FamilyProfile? activeProfile,
    String? customApiKey,
  }) async {
    final apiKey = (customApiKey != null && customApiKey.trim().isNotEmpty)
        ? customApiKey.trim()
        : await ApiKeyService.getApiKey();

    if (apiKey.isEmpty) {
      throw const GeminiServiceException(
        'Gemini API key is missing in the .env file. Please verify GEMINI_API_KEY in .env.',
        code: 'MISSING_API_KEY',
      );
    }

    final profileContext =
        AllergyGuardService.buildGeminiProfileContext(activeProfile);

    final illnessPrompt = '''
You are a senior Sri Lankan medical doctor AND certified Ayurvedic / Hela Wedakama (සිංහල වෙදකම) specialist.
USER QUERY (Sinhala, Singlish, or English): "$query"
$profileContext

RULES:
1. SAFETY TRIAGE: If life-threatening emergency (chest pain, stroke, severe breathing difficulty, dengue warning signs, poisoning, snake bite, severe bleeding, high fever in infant), set "isEmergencyCondition": true, "severityLevel": "Urgent", and urge calling 1990 Suwa Seriya immediately.
2. Provide ONLY authentic, genuine, safe remedies — NEVER invent fake herbs or prescribe Rx-only antibiotics/steroids:
   - "instantReliefRemedies" (2-3 items): Real immediate-relief methods that work right now.
   - "sinhalaRemedies" (2-3 items): Genuine Sri Lankan traditional Sinhala/Ayurvedic remedies (e.g. Koththamalli+Inguru, Paspanguwa, Veniwelgata, Komarika, Karabu nati, Kaha+Mee pani, Polpala, Ranawara, Beli mal, Rasakinda, Nelli, etc. matched accurately to this illness) with ingredients, preparation & honest cautions.
3. Keep every bullet crisp and concise for fast response.

Return STRICT VALID JSON ONLY:
{
  "isEmergencyCondition": false,
  "emergencyAlertSi": string or null,
  "emergencyAlertEn": string or null,
  "severityLevel": "Mild" | "Moderate" | "Urgent",
  "sinhala": {
    "illnessName": "රෝගයේ නම",
    "overview": "කෙටි පැහැදිලි හැඳින්වීම",
    "commonCauses": ["හේතුව 1", "හේතුව 2"],
    "keySymptoms": ["ලක්ෂණය 1", "ලක්ෂණය 2"],
    "instantReliefRemedies": [
      {"title": "ප්‍රතිකාරය", "method": "කරන ආකාරය", "howItHelps": "සහනය ලැබෙන හැටි"}
    ],
    "sinhalaRemedies": [
      {"name": "සිංහල බෙහෙත", "ingredients": ["ද්‍රව්‍ය 1", "ද්‍රව්‍ය 2"], "preparationAndUsage": "සාදන හා ගන්නා ආකාරය", "caution": "සැලකිලිමත් විය යුතු අය"}
    ],
    "helpfulFoods": ["ආහාර 1", "ආහාර 2"],
    "foodsToAvoid": ["වළකින්න 1", "වළකින්න 2"],
    "whenToSeeDoctor": ["වෛද්‍යවරයා හමුවිය යුතු ලක්ෂණ 1", "ලක්ෂණ 2"],
    "profileSafetyNote": string or null
  },
  "english": {
    "illnessName": "Illness Name",
    "overview": "Concise overview",
    "commonCauses": ["Cause 1", "Cause 2"],
    "keySymptoms": ["Symptom 1", "Symptom 2"],
    "instantReliefRemedies": [
      {"title": "Immediate relief", "method": "Steps", "howItHelps": "How it helps"}
    ],
    "sinhalaRemedies": [
      {"name": "Authentic Sinhala remedy", "ingredients": ["Item 1", "Item 2"], "preparationAndUsage": "Preparation & usage", "caution": "Caution"}
    ],
    "helpfulFoods": ["Food 1", "Food 2"],
    "foodsToAvoid": ["Avoid 1", "Avoid 2"],
    "whenToSeeDoctor": ["Red flag 1", "Red flag 2"],
    "profileSafetyNote": string or null
  },
  "medicalDisclaimer": "මෙම තොරතුරු සාමාන්‍ය සෞඛ්‍ය අවබෝධය සහ ප්‍රථමාධාර සහාය සඳහා පමණි. රෝග ලක්ෂණ පවතී නම් සුදුසුකම් ලත් වෛද්‍යවරයෙකු හමුවන්න."
}
''';

    final rawText = await _generateFast(
      apiKey: apiKey,
      expectJson: true,
      temperature: 0.2,
      maxOutputTokens: 2400,
      contents: [Content.text(illnessPrompt)],
    );

    try {
      final decoded = jsonDecode(_extractJson(rawText)) as Map<String, dynamic>;
      return IllnessRemedyResult.fromJson(
        decoded,
        queryOverride: query.trim(),
      );
    } on FormatException catch (e) {
      throw GeminiServiceException(
        'Failed to parse illness guide: ${e.message}',
        code: 'ILLNESS_GUIDE_PARSE_ERROR',
      );
    }
  }

  /// Strip markdown ```json ... ``` wrapper if present
  static String _extractJson(String text) {
    var trimmed = text.trim();
    if (trimmed.startsWith('```json')) {
      trimmed = trimmed.substring(7);
    } else if (trimmed.startsWith('```')) {
      trimmed = trimmed.substring(3);
    }
    if (trimmed.endsWith('```')) {
      trimmed = trimmed.substring(0, trimmed.length - 3);
    }
    return trimmed.trim();
  }
}
