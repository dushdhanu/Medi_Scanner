import 'dart:convert';
import '../services/sinhala_text_sanitizer.dart';

/// Represents a single medication line parsed from a doctor's handwritten prescription
/// with full clinical details in both Sinhala and English.
class PrescribedMedicineItem {
  final String drugName;
  final String genericName;
  final String dosageStrength;
  final String frequencyCode; // e.g. "o.d.", "b.d.", "t.d.s.", "q.d.s.", "p.r.n.", "nocte"
  final String instructionsEn;
  final String instructionsSi;
  final String mealTiming; // "Before meals", "After meals", "With meals", "Unspecified"
  final String mealTimingSi; // "කෑමට පෙර", "කෑමට පසු", "ආහාර සමඟ", "සඳහන්ව නැත"
  final String duration; // e.g. "5 days", "1 month"
  final String durationSi;
  final List<String> clinicalUsesEn;
  final List<String> clinicalUsesSi;
  final List<String> sideEffectsEn;
  final List<String> sideEffectsSi;
  final String? specialPrecautions;
  final String? specialPrecautionsSi;
  final String? foodAdviceEn;
  final String? foodAdviceSi;
  final String? pillAppearanceEn;
  final String? pillAppearanceSi;
  final String? spcAlternative;
  final bool isMatchedToScannedPill;
  bool isSelectedForReminder;

  PrescribedMedicineItem({
    required this.drugName,
    required this.genericName,
    required this.dosageStrength,
    required this.frequencyCode,
    required this.instructionsEn,
    required this.instructionsSi,
    required this.mealTiming,
    required this.mealTimingSi,
    required this.duration,
    required this.durationSi,
    this.clinicalUsesEn = const [],
    this.clinicalUsesSi = const [],
    this.sideEffectsEn = const [],
    this.sideEffectsSi = const [],
    this.specialPrecautions,
    this.specialPrecautionsSi,
    this.foodAdviceEn,
    this.foodAdviceSi,
    this.pillAppearanceEn,
    this.pillAppearanceSi,
    this.spcAlternative,
    this.isMatchedToScannedPill = false,
    this.isSelectedForReminder = true,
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

  factory PrescribedMedicineItem.fromJson(Map<String, dynamic> json) {
    return PrescribedMedicineItem(
      drugName: json['drugName']?.toString() ?? 'Unknown Medication',
      genericName: json['genericName']?.toString() ?? 'Unspecified',
      dosageStrength: json['dosageStrength']?.toString() ?? 'Standard Dose',
      frequencyCode: json['frequencyCode']?.toString() ?? 'o.d.',
      instructionsEn: json['instructionsEn']?.toString() ?? 'Take as instructed by physician',
      instructionsSi: SinhalaTextSanitizer.clean(
        json['instructionsSi']?.toString() ?? 'වෛද්‍ය උපදෙස් පරිදි ලබා ගන්න',
        expectSinhala: true,
      ),
      mealTiming: json['mealTiming']?.toString() ?? 'After meals',
      mealTimingSi: SinhalaTextSanitizer.clean(
        json['mealTimingSi']?.toString() ?? 'කෑමට පසු',
        expectSinhala: true,
      ),
      duration: json['duration']?.toString() ?? 'As directed',
      durationSi: SinhalaTextSanitizer.clean(
        json['durationSi']?.toString() ?? 'උපදෙස් අනුව',
        expectSinhala: true,
      ),
      clinicalUsesEn: _parseList(json['clinicalUsesEn']),
      clinicalUsesSi: _parseList(json['clinicalUsesSi'], expectSinhala: true),
      sideEffectsEn: _parseList(json['sideEffectsEn']),
      sideEffectsSi: _parseList(json['sideEffectsSi'], expectSinhala: true),
      specialPrecautions: json['specialPrecautions']?.toString(),
      specialPrecautionsSi: SinhalaTextSanitizer.cleanNullable(
        json['specialPrecautionsSi']?.toString(),
        expectSinhala: true,
      ),
      foodAdviceEn: json['foodAdviceEn']?.toString(),
      foodAdviceSi: SinhalaTextSanitizer.cleanNullable(
        json['foodAdviceSi']?.toString(),
        expectSinhala: true,
      ),
      pillAppearanceEn: json['pillAppearanceEn']?.toString(),
      pillAppearanceSi: SinhalaTextSanitizer.cleanNullable(
        json['pillAppearanceSi']?.toString(),
        expectSinhala: true,
      ),
      spcAlternative: SinhalaTextSanitizer.cleanNullable(
        json['spcAlternative']?.toString(),
      ),
      isMatchedToScannedPill: json['isMatchedToScannedPill'] == true,
      isSelectedForReminder: true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'drugName': drugName,
      'genericName': genericName,
      'dosageStrength': dosageStrength,
      'frequencyCode': frequencyCode,
      'instructionsEn': instructionsEn,
      'instructionsSi': instructionsSi,
      'mealTiming': mealTiming,
      'mealTimingSi': mealTimingSi,
      'duration': duration,
      'durationSi': durationSi,
      'clinicalUsesEn': clinicalUsesEn,
      'clinicalUsesSi': clinicalUsesSi,
      'sideEffectsEn': sideEffectsEn,
      'sideEffectsSi': sideEffectsSi,
      'specialPrecautions': specialPrecautions,
      'specialPrecautionsSi': specialPrecautionsSi,
      'foodAdviceEn': foodAdviceEn,
      'foodAdviceSi': foodAdviceSi,
      'pillAppearanceEn': pillAppearanceEn,
      'pillAppearanceSi': pillAppearanceSi,
      'spcAlternative': spcAlternative,
      'isMatchedToScannedPill': isMatchedToScannedPill,
    };
  }

  /// Suggested reminder schedule hours according to medical abbreviation
  List<TimeSlot> get suggestedTimes {
    final code = frequencyCode.toLowerCase().replaceAll('.', '').trim();
    switch (code) {
      case 'od': // once daily (morning)
      case 'mane':
        return [const TimeSlot(hour: 8, minute: 0, label: 'Morning / උදෑසන')];
      case 'nocte': // once daily at night
        return [const TimeSlot(hour: 21, minute: 0, label: 'Night / රාත්‍රී')];
      case 'bd': // twice daily
      case 'bid':
        return [
          const TimeSlot(hour: 8, minute: 0, label: 'Morning / උදෑසන'),
          const TimeSlot(hour: 20, minute: 0, label: 'Night / රාත්‍රී'),
        ];
      case 'tds': // thrice daily
      case 'tid':
        return [
          const TimeSlot(hour: 8, minute: 0, label: 'Morning / උදෑසන'),
          const TimeSlot(hour: 14, minute: 0, label: 'Afternoon / දහවල්'),
          const TimeSlot(hour: 20, minute: 0, label: 'Night / රාත්‍රී'),
        ];
      case 'qds': // four times daily
      case 'qid':
        return [
          const TimeSlot(hour: 6, minute: 0, label: 'Early Morning / අලුයම'),
          const TimeSlot(hour: 12, minute: 0, label: 'Noon / මද්දහන'),
          const TimeSlot(hour: 18, minute: 0, label: 'Evening / සවස'),
          const TimeSlot(hour: 22, minute: 0, label: 'Night / රාත්‍රී'),
        ];
      case 'prn': // as needed
      default:
        return [const TimeSlot(hour: 8, minute: 0, label: 'Morning / උදෑසන')];
    }
  }
}

class TimeSlot {
  final int hour;
  final int minute;
  final String label;

  const TimeSlot({
    required this.hour,
    required this.minute,
    required this.label,
  });
}

/// Represents the decoded handwritten doctor's prescription
class PrescriptionAnalysisResult {
  final String id;
  final DateTime timestamp;
  final String? imagePath;
  final String? doctorOrClinicName;
  final String? prescriptionDate;
  final String? patientName;
  final List<PrescribedMedicineItem> medicines;
  final String clinicalNotesEn;
  final String clinicalNotesSi;
  final String? pillMatchSummaryEn;
  final String? pillMatchSummarySi;
  final String generalWarning;

  const PrescriptionAnalysisResult({
    required this.id,
    required this.timestamp,
    this.imagePath,
    this.doctorOrClinicName,
    this.prescriptionDate,
    this.patientName,
    required this.medicines,
    required this.clinicalNotesEn,
    required this.clinicalNotesSi,
    this.pillMatchSummaryEn,
    this.pillMatchSummarySi,
    required this.generalWarning,
  });

  factory PrescriptionAnalysisResult.fromJson(
    Map<String, dynamic> json, {
    String? imagePath,
  }) {
    final now = DateTime.now();
    final parsedTimestamp = json['timestamp'] != null
        ? DateTime.tryParse(json['timestamp'].toString()) ?? now
        : now;

    final medList = <PrescribedMedicineItem>[];
    if (json['medicines'] is List) {
      for (final item in json['medicines'] as List) {
        if (item is Map<String, dynamic>) {
          medList.add(PrescribedMedicineItem.fromJson(item));
        }
      }
    }

    return PrescriptionAnalysisResult(
      id: json['id']?.toString() ?? 'rx_${now.millisecondsSinceEpoch}',
      timestamp: parsedTimestamp,
      imagePath: imagePath ?? json['imagePath']?.toString(),
      doctorOrClinicName: json['doctorOrClinicName']?.toString(),
      prescriptionDate: json['prescriptionDate']?.toString(),
      patientName: json['patientName']?.toString(),
      medicines: medList,
      clinicalNotesEn: json['clinicalNotesEn']?.toString() ??
          'Review dosage with your pharmacist.',
      clinicalNotesSi: SinhalaTextSanitizer.clean(
        json['clinicalNotesSi']?.toString() ??
            'ෆාමසි නිලධාරීවරයා සමඟ මාත්‍රාව නැවත තහවුරු කරගන්න.',
        expectSinhala: true,
      ),
      pillMatchSummaryEn: json['pillMatchSummaryEn']?.toString(),
      pillMatchSummarySi: SinhalaTextSanitizer.cleanNullable(
        json['pillMatchSummarySi']?.toString(),
        expectSinhala: true,
      ),
      generalWarning: json['generalWarning']?.toString() ??
          'Handwritten medical prescriptions must always be verified by a licensed registered pharmacist prior to dispensing.',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'imagePath': imagePath,
      'doctorOrClinicName': doctorOrClinicName,
      'prescriptionDate': prescriptionDate,
      'patientName': patientName,
      'medicines': medicines.map((m) => m.toJson()).toList(),
      'clinicalNotesEn': clinicalNotesEn,
      'clinicalNotesSi': clinicalNotesSi,
      'pillMatchSummaryEn': pillMatchSummaryEn,
      'pillMatchSummarySi': pillMatchSummarySi,
      'generalWarning': generalWarning,
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory PrescriptionAnalysisResult.fromJsonString(
    String source, {
    String? imagePath,
  }) {
    return PrescriptionAnalysisResult.fromJson(
      jsonDecode(source) as Map<String, dynamic>,
      imagePath: imagePath,
    );
  }
}
