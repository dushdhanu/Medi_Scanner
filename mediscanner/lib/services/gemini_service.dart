import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/family_profile.dart';
import '../models/illness_remedy_result.dart';
import '../models/medicine_analysis_result.dart';
import '../models/prescription_analysis_result.dart';
import 'allergy_guard_service.dart';
import 'api_key_service.dart';
import 'image_optimizer_service.dart';
import 'sinhala_text_sanitizer.dart';

class GeminiServiceException implements Exception {
  final String message;
  final String? code;

  const GeminiServiceException(this.message, {this.code});

  @override
  String toString() => message;
}

class GeminiService {
  /// Live-benchmarked fastest REAL-IMAGE multimodal Gemini models:
  /// - gemini-3.1-flash-lite: ~3.3s–4.5s on real image + full bilingual JSON
  /// - gemini-flash-lite-latest: ~5s–7.4s fast hedged backup
  /// - gemini-3.1-flash-lite-preview: secondary backup
  static const List<String> _candidateModels = [
    'gemini-3.1-flash-lite',
    'gemini-flash-lite-latest',
    'gemini-3.1-flash-lite-preview',
  ];

  static String? _cachedWorkingModel = 'gemini-3.1-flash-lite';

  static const Duration _hedgeDelay = Duration(milliseconds: 4500);
  static const Duration _perRequestTimeout = Duration(seconds: 15);
  static const Duration _overallDeadline = Duration(seconds: 24);

  static const String _systemInstruction = '''
You are an expert Sri Lankan clinical pharmacist, pharmaceutical vision OCR specialist, and bilingual medical communicator.
Analyze the medicine image (tablet, capsule, blister strip, syrup bottle, ointment tube, inhaler, or box) and extract:
1. Brand name, Generic active ingredient(s), Dosage strength, Package type, Manufacturer, Expiry date, Batch number.
2. Primary clinical uses (2-3 crisp bullets), concise safe usage instructions, common side effects (2-3 crisp bullets), essential precautions (2-3 crisp bullets), storage guidelines, label readability notice (if anything is blurry/obscured), Sri Lankan SPC / Rajya Osu Sala generic alternative, and dietary/drink warnings (1-2 crisp bullets).

SPEED RULE: Keep each bullet crisp and accurate (1 short sentence per bullet) so output returns in seconds.

Provide complete data in TWO languages:
1. Sinhala (සිංහල): Natural, modern Sri Lankan clinical Sinhala.
   STRICT SINHALA UNICODE RULE: Use ONLY pure Sinhala Unicode (U+0D80-U+0DFF) plus standard ASCII/numbers/punctuation. NEVER output Bengali, Hindi/Devanagari, Tamil, Malayalam, or any other non-Sinhala script letters inside Sinhala words. Always use canonical precomposed vowel signs (ේ, ො, ෝ, ෛ, ෞ) and avoid archaic touching conjuncts (බැඳි අකුරු).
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

  static List<String> _getModelsToTry() {
    if (_cachedWorkingModel != null &&
        _candidateModels.contains(_cachedWorkingModel)) {
      return [
        _cachedWorkingModel!,
        ..._candidateModels.where((m) => m != _cachedWorkingModel),
      ];
    }
    return List<String>.from(_candidateModels);
  }

  /// Execute a single direct REST call to Gemini v1beta with real client abort on cancel/timeout.
  static Future<String> _callSingleModel({
    required String modelName,
    required String apiKey,
    required List<Map<String, dynamic>> parts,
    required bool expectJson,
    required double temperature,
    required int maxOutputTokens,
    required Duration timeout,
    required http.Client client,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent?key=$apiKey',
    );

    final genConfig = <String, dynamic>{
      'temperature': temperature,
      'maxOutputTokens': maxOutputTokens,
    };
    if (expectJson) {
      genConfig['responseMimeType'] = 'application/json';
    }

    final payload = jsonEncode({
      'contents': [
        {'parts': parts},
      ],
      'generationConfig': genConfig,
    });

    final response = await client
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: payload,
        )
        .timeout(timeout);

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final candidates = decoded['candidates'];
        if (candidates is List && candidates.isNotEmpty) {
          final first = candidates.first;
          if (first is Map<String, dynamic>) {
            final content = first['content'];
            if (content is Map<String, dynamic>) {
              final respParts = content['parts'];
              if (respParts is List && respParts.isNotEmpty) {
                final text = respParts
                    .whereType<Map<String, dynamic>>()
                    .map((p) => p['text']?.toString() ?? '')
                    .join()
                    .trim();
                if (text.isNotEmpty) {
                  return text;
                }
              }
            }
          }
        }
      }
      throw const GeminiServiceException(
        'Empty response from Gemini AI.',
        code: 'EMPTY_RESPONSE',
      );
    }

    String errMsg = 'HTTP ${response.statusCode}';
    try {
      final errJson = jsonDecode(response.body);
      if (errJson is Map<String, dynamic> && errJson['error'] is Map) {
        errMsg = (errJson['error']['message']?.toString() ?? errMsg);
      }
    } catch (_) {}

    final lower = errMsg.toLowerCase();
    if (response.statusCode == 401 ||
        response.statusCode == 403 ||
        lower.contains('api key not valid') ||
        lower.contains('invalid api key')) {
      throw const GeminiServiceException(
        'The configured Gemini API key in .env is invalid or unauthorized.',
        code: 'INVALID_API_KEY',
      );
    }
    if (response.statusCode == 429 ||
        lower.contains('quota') ||
        lower.contains('rate limit')) {
      throw const GeminiServiceException(
        'Gemini API rate limit reached. Please wait a few seconds and retry.',
        code: 'QUOTA_EXCEEDED',
      );
    }

    throw GeminiServiceException(
      '$modelName failed (${response.statusCode}): $errMsg',
      code: 'RETRYABLE_MODEL_ERROR',
    );
  }

  /// Ultra-fast hedged multi-model runner:
  /// Starts the fastest verified model immediately; if it hasn't replied within
  /// 4.5s (or fails early), automatically races the backup model in parallel.
  /// First valid response wins immediately and closes losing HTTP sockets!
  static Future<String> _generateFast({
    required String apiKey,
    required List<Map<String, dynamic>> parts,
    required bool expectJson,
    double temperature = 0.15,
    int maxOutputTokens = 2048,
  }) async {
    final models = _getModelsToTry();
    final completer = Completer<String>();
    final activeClients = <http.Client>[];
    String? lastError;
    int launched = 0;
    int failed = 0;

    void closeAllClients() {
      for (final c in activeClients) {
        try {
          c.close();
        } catch (_) {}
      }
    }

    void launchModel(int index) {
      if (index >= models.length || completer.isCompleted) return;
      launched++;
      final modelName = models[index];
      final client = http.Client();
      activeClients.add(client);

      _callSingleModel(
        modelName: modelName,
        apiKey: apiKey,
        parts: parts,
        expectJson: expectJson,
        temperature: temperature,
        maxOutputTokens: maxOutputTokens,
        timeout: _perRequestTimeout,
        client: client,
      ).then((text) {
        if (!completer.isCompleted) {
          _cachedWorkingModel = modelName;
          completer.complete(text);
          closeAllClients();
        }
      }).catchError((Object e) {
        failed++;
        lastError = e.toString();

        // Fail fast on non-retryable API key error
        if (e is GeminiServiceException && e.code == 'INVALID_API_KEY') {
          if (!completer.isCompleted) {
            completer.completeError(e);
            closeAllClients();
          }
          return;
        }

        // Launch next backup immediately if primary failed before hedge timer
        if (!completer.isCompleted && launched < models.length) {
          launchModel(launched);
        } else if (!completer.isCompleted && failed >= models.length) {
          completer.completeError(
            GeminiServiceException(
              'Could not reach Gemini AI ($lastError). Please check your internet connection and retry.',
              code: 'NETWORK_OR_UNAVAILABLE',
            ),
          );
          closeAllClients();
        }
      });
    }

    // Launch fastest primary model right away
    launchModel(0);

    // If primary takes longer than 4.5s, hedge by racing backup #2 in parallel
    final hedgeTimer = Timer(_hedgeDelay, () {
      if (!completer.isCompleted && launched < models.length) {
        launchModel(launched);
      }
    });

    // Hard overall ceiling so no scan can EVER hang for minutes
    final deadlineTimer = Timer(_overallDeadline, () {
      if (!completer.isCompleted) {
        completer.completeError(
          GeminiServiceException(
            'Scan timed out after ${_overallDeadline.inSeconds}s. Please check your internet connection and tap scan again.',
            code: 'TIMEOUT',
          ),
        );
        closeAllClients();
      }
    });

    try {
      return await completer.future;
    } finally {
      hedgeTimer.cancel();
      deadlineTimer.cancel();
      closeAllClients();
    }
  }

  /// Helper to optimize image bytes + build inlineData JSON part
  static Future<Map<String, dynamic>> _imagePart(
    Uint8List rawBytes, {
    String mimeType = 'image/jpeg',
    int maxDimension = 960,
    int quality = 74,
  }) async {
    final optimized = await ImageOptimizerService.optimizeForVision(
      rawBytes,
      originalMimeType: mimeType,
      maxDimension: maxDimension,
      quality: quality,
    );
    return {
      'inlineData': {
        'mimeType': optimized.mimeType,
        'data': base64Encode(optimized.bytes),
      },
    };
  }

  /// Analyze the medicine image in seconds with automatic image optimization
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
    final imgPart = await _imagePart(
      imageBytes,
      mimeType: mimeType,
      maxDimension: 960,
      quality: 74,
    );

    final rawText = await _generateFast(
      apiKey: apiKey,
      expectJson: true,
      temperature: 0.1,
      maxOutputTokens: 1800,
      parts: [
        {
          'text':
              '$_systemInstruction\n\nAnalyze this medicine image quickly and accurately. Output strict concise JSON.$profileContext',
        },
        imgPart,
      ],
    );

    try {
      final rawDecoded = jsonDecode(_extractJson(rawText));
      if (rawDecoded is! Map<String, dynamic>) {
        throw const GeminiServiceException(
          'Unexpected data format returned from AI model. Please try again.',
          code: 'INVALID_JSON_STRUCTURE',
        );
      }
      final decoded =
          SinhalaTextSanitizer.sanitizeJson(rawDecoded) as Map<String, dynamic>;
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

  /// Analyze drug-to-drug interactions rapidly with compressed images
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

Format concisely in TWO sections (use ONLY pure Sinhala Unicode in section 1 — never mix Bengali/Hindi/Tamil/Malayalam characters):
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

    final imgParts = await Future.wait([
      _imagePart(bytesA, maxDimension: 860, quality: 72),
      _imagePart(bytesB, maxDimension: 860, quality: 72),
    ]);

    final raw = await _generateFast(
      apiKey: apiKey,
      expectJson: false,
      temperature: 0.12,
      maxOutputTokens: 1300,
      parts: [
        {'text': prompt},
        imgParts[0],
        imgParts[1],
      ],
    );
    return SinhalaTextSanitizer.clean(raw);
  }

  /// Dedicated Loose Pill / Capsule Identifier in ~4 seconds with auto image compression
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

    final frontPart = await _imagePart(
      frontImageBytes,
      mimeType: mimeType,
      maxDimension: 900,
      quality: 74,
    );
    final backPart = backImageBytes != null
        ? await _imagePart(
            backImageBytes,
            mimeType: mimeType,
            maxDimension: 900,
            quality: 74,
          )
        : null;

    final rawText = await _generateFast(
      apiKey: apiKey,
      expectJson: true,
      temperature: 0.1,
      maxOutputTokens: 1800,
      parts: [
        {'text': pillPrompt},
        frontPart,
        ?backPart,
      ],
    );

    try {
      final rawDecoded = jsonDecode(_extractJson(rawText));
      if (rawDecoded is! Map<String, dynamic>) {
        throw const GeminiServiceException(
          'Unexpected data format returned from AI model. Please try again.',
          code: 'INVALID_JSON_STRUCTURE',
        );
      }
      final decoded =
          SinhalaTextSanitizer.sanitizeJson(rawDecoded) as Map<String, dynamic>;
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

  /// Decipher handwritten doctor's prescriptions in ~3-6 seconds with full bilingual details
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

Examine Image 1 (handwritten prescription) and extract Doctor/Clinic, Date, Patient Name, and EVERY prescribed medicine with concise, complete Sinhala & English details (STRICT SINHALA RULE: use ONLY pure Sinhala Unicode U+0D80-U+0DFF in Sinhala fields — never mix Bengali, Hindi/Devanagari, Tamil, Malayalam, or archaic touching conjuncts):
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

    final rxPart = await _imagePart(
      imageBytes,
      maxDimension: 1152,
      quality: 76,
    );
    final pillPart = referencePillBytes != null
        ? await _imagePart(
            referencePillBytes,
            maxDimension: 800,
            quality: 72,
          )
        : null;

    final rawText = await _generateFast(
      apiKey: apiKey,
      expectJson: true,
      temperature: 0.15,
      maxOutputTokens: 2400,
      parts: [
        {'text': prescriptionPrompt},
        rxPart,
        ?pillPart,
      ],
    );

    try {
      final rawDecoded =
          jsonDecode(_extractJson(rawText)) as Map<String, dynamic>;
      final decoded =
          SinhalaTextSanitizer.sanitizeJson(rawDecoded) as Map<String, dynamic>;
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
4. STRICT SINHALA UNICODE RULE: Every field inside "sinhala" MUST use ONLY pure Sinhala Unicode (U+0D80-U+0DFF) plus standard ASCII/numbers/punctuation. NEVER output Bengali, Hindi/Devanagari, Tamil, Malayalam, or any other non-Sinhala script letters inside Sinhala words (e.g. write clean `ප්‍රලේපය`, `ඖෂධ`, `වෛද්‍ය`). Use canonical precomposed vowel signs (ේ, ො, ෝ, ෛ, ෞ) and avoid archaic touching conjuncts (බැඳි අකුරු).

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
      temperature: 0.1,
      maxOutputTokens: 2000,
      parts: [
        {'text': illnessPrompt},
      ],
    );

    try {
      final rawDecoded =
          jsonDecode(_extractJson(rawText)) as Map<String, dynamic>;
      final decoded =
          SinhalaTextSanitizer.sanitizeJson(rawDecoded) as Map<String, dynamic>;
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
