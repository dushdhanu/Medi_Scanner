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
  /// Prioritized list of active, verified Gemini vision models.
  /// gemini-3.7-flash and gemini-3.5-flash have been verified with HTTP 200 on this account.
  static const List<String> _candidateModels = [
    'gemini-3.7-flash',
    'gemini-3.5-flash',
    'gemini-3.6-flash',
    'gemini-3.8-flash',
    'gemini-flash-latest',
    'gemini-3-flash-preview',
    'gemini-2.5-pro',
  ];

  static String? _cachedWorkingModel = 'gemini-3.7-flash';

  static const String _systemInstruction = '''
You are an expert clinical pharmacist, pharmaceutical vision OCR specialist, and bilingual medical communicator.
Your task is to analyze images of physical medicines (tablets, capsules, blister strips, syrup bottles, ointment tubes, inhalers, or medicine boxes) and accurately extract and identify:
1. Brand name (Trade name)
2. Generic active ingredient(s) and chemical composition
3. Dosage strength (e.g., 500mg, 10mg/5ml, 2% w/w)
4. Package/formulation type
5. Manufacturer (if visible or inferable)
6. Primary clinical uses and approved medical indications
7. General safe usage instructions (e.g., with water, with/after meals, dosage intervals, not chewing capsules)
8. Known common side effects and adverse reactions
9. Essential precautions, contraindications, and special warnings (e.g., liver/kidney disease, pregnancy, lactation, pediatric cautions, allergy risks)
10. Proper storage conditions (temperature, light, moisture, keep out of reach of children)
11. Label readability notice: explicitly state if any critical portion (such as batch number, expiry date, strength, or warnings) is blurry, cut off, worn off, or unreadable.
12. Sri Lankan SPC / Rajya Osu Sala Generic Alternative: approved State Pharmaceuticals Corporation generic equivalent (e.g. for branded Augmentin -> Co-Amoxiclav SPC, for Panadol -> Paracetamol SPC) with estimated affordability benefits.
13. Critical Dietary & Beverage Contraindications: Specific food/drink warnings (e.g., Avoid Milk/Dairy with Tetracycline/Ciprofloxacin, Avoid Tea/Coffee within 2 hours of Iron supplements, Strict NO Alcohol with Metronidazole/sedatives, Take Before/With/After meals).

CRITICAL TRANSLATION REQUIREMENT:
You must provide complete and accurate data in TWO separate languages:
1. Sinhala (සිංහල): Use accurate, natural, professional Sri Lankan clinical Sinhala terminology (e.g., ඖෂධයේ නම, ක්‍රියාකාරී ද්‍රව්‍ය, භාවිතයන්, භාවිතය සඳහා උපදෙස්, අතුරු ආබාධ, පූර්වාරක්ෂාවන්, ගබඩා කිරීම, රාජ්‍ය ඔසු සල / SPC ලාභදායී ආදේශක, ආහාර සහ පාන වර්ග අවවාද).
2. English: Clear, professional clinical medical English.

OUTPUT FORMAT:
You MUST respond strictly with a valid JSON object matching the following structure without any extra commentary:
{
  "isMedicine": true,
  "confidenceRating": "High" | "Moderate" | "Low" | "Uncertain",
  "packageType": "Tablet/Capsule" | "Blister Pack" | "Syrup Bottle" | "Ointment Tube" | "Other",
  "identifiedManufacturer": "Manufacturer Name or Unknown",
  "expiryDate": "MM/YYYY (e.g. 10/2027 or null if not visible)",
  "batchNumber": "Batch or Lot number if visible, or null",
  "sinhala": {
    "brandName": "වෙළඳ නාමය (සිංහලෙන්)",
    "genericName": "ක්‍රියාකාරී රසායනික නාමය සහ මාත්‍රාව (සිංහලෙන්)",
    "dosageStrength": "මාත්‍රාව (උදා: 500mg, 10mg/5ml)",
    "clinicalUses": ["භාවිතය 1", "භාවිතය 2", "භාවිතය 3"],
    "usageInstructions": "භාවිතය සඳහා උපදෙස් විස්තරාත්මකව",
    "sideEffects": ["අතුරු ආබාධය 1", "අතුරු ආබාධය 2"],
    "precautions": ["පූර්වාරක්ෂාව 1", "පූර්වාරක්ෂාව 2"],
    "storageGuidelines": "ගබඩා කිරීමේ උපදෙස්",
    "unreadableNotice": "පැකට්ටුවේ හෝ ලේබලයේ අපැහැදිලි කොටස් පිළිබඳ සටහනක් (ඇත්නම්)",
    "spcGenericAlternative": "රාජ්‍ය ඔසු සල / SPC අනුමත ලාභදායී ආදේශක ඖෂධය",
    "dietaryWarnings": ["කිරි හෝ කිරි නිෂ්පාදන අවවාදය", "තේ/කෝපි අවවාදය", "මධ්‍යසාර අවවාදය"]
  },
  "english": {
    "brandName": "Brand Name",
    "genericName": "Generic active ingredient(s)",
    "dosageStrength": "Dosage Strength",
    "clinicalUses": ["Indication 1", "Indication 2", "Indication 3"],
    "usageInstructions": "Usage instructions and administration guidance",
    "sideEffects": ["Side effect 1", "Side effect 2"],
    "precautions": ["Precaution 1", "Precaution 2"],
    "storageGuidelines": "Storage guidelines",
    "unreadableNotice": "Notice regarding obscured or blurry text if any",
    "spcGenericAlternative": "Approved SPC / Rajya Osu Sala generic alternative",
    "dietaryWarnings": ["Dietary/drink contraindication 1", "Dietary/drink contraindication 2"]
  },
  "generalWarning": "Medical Disclaimer: This AI analysis is for informational identification assistance only. Always consult a licensed physician or pharmacist before consuming any medicine."
}

If the image is NOT a medicine, or is too blurry/dark to recognize anything, set "isMedicine": false, "confidenceRating": "Uncertain", and provide constructive guidance in both Sinhala and English requesting a clearer photo or a Doctor's Prescription.
STRICT LOOSE PILL SAFETY RULE: If the photo shows a loose, unmarked/plain tablet or capsule WITHOUT clearly legible printed/engraved imprint letters, numbers, or brand logos, DO NOT GUESS its identity with high confidence. Set "confidenceRating": "Uncertain" (or "Low"), state clearly in "unreadableNotice" (in both Sinhala and English) that unmarked loose pills cannot be safely confirmed from a photo alone, and ask the user to upload their Doctor's Prescription (වෛද්‍ය බෙහෙත් තුණ්ඩුව) or blister strip for safe verification.
''';

  /// Get prioritized list of models to try
  static List<String> _getModelsToTry() {
    if (_cachedWorkingModel != null) {
      return [
        _cachedWorkingModel!,
        ..._candidateModels.where((m) => m != _cachedWorkingModel),
      ];
    }
    return List<String>.from(_candidateModels);
  }

  /// Check whether an error message indicates an outdated, unavailable, or busy model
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
        msg.contains('404');
  }

  /// Analyze the medicine image using Gemini Multimodal Vision with automatic model fallback & busy retry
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

    final modelsToTry = _getModelsToTry();
    String? lastErrorMessage;

    int i = 0;
    while (i < modelsToTry.length) {
      final modelName = modelsToTry[i];
      i++;

      // Retry up to 3 times per model in case of temporary 503 High Demand spikes
      for (int attempt = 0; attempt < 3; attempt++) {
        try {
          final model = GenerativeModel(
            model: modelName,
            apiKey: apiKey,
            generationConfig: GenerationConfig(
              temperature: 0.15,
              responseMimeType: 'application/json',
            ),
          );

          final profileContext =
              AllergyGuardService.buildGeminiProfileContext(activeProfile);
          final promptText = TextPart(
            'Analyze this medicine image thoroughly. Read all printed, engraved, or embossed text, identify the brand, active ingredients, dosage, formulation, indications, usage, side effects, precautions, and storage in both Sinhala and English as specified.$profileContext Output pure JSON.',
          );

          final imagePart = DataPart(mimeType, imageBytes);

          final response = await model.generateContent([
            Content.text(_systemInstruction),
            Content.multi([promptText, imagePart]),
          ]);

          final rawText = response.text;
          if (rawText == null || rawText.trim().isEmpty) {
            throw const GeminiServiceException(
              'Gemini Vision returned an empty response. Please capture a clearer picture in better lighting.',
              code: 'EMPTY_RESPONSE',
            );
          }

          final cleanedJsonString = _extractJson(rawText);
          final dynamic decoded = jsonDecode(cleanedJsonString);

          if (decoded is! Map<String, dynamic>) {
            throw const GeminiServiceException(
              'Unexpected data format returned from AI model. Please try again.',
              code: 'INVALID_JSON_STRUCTURE',
            );
          }

          // Cache working model for future calls
          _cachedWorkingModel = modelName;

          return MedicineAnalysisResult.fromJson(
            decoded,
            imagePath: localImagePath,
          ).copyWith(
            profileId: activeProfile?.id ?? 'self',
          );
        } on GenerativeAIException catch (e) {
          final msg = e.message.toLowerCase();

          // If Google returns 503 / High Demand / Busy, wait briefly and retry
          if (msg.contains('503') || msg.contains('high demand') || msg.contains('unavailable') || msg.contains('overloaded')) {
            if (attempt < 2) {
              await Future.delayed(Duration(milliseconds: 1500 * (attempt + 1)));
              continue; // retry current model
            }
          }

          // If model retired, no longer available, or still busy after retries, try next candidate model
          if (_isModelUnavailableOrBusy(msg)) {
            lastErrorMessage = e.message;

            // If Google recommends a specific model in the error message, add it to the front
            final matches = RegExp(r'models/([a-zA-Z0-9._-]+)').allMatches(e.message);
            for (final m in matches) {
              final suggested = m.group(1);
              if (suggested != null && !modelsToTry.contains(suggested)) {
                modelsToTry.insert(i, suggested);
              }
            }
            break; // break retry loop to try next model in candidate list
          }

          if (msg.contains('api_key') || msg.contains('unauthorized') || msg.contains('invalid api key')) {
            throw const GeminiServiceException(
              'The configured Gemini API key in .env is invalid or unauthorized.',
              code: 'INVALID_API_KEY',
            );
          } else if (msg.contains('quota') || msg.contains('resource_exhausted') || msg.contains('rate limit')) {
            throw const GeminiServiceException(
              'Gemini free tier quota exceeded or rate limit reached. Please wait a minute and retry.',
              code: 'QUOTA_EXCEEDED',
            );
          } else {
            throw GeminiServiceException(
              'Gemini Vision error: ${e.message}',
              code: 'GEMINI_ERROR',
            );
          }
        } on FormatException catch (e) {
          throw GeminiServiceException(
            'Failed to parse medical insight data: ${e.message}. Please try scanning again with better focus.',
            code: 'PARSE_ERROR',
          );
        } catch (e) {
          if (e is GeminiServiceException) rethrow;
          final errorStr = e.toString().toLowerCase();
          if (_isModelUnavailableOrBusy(errorStr)) {
            lastErrorMessage = e.toString();
            break; // try next candidate model
          }
          throw GeminiServiceException(
            'Failed to connect to Gemini Vision: $e. Please check your internet connection and try again.',
            code: 'NETWORK_OR_UNKNOWN',
          );
        }
      }
    }

    throw GeminiServiceException(
      'Could not access Gemini model: $lastErrorMessage. Please ensure your Google AI Studio API key has Gemini API enabled.',
      code: 'MODEL_UNAVAILABLE',
    );
  }

  /// Analyze drug-to-drug interactions using multimodal vision with model fallback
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
Analyze these two medicine images (Medicine 1 and Medicine 2).
Identify the active ingredients of both.
Determine whether there is any known Drug-to-Drug Interaction (DDI), contraindication, or danger if a patient consumes both concurrently.

Format your answer clearly in TWO sections:
1. සිංහලෙන් (Sinhala):
- ඖෂධ 1 සහ ඖෂධ 2 හි ක්‍රියාකාරී රසායනික ද්‍රව්‍ය
- අන්තර්ක්‍රියා අවදානම් මට්ටම: [ආරක්ෂිතයි / ප්‍රවේශම් වන්න / ඉතා අනතුරුදායකයි]
- විස්තරාත්මක වෛද්‍ය පැහැදිලි කිරීම
- නිර්දේශිත ක්‍රියාමාර්ග

2. In English:
- Identified compounds
- Interaction Risk Level: [Safe / Moderate Caution / Severe Danger]
- Clinical mechanism of interaction
- Pharmacist recommendations

Finish with a clear medical disclaimer.
''';

    final modelsToTry = _getModelsToTry();
    String? lastError;

    int i = 0;
    while (i < modelsToTry.length) {
      final modelName = modelsToTry[i];
      i++;

      for (int attempt = 0; attempt < 3; attempt++) {
        try {
          final model = GenerativeModel(
            model: modelName,
            apiKey: apiKey,
          );

          final response = await model.generateContent([
            Content.text(prompt),
            Content.multi([
              DataPart('image/jpeg', bytesA),
              DataPart('image/jpeg', bytesB),
            ]),
          ]);

          final text = response.text;
          if (text != null && text.trim().isNotEmpty) {
            _cachedWorkingModel = modelName;
            return text;
          }
        } on GenerativeAIException catch (e) {
          final msg = e.message.toLowerCase();
          if (msg.contains('503') || msg.contains('high demand') || msg.contains('unavailable')) {
            if (attempt < 2) {
              await Future.delayed(Duration(milliseconds: 1500 * (attempt + 1)));
              continue;
            }
          }
          if (_isModelUnavailableOrBusy(msg)) {
            lastError = e.message;

            final matches = RegExp(r'models/([a-zA-Z0-9._-]+)').allMatches(e.message);
            for (final m in matches) {
              final suggested = m.group(1);
              if (suggested != null && !modelsToTry.contains(suggested)) {
                modelsToTry.insert(i, suggested);
              }
            }
            break;
          }
          rethrow;
        } catch (e) {
          final msg = e.toString().toLowerCase();
          if (_isModelUnavailableOrBusy(msg)) {
            lastError = e.toString();
            break;
          }
          rethrow;
        }
      }
    }

    throw GeminiServiceException(
      'Could not connect to Gemini model for interaction check: $lastError',
      code: 'MODEL_UNAVAILABLE',
    );
  }

  /// Dedicated Loose Pill / Capsule Identifier using Gemini Vision + optional visual clues
  /// Strictly refuses to over-claim unmarked plain pills and requests a Doctor's Prescription when unsure.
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
      clueLines.add('- User-reported Imprint Code: "${imprintHint.trim()}"');
    }
    if (shapeHint != null && shapeHint.trim().isNotEmpty) {
      clueLines.add('- User-reported Shape: ${shapeHint.trim()}');
    }
    if (colorHint != null && colorHint.trim().isNotEmpty) {
      clueLines.add('- User-reported Color: ${colorHint.trim()}');
    }
    if (scoreLineHint != null && scoreLineHint.trim().isNotEmpty) {
      clueLines.add('- User-reported Score Line: ${scoreLineHint.trim()}');
    }

    final cluesText = clueLines.isEmpty
        ? 'No manual clues entered; inspect the photograph(s) carefully.'
        : 'USER VISUAL CLUES:\n${clueLines.join('\n')}';

    final profileContext =
        AllergyGuardService.buildGeminiProfileContext(activeProfile);

    final pillPrompt = '''
$_systemInstruction

SPECIALIZED TASK: LOOSE PILL / TABLET / CAPSULE IDENTIFICATION
You are inspecting close-up image(s) of a loose pill, tablet, or capsule (front side${backImageBytes != null ? ' and back side' : ''}).
$cluesText
$profileContext

CLINICAL SAFETY RULES FOR LOOSE PILLS (MUST FOLLOW):
1. Examine any stamped/engraved/printed imprint letters, numbers, logos, capsule color combinations, score line, and shape.
2. ONLY assign "confidenceRating": "High" or "Moderate" when the imprint code/logo/capsule marking is clearly visible and reliably matches a known medicine.
3. If the pill is PLAIN / UNMARKED (no readable letters, numbers, or distinctive imprint), blurry, or visually ambiguous across multiple drugs:
   - You MUST set "confidenceRating": "Uncertain" (or "Low").
   - NEVER claim certainty!
   - In "sinhala.brandName" write "තහවුරු නොකළ පෙත්ත (Unverified Pill)" and in "english.brandName" write "Unverified Loose Pill (Confirmation Needed)".
   - In "sinhala.unreadableNotice" explicitly warn: "මෙම පෙත්තේ පැහැදිලි අකුරු හෝ අංක සලකුණක් හඳුනාගත නොහැක. සලකුණක් නැති තනි පෙති ඡායාරූපයකින් පමණක් 100% තහවුරු කිරීම අනතුරුදායකයි. කරුණාකර මෙයට අදාළ වෛද්‍ය බෙහෙත් තුණ්ඩුව (Prescription) ස්කෑන් කරන්න හෝ ෆාමසියකින් විමසන්න."
   - In "english.unreadableNotice" explain clearly why it could not be safely confirmed and ask the user to upload their Doctor's Prescription.
   - In "clinicalUses" explain that confirmation via prescription or blister pack is required before taking.
4. When clearly identified, provide ALL comprehensive details in Sinhala and English: Brand, Generic, Strength, Clinical Uses (මොකටද මේක ගන්නේ), Detailed Usage Instructions, Side Effects, Precautions, Dietary Warnings, Storage, and SPC / Rajya Osu Sala alternative.
5. Set "packageType": "Loose Tablet/Capsule".

Output STRICT valid JSON only.
''';

    final modelsToTry = _getModelsToTry();
    String? lastErrorMessage;

    int i = 0;
    while (i < modelsToTry.length) {
      final modelName = modelsToTry[i];
      i++;

      for (int attempt = 0; attempt < 3; attempt++) {
        try {
          final model = GenerativeModel(
            model: modelName,
            apiKey: apiKey,
            generationConfig: GenerationConfig(
              temperature: 0.1,
              responseMimeType: 'application/json',
            ),
          );

          final parts = <Part>[
            TextPart(pillPrompt),
            DataPart(mimeType, frontImageBytes),
            if (backImageBytes != null) DataPart(mimeType, backImageBytes),
          ];

          final response = await model.generateContent([Content.multi(parts)]);
          final rawText = response.text;
          if (rawText == null || rawText.trim().isEmpty) {
            throw const GeminiServiceException(
              'Gemini Vision returned an empty response. Please take a closer, brighter photo of the pill.',
              code: 'EMPTY_RESPONSE',
            );
          }

          final cleanedJson = _extractJson(rawText);
          final decoded = jsonDecode(cleanedJson);
          if (decoded is! Map<String, dynamic>) {
            throw const GeminiServiceException(
              'Unexpected data format returned from AI model. Please try again.',
              code: 'INVALID_JSON_STRUCTURE',
            );
          }

          _cachedWorkingModel = modelName;
          return MedicineAnalysisResult.fromJson(
            decoded,
            imagePath: localImagePath,
          ).copyWith(
            profileId: activeProfile?.id ?? 'self',
          );
        } on GenerativeAIException catch (e) {
          final msg = e.message.toLowerCase();
          if (msg.contains('503') ||
              msg.contains('high demand') ||
              msg.contains('unavailable') ||
              msg.contains('overloaded')) {
            if (attempt < 2) {
              await Future.delayed(Duration(milliseconds: 1500 * (attempt + 1)));
              continue;
            }
          }
          if (_isModelUnavailableOrBusy(msg)) {
            lastErrorMessage = e.message;
            break;
          }
          rethrow;
        } catch (e) {
          if (e is GeminiServiceException) rethrow;
          final errorStr = e.toString().toLowerCase();
          if (_isModelUnavailableOrBusy(errorStr)) {
            lastErrorMessage = e.toString();
            break;
          }
          throw GeminiServiceException(
            'Failed to identify loose pill: $e',
            code: 'PILL_ID_ERROR',
          );
        }
      }
    }

    throw GeminiServiceException(
      'Could not access Gemini model for loose pill identification: $lastErrorMessage',
      code: 'MODEL_UNAVAILABLE',
    );
  }

  /// Decipher and analyze handwritten doctor's prescriptions using Gemini Multimodal OCR.
  /// Optionally accepts an unsure pill photo to cross-match the pill against prescribed items.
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
The user also provided a SECOND image showing an UNVERIFIED LOOSE PILL that could not be confirmed alone${referencePillHint != null && referencePillHint.isNotEmpty ? ' (Notes: $referencePillHint)' : ''}.
Compare the visual appearance (color, shape, size, imprint) of that loose pill against EVERY medicine listed on the prescription.
- If one prescribed medicine strongly matches the pill's typical physical appearance, set "isMatchedToScannedPill": true on that item and explain the match clearly in "pillMatchSummaryEn" and "pillMatchSummarySi".
- If still ambiguous, explain which candidate(s) on the prescription it might be and advise confirming with the dispensing pharmacist.
'''
        : '';

    final prescriptionPrompt = '''
You are a senior Sri Lankan clinical pharmacist and medical OCR handwriting recognition expert specializing in deciphering doctors' cursive handwritten prescriptions, clinical notations, and Latin medical abbreviations.
$profileContext
$pillCrossCheckBlock

Carefully examine the handwritten prescription image (Image 1).
Identify:
1. Doctor or Hospital/Clinic Name and Date (if visible).
2. Patient Name (if visible).
3. The list of ALL prescribed medicines line-by-line with COMPLETE bilingual clinical details.

For EACH medication line, extract ALL of the following:
- "drugName": Brand or generic medicine name (e.g. "Amoxicillin", "Paracetamol", "Omeprazole", "Metformin").
- "genericName": Active chemical compound name.
- "dosageStrength": Strength / formulation (e.g. "500mg tab", "250mg/5ml syrup", "20mg cap").
- "frequencyCode": Medical abbreviation used on the script:
  - "o.d." or "mane" = Once daily (morning)
  - "nocte" = Once daily at bedtime
  - "b.d." or "b.i.d." = Twice daily (every 12 hours)
  - "t.d.s." or "t.i.d." = Thrice daily (every 8 hours)
  - "q.d.s." or "q.i.d." = Four times daily (every 6 hours)
  - "p.r.n." = As needed / when necessary
  - "stat" = Immediately
- "instructionsEn": Clear English dosage instruction (e.g. "Take 1 tablet twice daily after meals").
- "instructionsSi": Fluent, natural Sinhala dosage instruction (e.g. "කෑමට පසු දිනකට දෙවරක් පෙති 1 බැගින් ගන්න").
- "mealTiming": One of: "Before meals", "After meals", "With meals", "Unspecified".
- "mealTimingSi": One of: "කෑමට පෙර", "කෑමට පසු", "ආහාර සමඟ", "සඳහන්ව නැත".
- "duration": Duration of treatment in English (e.g. "5 days", "1 week", "1 month"). Note: "x 5/7" means 5 days, "x 2/52" means 2 weeks, "x 1/12" means 1 month.
- "durationSi": Treatment duration in Sinhala (e.g. "දින 5ක්", "සති 2ක්", "මාස 1ක්").
- "clinicalUsesEn": Array of 2-3 clear reasons what this medicine is taken for (English).
- "clinicalUsesSi": Array of 2-3 clear reasons in natural Sinhala explaining මොකටද මේක ගන්නේ (e.g. "බැක්ටීරියා ආසාදන සුව කිරීමට").
- "sideEffectsEn": Array of 2-3 common side effects in English.
- "sideEffectsSi": Array of 2-3 common side effects in natural Sinhala.
- "specialPrecautions": Key safety warning in English (e.g. "Complete full antibiotic course", "May cause drowsiness").
- "specialPrecautionsSi": Same safety warning in natural Sinhala (e.g. "ප්‍රතිජීවක මාත්‍රාව සම්පූර්ණ දින ගණනම ගන්න", "නිදිමත ඇති විය හැක").
- "foodAdviceEn": Specific food/drink advice in English (e.g. "Take with plenty of water; avoid alcohol").
- "foodAdviceSi": Specific food/drink advice in natural Sinhala (e.g. "වතුර වැඩිපුර බොන්න; මධ්‍යසාර වළකින්න").
- "pillAppearanceEn": Typical physical appearance of this tablet/capsule/syrup in Sri Lanka so the patient can recognize it (e.g. "White round scored tablet", "Yellow-red capsule").
- "pillAppearanceSi": Typical physical appearance in Sinhala (e.g. "සුදු පැහැති රවුම් පෙත්ත", "කහ-රතු කරල").
- "spcAlternative": Approved Sri Lankan SPC / Rajya Osu Sala affordable generic equivalent (if applicable).
- "isMatchedToScannedPill": boolean (true ONLY if Image 2 pill was provided and matches this prescribed medicine).

Return STRICT VALID JSON ONLY (no markdown formatting, no commentary):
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
  "clinicalNotesEn": "Overall clinical guidance summary for this prescription",
  "clinicalNotesSi": "මෙම බෙහෙත් තුණ්ඩුව පිළිබඳ සමස්ත වෛද්‍ය උපදෙස් සාරාංශය",
  "pillMatchSummaryEn": string or null,
  "pillMatchSummarySi": string or null,
  "generalWarning": "Handwritten prescriptions must be formally checked and dispensed by a licensed registered pharmacist."
}
''';

    final modelsToTry = _getModelsToTry();
    String? lastErrorMessage;

    int i = 0;
    while (i < modelsToTry.length) {
      final modelName = modelsToTry[i];
      i++;

      for (int attempt = 0; attempt < 3; attempt++) {
        try {
          final model = GenerativeModel(
            model: modelName,
            apiKey: apiKey,
            generationConfig: GenerationConfig(
              temperature: 0.15,
              responseMimeType: 'application/json',
            ),
          );

          final parts = <Part>[
            TextPart(prescriptionPrompt),
            DataPart('image/jpeg', imageBytes),
            if (referencePillBytes != null)
              DataPart('image/jpeg', referencePillBytes),
          ];

          final response = await model.generateContent([Content.multi(parts)]);

          final rawText = response.text;
          if (rawText == null || rawText.trim().isEmpty) {
            throw const GeminiServiceException(
              'Received an empty response from Gemini Vision. Please try a clearer prescription photo.',
              code: 'EMPTY_RESPONSE',
            );
          }

          final cleanedJson = _extractJson(rawText);
          final Map<String, dynamic> decoded =
              jsonDecode(cleanedJson) as Map<String, dynamic>;
          _cachedWorkingModel = modelName;
          return PrescriptionAnalysisResult.fromJson(
            decoded,
            imagePath: imagePath,
          );
        } on GenerativeAIException catch (e) {
          final msg = e.message.toLowerCase();
          if (msg.contains('503') ||
              msg.contains('high demand') ||
              msg.contains('unavailable')) {
            if (attempt < 2) {
              await Future.delayed(Duration(milliseconds: 1500 * (attempt + 1)));
              continue;
            }
          }
          if (_isModelUnavailableOrBusy(msg)) {
            lastErrorMessage = e.message;
            break;
          }
          rethrow;
        } catch (e) {
          if (e is GeminiServiceException) rethrow;
          final errorStr = e.toString().toLowerCase();
          if (_isModelUnavailableOrBusy(errorStr)) {
            lastErrorMessage = e.toString();
            break;
          }
          throw GeminiServiceException(
            'Failed to decipher prescription: $e',
            code: 'PRESCRIPTION_PARSE_ERROR',
          );
        }
      }
    }

    throw GeminiServiceException(
      'Could not access Gemini model for prescription deciphering: $lastErrorMessage',
      code: 'MODEL_UNAVAILABLE',
    );
  }

  /// Provide comprehensive illness information, authentic immediate-relief measures,
  /// and genuine Sri Lankan traditional Sinhala / Ayurvedic remedies (හෙළ වෙදකම)
  /// in both Sinhala and English. Accepts Sinhala, Singlish, or English queries.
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
You are a senior Sri Lankan medical doctor AND certified Ayurvedic / Hela Wedakama (සිංහල වෙදකම) specialist with deep knowledge of authentic Sri Lankan herbal medicine, evidence-based immediate symptom relief, and clinical patient safety.

USER QUERY (may be in Sinhala, Singlish/romanized Sinhala, or English):
"$query"
$profileContext

YOUR MISSION:
1. Understand the exact illness, disease, or symptom the user is asking about (even if written in Singlish like "hisaradaya", "gastritis", "dath kakkuma", "kassa", "bade amaruwa", "una", "handi kakkuma", "papuwe kakkuma").
2. SAFETY TRIAGE FIRST:
   - If this condition is a medical emergency or potentially life-threatening (e.g. chest pain / heart attack, stroke, severe breathing difficulty, dengue warning signs, snake bite, poisoning, severe allergic reaction, unconsciousness, severe bleeding, high fever in an infant):
     - Set "isEmergencyCondition": true, "severityLevel": "Urgent".
     - Provide an urgent bilingual warning in "emergencyAlertSi" and "emergencyAlertEn" telling the user to call 1990 Suwa Seriya or go to the nearest hospital immediately, and keep instantReliefRemedies strictly to safe first-aid while awaiting emergency help.
   - Otherwise set "isEmergencyCondition": false and "severityLevel": "Mild" or "Moderate".
3. PROVIDE ONLY AUTHENTIC, GENUINE, TIME-TESTED REMEDIES — NEVER invent fake herbs or dangerous/unproven claims:
   - "instantReliefRemedies" (2 to 4 items): Genuine, practical immediate-relief remedies & safe supportive measures that give real relief right now (e.g., warm salt-water gargle for sore throat, steam inhalation with coriander/eucalyptus, clove oil dab for toothache, warm compress or cold pack, ORS / Thambili for dehydration, ginger-coriander warm drink, safe general OTC guidance like Paracetamol for mild fever/pain with proper doctor/pharmacist caution — NEVER prescribe prescription-only antibiotics or steroids!).
   - "sinhalaRemedies" (2 to 4 items): Authentic Sri Lankan traditional Sinhala / Ayurvedic remedies (හෙළ වෙදකම) genuinely used in Sri Lanka for this condition (such as Koththamalli + Inguru, Paspanguwa, Veniwelgata, Komarika / Aloe vera, Karabu nati / Clove, Kaha + Mee pani, Thippili, Polpala, Ranawara, Beli mal, Rasakinda, Nelli, Sudulunu, Ginger-coriander decoctions, herbal compresses / Thewili, traditional balms/oils where genuinely relevant).
     - For each remedy include exact "name", "ingredients" list, clear step-by-step "preparationAndUsage", and honest "caution" (e.g. avoid honey for children under 1 year, caution for pregnancy/diabetes/gastritis/blood thinners).
4. Include "helpfulFoods" (පථ්‍ය ආහාර), "foodsToAvoid" (අපථ්‍ය ආහාර), "commonCauses", "keySymptoms", and clear "whenToSeeDoctor" red flags.
5. If active patient profile allergies/conditions were provided above, include a specific "profileSafetyNote" tailored to that family member.
6. Provide natural, fluent, respectful Sri Lankan Sinhala in "sinhala" and clear clinical English in "english".

Return STRICT VALID JSON ONLY matching this schema:
{
  "isEmergencyCondition": false,
  "emergencyAlertSi": string or null,
  "emergencyAlertEn": string or null,
  "severityLevel": "Mild" | "Moderate" | "Urgent",
  "sinhala": {
    "illnessName": "රෝගයේ නම (සිංහලෙන්)",
    "overview": "රෝගය පිළිබඳ පැහැදිලි හැඳින්වීමක්",
    "commonCauses": ["හේතුව 1", "හේතුව 2", "හේතුව 3"],
    "keySymptoms": ["රෝග ලක්ෂණය 1", "රෝග ලක්ෂණය 2", "රෝග ලක්ෂණය 3"],
    "instantReliefRemedies": [
      {
        "title": "එවෙලෙට සහනයක් ලැබෙන ප්‍රතිකාරය",
        "method": "නිවැරදිව කරන ආකාරය පියවරෙන් පියවර",
        "howItHelps": "මෙයින් එවෙලෙට සහනය ලැබෙන ආකාරය"
      }
    ],
    "sinhalaRemedies": [
      {
        "name": "පාරම්පරික සිංහල බෙහෙතේ නම",
        "ingredients": ["ද්‍රව්‍ය 1", "ද්‍රව්‍ය 2"],
        "preparationAndUsage": "සාදන ආකාරය සහ භාවිත කරන මාත්‍රාව/වේලාව",
        "caution": "සැලකිලිමත් විය යුතු අය (ගර්භණී, කුඩා දරුවන්, දියවැඩියාව ආදිය)"
      }
    ],
    "helpfulFoods": ["ගුණදායක ආහාර 1", "ගුණදායක ආහාර 2"],
    "foodsToAvoid": ["වළකින්න ඕනේ ආහාර 1", "වළකින්න ඕනේ ආහාර 2"],
    "whenToSeeDoctor": ["වහාම වෛද්‍යවරයෙකු හමුවිය යුතු ලක්ෂණ 1", "ලක්ෂණ 2"],
    "profileSafetyNote": string or null
  },
  "english": {
    "illnessName": "Illness / Condition Name",
    "overview": "Clear overview of the condition",
    "commonCauses": ["Cause 1", "Cause 2"],
    "keySymptoms": ["Symptom 1", "Symptom 2"],
    "instantReliefRemedies": [
      {
        "title": "Authentic immediate relief method",
        "method": "Exact practical step-by-step instructions",
        "howItHelps": "How it provides quick relief"
      }
    ],
    "sinhalaRemedies": [
      {
        "name": "Authentic Sri Lankan Sinhala / Ayurvedic remedy name",
        "ingredients": ["Ingredient 1", "Ingredient 2"],
        "preparationAndUsage": "How to prepare and use safely",
        "caution": "Who should avoid or consult a doctor first"
      }
    ],
    "helpfulFoods": ["Helpful food 1", "Helpful food 2"],
    "foodsToAvoid": ["Food to avoid 1", "Food to avoid 2"],
    "whenToSeeDoctor": ["Warning sign 1", "Warning sign 2"],
    "profileSafetyNote": string or null
  },
  "medicalDisclaimer": "මෙම තොරතුරු සාමාන්‍ය සෞඛ්‍ය අවබෝධය සහ ප්‍රථමාධාර සහාය සඳහා පමණි. රෝග ලක්ෂණ පවතී නම් හෝ උත්සන්න වේ නම් සුදුසුකම් ලත් වෛද්‍යවරයෙකු හමුවන්න."
}
''';

    final modelsToTry = _getModelsToTry();
    String? lastErrorMessage;

    int i = 0;
    while (i < modelsToTry.length) {
      final modelName = modelsToTry[i];
      i++;

      for (int attempt = 0; attempt < 3; attempt++) {
        try {
          final model = GenerativeModel(
            model: modelName,
            apiKey: apiKey,
            generationConfig: GenerationConfig(
              temperature: 0.2,
              responseMimeType: 'application/json',
            ),
          );

          final response = await model.generateContent([
            Content.text(illnessPrompt),
          ]);

          final rawText = response.text;
          if (rawText == null || rawText.trim().isEmpty) {
            throw const GeminiServiceException(
              'Received an empty response. Please try searching again.',
              code: 'EMPTY_RESPONSE',
            );
          }

          final cleanedJson = _extractJson(rawText);
          final decoded = jsonDecode(cleanedJson);
          if (decoded is! Map<String, dynamic>) {
            throw const GeminiServiceException(
              'Unexpected response format from AI. Please try again.',
              code: 'INVALID_JSON_STRUCTURE',
            );
          }

          _cachedWorkingModel = modelName;
          return IllnessRemedyResult.fromJson(
            decoded,
            queryOverride: query.trim(),
          );
        } on GenerativeAIException catch (e) {
          final msg = e.message.toLowerCase();
          if (msg.contains('503') ||
              msg.contains('high demand') ||
              msg.contains('unavailable') ||
              msg.contains('overloaded')) {
            if (attempt < 2) {
              await Future.delayed(Duration(milliseconds: 1500 * (attempt + 1)));
              continue;
            }
          }
          if (_isModelUnavailableOrBusy(msg)) {
            lastErrorMessage = e.message;
            break;
          }
          rethrow;
        } catch (e) {
          if (e is GeminiServiceException) rethrow;
          final errorStr = e.toString().toLowerCase();
          if (_isModelUnavailableOrBusy(errorStr)) {
            lastErrorMessage = e.toString();
            break;
          }
          throw GeminiServiceException(
            'Could not load illness & Sinhala remedy guide: $e',
            code: 'ILLNESS_GUIDE_ERROR',
          );
        }
      }
    }

    throw GeminiServiceException(
      'Could not connect to Gemini AI for illness guide: $lastErrorMessage',
      code: 'MODEL_UNAVAILABLE',
    );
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
