import 'dart:convert';
import '../services/sinhala_text_sanitizer.dart';

/// Represents an authentic quick-relief step / immediate remedy
class QuickReliefItem {
  final String title;
  final String method;
  final String howItHelps;

  const QuickReliefItem({
    required this.title,
    required this.method,
    required this.howItHelps,
  });

  factory QuickReliefItem.fromJson(
    Map<String, dynamic> json, {
    bool expectSinhala = false,
  }) {
    return QuickReliefItem(
      title: SinhalaTextSanitizer.clean(
        json['title']?.toString() ?? '',
        expectSinhala: expectSinhala,
      ),
      method: SinhalaTextSanitizer.clean(
        json['method']?.toString() ?? '',
        expectSinhala: expectSinhala,
      ),
      howItHelps: SinhalaTextSanitizer.clean(
        json['howItHelps']?.toString() ?? '',
        expectSinhala: expectSinhala,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'method': method,
        'howItHelps': howItHelps,
      };
}

/// Represents an authentic traditional Sri Lankan Sinhala / Ayurvedic remedy (හෙළ වෙදකම)
class SinhalaRemedyItem {
  final String name;
  final List<String> ingredients;
  final String preparationAndUsage;
  final String? caution;

  const SinhalaRemedyItem({
    required this.name,
    required this.ingredients,
    required this.preparationAndUsage,
    this.caution,
  });

  static List<String> _parseList(dynamic raw, {bool expectSinhala = false}) {
    if (raw is List) {
      return raw
          .map((e) => SinhalaTextSanitizer.clean(
                e.toString().trim(),
                expectSinhala: expectSinhala,
              ))
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return [
        SinhalaTextSanitizer.clean(raw.trim(), expectSinhala: expectSinhala)
      ];
    }
    return const [];
  }

  factory SinhalaRemedyItem.fromJson(
    Map<String, dynamic> json, {
    bool expectSinhala = false,
  }) {
    return SinhalaRemedyItem(
      name: SinhalaTextSanitizer.clean(
        json['name']?.toString() ?? '',
        expectSinhala: expectSinhala,
      ),
      ingredients:
          _parseList(json['ingredients'], expectSinhala: expectSinhala),
      preparationAndUsage: SinhalaTextSanitizer.clean(
        json['preparationAndUsage']?.toString() ?? '',
        expectSinhala: expectSinhala,
      ),
      caution: SinhalaTextSanitizer.cleanNullable(
        json['caution']?.toString(),
        expectSinhala: expectSinhala,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'ingredients': ingredients,
        'preparationAndUsage': preparationAndUsage,
        'caution': caution,
      };
}

/// Language-specific clinical & Sinhala traditional remedy guide
class IllnessLanguageGuide {
  final String illnessName;
  final String overview;
  final List<String> commonCauses;
  final List<String> keySymptoms;
  final List<QuickReliefItem> instantReliefRemedies;
  final List<SinhalaRemedyItem> sinhalaRemedies;
  final List<String> helpfulFoods;
  final List<String> foodsToAvoid;
  final List<String> whenToSeeDoctor;
  final String? profileSafetyNote;

  const IllnessLanguageGuide({
    required this.illnessName,
    required this.overview,
    required this.commonCauses,
    required this.keySymptoms,
    required this.instantReliefRemedies,
    required this.sinhalaRemedies,
    required this.helpfulFoods,
    required this.foodsToAvoid,
    required this.whenToSeeDoctor,
    this.profileSafetyNote,
  });

  static List<String> _parseStrings(dynamic raw, {bool expectSinhala = false}) {
    if (raw is List) {
      return raw
          .map((e) => SinhalaTextSanitizer.clean(
                e.toString().trim(),
                expectSinhala: expectSinhala,
              ))
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return [
        SinhalaTextSanitizer.clean(raw.trim(), expectSinhala: expectSinhala)
      ];
    }
    return const [];
  }

  static List<QuickReliefItem> _parseQuickRelief(
    dynamic raw, {
    bool expectSinhala = false,
  }) {
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map((e) =>
              QuickReliefItem.fromJson(e, expectSinhala: expectSinhala))
          .where((e) => e.title.isNotEmpty)
          .toList();
    }
    return const [];
  }

  static List<SinhalaRemedyItem> _parseSinhalaRemedies(
    dynamic raw, {
    bool expectSinhala = false,
  }) {
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map((e) =>
              SinhalaRemedyItem.fromJson(e, expectSinhala: expectSinhala))
          .where((e) => e.name.isNotEmpty)
          .toList();
    }
    return const [];
  }

  factory IllnessLanguageGuide.fromJson(
    Map<String, dynamic> json, {
    bool expectSinhala = false,
  }) {
    return IllnessLanguageGuide(
      illnessName: SinhalaTextSanitizer.clean(
        json['illnessName']?.toString() ?? 'Health Condition',
        expectSinhala: expectSinhala,
      ),
      overview: SinhalaTextSanitizer.clean(
        json['overview']?.toString() ?? '',
        expectSinhala: expectSinhala,
      ),
      commonCauses:
          _parseStrings(json['commonCauses'], expectSinhala: expectSinhala),
      keySymptoms:
          _parseStrings(json['keySymptoms'], expectSinhala: expectSinhala),
      instantReliefRemedies: _parseQuickRelief(
        json['instantReliefRemedies'],
        expectSinhala: expectSinhala,
      ),
      sinhalaRemedies: _parseSinhalaRemedies(
        json['sinhalaRemedies'],
        expectSinhala: expectSinhala,
      ),
      helpfulFoods:
          _parseStrings(json['helpfulFoods'], expectSinhala: expectSinhala),
      foodsToAvoid:
          _parseStrings(json['foodsToAvoid'], expectSinhala: expectSinhala),
      whenToSeeDoctor:
          _parseStrings(json['whenToSeeDoctor'], expectSinhala: expectSinhala),
      profileSafetyNote: SinhalaTextSanitizer.cleanNullable(
        json['profileSafetyNote']?.toString(),
        expectSinhala: expectSinhala,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'illnessName': illnessName,
        'overview': overview,
        'commonCauses': commonCauses,
        'keySymptoms': keySymptoms,
        'instantReliefRemedies':
            instantReliefRemedies.map((e) => e.toJson()).toList(),
        'sinhalaRemedies': sinhalaRemedies.map((e) => e.toJson()).toList(),
        'helpfulFoods': helpfulFoods,
        'foodsToAvoid': foodsToAvoid,
        'whenToSeeDoctor': whenToSeeDoctor,
        'profileSafetyNote': profileSafetyNote,
      };
}

/// Complete bilingual Illness Guide + Authentic Instant Relief + Traditional Sinhala Remedies result
class IllnessRemedyResult {
  final String id;
  final String query;
  final DateTime timestamp;
  final bool isEmergencyCondition;
  final String? emergencyAlertSi;
  final String? emergencyAlertEn;
  final String severityLevel; // 'Mild', 'Moderate', 'Urgent'
  final IllnessLanguageGuide sinhala;
  final IllnessLanguageGuide english;
  final String medicalDisclaimer;

  const IllnessRemedyResult({
    required this.id,
    required this.query,
    required this.timestamp,
    required this.isEmergencyCondition,
    this.emergencyAlertSi,
    this.emergencyAlertEn,
    required this.severityLevel,
    required this.sinhala,
    required this.english,
    required this.medicalDisclaimer,
  });

  factory IllnessRemedyResult.fromJson(
    Map<String, dynamic> json, {
    String? queryOverride,
  }) {
    final now = DateTime.now();
    return IllnessRemedyResult(
      id: json['id']?.toString() ?? 'illness_${now.millisecondsSinceEpoch}',
      query: queryOverride ?? json['query']?.toString() ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString()) ?? now
          : now,
      isEmergencyCondition: json['isEmergencyCondition'] == true,
      emergencyAlertSi: SinhalaTextSanitizer.cleanNullable(
        json['emergencyAlertSi']?.toString(),
        expectSinhala: true,
      ),
      emergencyAlertEn: json['emergencyAlertEn']?.toString(),
      severityLevel: json['severityLevel']?.toString() ?? 'Mild',
      sinhala: IllnessLanguageGuide.fromJson(
        json['sinhala'] is Map<String, dynamic>
            ? json['sinhala'] as Map<String, dynamic>
            : const {},
        expectSinhala: true,
      ),
      english: IllnessLanguageGuide.fromJson(
        json['english'] is Map<String, dynamic>
            ? json['english'] as Map<String, dynamic>
            : const {},
      ),
      medicalDisclaimer: SinhalaTextSanitizer.clean(
        json['medicalDisclaimer']?.toString() ??
            'මෙම තොරතුරු සාමාන්‍ය සෞඛ්‍ය අවබෝධය සහ ප්‍රථමාධාර සහාය සඳහා පමණි. රෝග ලක්ෂණ දරුණු නම් හෝ පවතී නම් වහාම සුදුසුකම් ලත් වෛද්‍යවරයෙකු හෝ ආයුර්වේද වෛද්‍යවරයෙකු හමුවන්න.',
        expectSinhala: true,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'query': query,
        'timestamp': timestamp.toIso8601String(),
        'isEmergencyCondition': isEmergencyCondition,
        'emergencyAlertSi': emergencyAlertSi,
        'emergencyAlertEn': emergencyAlertEn,
        'severityLevel': severityLevel,
        'sinhala': sinhala.toJson(),
        'english': english.toJson(),
        'medicalDisclaimer': medicalDisclaimer,
      };

  String toJsonString() => jsonEncode(toJson());

  factory IllnessRemedyResult.fromJsonString(String source) {
    return IllnessRemedyResult.fromJson(
      jsonDecode(source) as Map<String, dynamic>,
    );
  }
}
