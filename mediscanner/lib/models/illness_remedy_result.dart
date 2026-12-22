import 'dart:convert';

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

  factory QuickReliefItem.fromJson(Map<String, dynamic> json) {
    return QuickReliefItem(
      title: json['title']?.toString() ?? '',
      method: json['method']?.toString() ?? '',
      howItHelps: json['howItHelps']?.toString() ?? '',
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

  static List<String> _parseList(dynamic raw) {
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return [raw.trim()];
    }
    return const [];
  }

  factory SinhalaRemedyItem.fromJson(Map<String, dynamic> json) {
    return SinhalaRemedyItem(
      name: json['name']?.toString() ?? '',
      ingredients: _parseList(json['ingredients']),
      preparationAndUsage: json['preparationAndUsage']?.toString() ?? '',
      caution: json['caution']?.toString(),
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

  static List<String> _parseStrings(dynamic raw) {
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return [raw.trim()];
    }
    return const [];
  }

  static List<QuickReliefItem> _parseQuickRelief(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(QuickReliefItem.fromJson)
          .where((e) => e.title.isNotEmpty)
          .toList();
    }
    return const [];
  }

  static List<SinhalaRemedyItem> _parseSinhalaRemedies(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(SinhalaRemedyItem.fromJson)
          .where((e) => e.name.isNotEmpty)
          .toList();
    }
    return const [];
  }

  factory IllnessLanguageGuide.fromJson(Map<String, dynamic> json) {
    return IllnessLanguageGuide(
      illnessName: json['illnessName']?.toString() ?? 'Health Condition',
      overview: json['overview']?.toString() ?? '',
      commonCauses: _parseStrings(json['commonCauses']),
      keySymptoms: _parseStrings(json['keySymptoms']),
      instantReliefRemedies: _parseQuickRelief(json['instantReliefRemedies']),
      sinhalaRemedies: _parseSinhalaRemedies(json['sinhalaRemedies']),
      helpfulFoods: _parseStrings(json['helpfulFoods']),
      foodsToAvoid: _parseStrings(json['foodsToAvoid']),
      whenToSeeDoctor: _parseStrings(json['whenToSeeDoctor']),
      profileSafetyNote: json['profileSafetyNote']?.toString(),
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
      emergencyAlertSi: json['emergencyAlertSi']?.toString(),
      emergencyAlertEn: json['emergencyAlertEn']?.toString(),
      severityLevel: json['severityLevel']?.toString() ?? 'Mild',
      sinhala: IllnessLanguageGuide.fromJson(
        json['sinhala'] is Map<String, dynamic>
            ? json['sinhala'] as Map<String, dynamic>
            : const {},
      ),
      english: IllnessLanguageGuide.fromJson(
        json['english'] is Map<String, dynamic>
            ? json['english'] as Map<String, dynamic>
            : const {},
      ),
      medicalDisclaimer: json['medicalDisclaimer']?.toString() ??
          'මෙම තොරතුරු සාමාන්‍ය සෞඛ්‍ය අවබෝධය සහ ප්‍රථමාධාර සහාය සඳහා පමණි. රෝග ලක්ෂණ දරුණු නම් හෝ පවතී නම් වහාම සුදුසුකම් ලත් වෛද්‍යවරයෙකු හෝ ආයුර්වේද වෛද්‍යවරයෙකු හමුවන්න.',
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
