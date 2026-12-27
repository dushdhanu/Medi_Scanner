import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../models/dose_reminder.dart';
import '../models/family_profile.dart';
import '../models/medicine_analysis_result.dart';
import '../models/prescription_analysis_result.dart';
import '../services/allergy_guard_service.dart';
import '../services/database_service.dart';
import '../services/language_service.dart';
import '../services/notification_service.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';

class PrescriptionResultScreen extends StatefulWidget {
  final PrescriptionAnalysisResult result;

  const PrescriptionResultScreen({
    super.key,
    required this.result,
  });

  @override
  State<PrescriptionResultScreen> createState() =>
      _PrescriptionResultScreenState();
}

class _PrescriptionResultScreenState extends State<PrescriptionResultScreen> {
  final TtsService _ttsService = TtsService();
  late List<PrescribedMedicineItem> _medicines;
  FamilyProfile _activeProfile = FamilyProfile.defaultProfiles.first;
  bool _isScheduling = false;
  late bool _isSinhala;

  @override
  void initState() {
    super.initState();
    _isSinhala = LanguageService.isSinhala;
    _medicines = List.from(widget.result.medicines);
    _ttsService.init();
    _ttsService.onStateChanged = () {
      if (mounted) setState(() {});
    };
    _loadActiveProfile();
  }

  Future<void> _loadActiveProfile() async {
    try {
      final activeId = await FamilyProfile.getActiveScanProfileId();
      final profile = await FamilyProfile.getProfileById(activeId);
      if (mounted) setState(() => _activeProfile = profile);
    } catch (_) {}
  }

  @override
  void dispose() {
    _ttsService.stop();
    super.dispose();
  }

  /// Build full spoken audio summary of the prescription in Sinhala or English
  String _buildFullPrescriptionSpeech() {
    final res = widget.result;
    final buffer = StringBuffer();

    if (_isSinhala) {
      buffer.write('වෛද්‍ය බෙහෙත් තුණ්ඩු විශ්ලේෂණය. ');
      if (res.doctorOrClinicName != null &&
          res.doctorOrClinicName!.trim().isNotEmpty) {
        buffer.write('${res.doctorOrClinicName}. ');
      }
      buffer.write('මෙහි ඖෂධ ${_medicines.length}ක් හඳුනාගෙන ඇත. ');
      if (res.pillMatchSummarySi != null &&
          res.pillMatchSummarySi!.trim().isNotEmpty) {
        buffer.write('පෙත්ත ගැලපීම: ${res.pillMatchSummarySi}. ');
      }
      for (int i = 0; i < _medicines.length; i++) {
        final m = _medicines[i];
        buffer.write('ඖෂධය ${i + 1}: ${m.drugName}, ${m.dosageStrength}. ');
        if (m.clinicalUsesSi.isNotEmpty) {
          buffer.write('මෙය ලබා දෙන්නේ ${m.clinicalUsesSi.join(", ")} සඳහායි. ');
        }
        buffer.write('${m.instructionsSi}. ${m.mealTimingSi}. කාලසීමාව ${m.durationSi}. ');
        if (m.specialPrecautionsSi != null &&
            m.specialPrecautionsSi!.trim().isNotEmpty) {
          buffer.write('අවවාදය: ${m.specialPrecautionsSi}. ');
        }
      }
      buffer.write(res.clinicalNotesSi);
    } else {
      buffer.write('Doctor Prescription Summary. ');
      if (res.doctorOrClinicName != null &&
          res.doctorOrClinicName!.trim().isNotEmpty) {
        buffer.write('From ${res.doctorOrClinicName}. ');
      }
      buffer.write('${_medicines.length} medicines identified. ');
      if (res.pillMatchSummaryEn != null &&
          res.pillMatchSummaryEn!.trim().isNotEmpty) {
        buffer.write('Pill Match: ${res.pillMatchSummaryEn}. ');
      }
      for (int i = 0; i < _medicines.length; i++) {
        final m = _medicines[i];
        buffer.write('Medicine ${i + 1}: ${m.drugName}, ${m.dosageStrength}. ');
        if (m.clinicalUsesEn.isNotEmpty) {
          buffer.write('Used for: ${m.clinicalUsesEn.join(", ")}. ');
        }
        buffer.write('${m.instructionsEn}. ${m.mealTiming}. Duration: ${m.duration}. ');
        if (m.specialPrecautions != null &&
            m.specialPrecautions!.trim().isNotEmpty) {
          buffer.write('Precaution: ${m.specialPrecautions}. ');
        }
      }
      buffer.write(res.clinicalNotesEn);
    }

    return buffer.toString();
  }

  Future<void> _speakSingleMedicine(PrescribedMedicineItem m) async {
    final text = _isSinhala
        ? '${m.drugName}, ${m.dosageStrength}. '
            '${m.clinicalUsesSi.isNotEmpty ? "මොකටද ගන්නේ: ${m.clinicalUsesSi.join(", ")}. " : ""}'
            '${m.instructionsSi}. ${m.mealTimingSi}. කාලසීමාව ${m.durationSi}. '
            '${m.foodAdviceSi ?? ""} ${m.specialPrecautionsSi ?? ""}'
        : '${m.drugName}, ${m.dosageStrength}. '
            '${m.clinicalUsesEn.isNotEmpty ? "Used for: ${m.clinicalUsesEn.join(", ")}. " : ""}'
            '${m.instructionsEn}. ${m.mealTiming}. Duration ${m.duration}. '
            '${m.foodAdviceEn ?? ""} ${m.specialPrecautions ?? ""}';

    final notice = await _ttsService.speak(text: text, isSinhala: _isSinhala);
    if (notice != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notice,
            style: AppTheme.sinhalaText(fontSize: 12, color: Colors.white),
          ),
          backgroundColor: AppTheme.buttonColor,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  /// Evaluate Allergy Guard for a single prescribed medicine
  AllergyGuardReport _checkAllergyForItem(PrescribedMedicineItem m) {
    final probe = MedicineAnalysisResult(
      id: 'rx_probe_${m.drugName}',
      timestamp: DateTime.now(),
      isMedicine: true,
      confidenceRating: 'High',
      packageType: 'Prescription Item',
      identifiedManufacturer: 'Prescription',
      sinhala: MedicineLanguageData(
        brandName: m.drugName,
        genericName: m.genericName,
        dosageStrength: m.dosageStrength,
        clinicalUses: m.clinicalUsesSi,
        usageInstructions: m.instructionsSi,
        sideEffects: m.sideEffectsSi,
        precautions: [
          if (m.specialPrecautionsSi != null) m.specialPrecautionsSi!,
          if (m.foodAdviceSi != null) m.foodAdviceSi!,
        ],
        storageGuidelines: '',
      ),
      english: MedicineLanguageData(
        brandName: m.drugName,
        genericName: m.genericName,
        dosageStrength: m.dosageStrength,
        clinicalUses: m.clinicalUsesEn,
        usageInstructions: m.instructionsEn,
        sideEffects: m.sideEffectsEn,
        precautions: [
          if (m.specialPrecautions != null) m.specialPrecautions!,
          if (m.foodAdviceEn != null) m.foodAdviceEn!,
        ],
        storageGuidelines: '',
      ),
      generalWarning: '',
    );
    return AllergyGuardService.evaluate(medicine: probe, profile: _activeProfile);
  }

  void _toggleSelectAll(bool? value) {
    setState(() {
      for (final m in _medicines) {
        m.isSelectedForReminder = value ?? false;
      }
    });
  }

  Future<void> _scheduleAllBatchDoses() async {
    final selected = _medicines.where((m) => m.isSelectedForReminder).toList();
    if (selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one medicine to schedule alarms.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isScheduling = true);

    int totalAlarmsScheduled = 0;
    final notificationService = NotificationService();

    for (final med in selected) {
      final medRecordId =
          'rx_med_${med.drugName.hashCode.abs()}_${DateTime.now().millisecondsSinceEpoch}';

      try {
        final medicineRecord = MedicineAnalysisResult(
          id: medRecordId,
          timestamp: DateTime.now(),
          imagePath: widget.result.imagePath,
          isMedicine: true,
          confidenceRating: 'High',
          packageType: 'Prescription Item',
          identifiedManufacturer:
              widget.result.doctorOrClinicName ?? 'Doctor Prescription',
          expiryDate: null,
          batchNumber: null,
          remainingPills: 10,
          profileId: _activeProfile.id,
          sinhala: MedicineLanguageData(
            brandName: med.drugName,
            genericName: med.genericName,
            dosageStrength: med.dosageStrength,
            clinicalUses: med.clinicalUsesSi.isNotEmpty
                ? med.clinicalUsesSi
                : ['වෛද්‍යවරයා විසින් නියම කරන ලද ප්‍රතිකාරය'],
            usageInstructions:
                '${med.instructionsSi} (${med.mealTimingSi}) - කාලසීමාව: ${med.durationSi}',
            sideEffects: med.sideEffectsSi.isNotEmpty
                ? med.sideEffectsSi
                : ['වෛද්‍ය උපදෙස් අනුව ක්‍රියා කරන්න'],
            precautions: [
              med.specialPrecautionsSi ??
                  med.specialPrecautions ??
                  'නියමිත සම්පූර්ණ මාත්‍රා ප්‍රමාණය ලබා ගන්න',
            ],
            storageGuidelines:
                'සෙල්සියස් අංශක 30ට අඩු සිසිල් වියළි ස්ථානයක ගබඩා කරන්න.',
            spcGenericAlternative: med.spcAlternative,
            dietaryWarnings: [
              if (med.foodAdviceSi != null && med.foodAdviceSi!.isNotEmpty)
                med.foodAdviceSi!,
            ],
          ),
          english: MedicineLanguageData(
            brandName: med.drugName,
            genericName: med.genericName,
            dosageStrength: med.dosageStrength,
            clinicalUses: med.clinicalUsesEn.isNotEmpty
                ? med.clinicalUsesEn
                : ['As prescribed by attending physician'],
            usageInstructions:
                '${med.instructionsEn} (${med.mealTiming}) - Duration: ${med.duration}',
            sideEffects: med.sideEffectsEn.isNotEmpty
                ? med.sideEffectsEn
                : ['Follow physician guidance if adverse reaction occurs'],
            precautions: [
              med.specialPrecautions ?? 'Complete full prescription course',
            ],
            storageGuidelines:
                'Store below 30°C in a cool, dry place away from moisture.',
            spcGenericAlternative: med.spcAlternative,
            dietaryWarnings: [
              if (med.foodAdviceEn != null && med.foodAdviceEn!.isNotEmpty)
                med.foodAdviceEn!,
            ],
          ),
          generalWarning: widget.result.generalWarning,
        );

        await DatabaseService.insertMedicine(medicineRecord);
      } catch (_) {}

      for (final slot in med.suggestedTimes) {
        final alarmId =
            ('rx_${med.drugName}_${slot.hour}_${slot.minute}'.hashCode.abs() %
                100000);
        final timeSlotKey = slot.hour < 12
            ? 'morning'
            : (slot.hour < 17 ? 'afternoon' : 'night');
        try {
          await DatabaseService.insertReminder(
            DoseReminder(
              id: 'rx_rem_${medRecordId}_${slot.hour}_${slot.minute}',
              medicineName: med.drugName,
              medicineId: medRecordId,
              profileId: _activeProfile.id,
              timeSlot: timeSlotKey,
              hour: slot.hour,
              minute: slot.minute,
              dosageNote: '${med.dosageStrength} • ${med.mealTiming}',
              isActive: true,
              notificationId: alarmId,
              createdAt: DateTime.now(),
            ),
          );
        } catch (_) {}

        await notificationService.scheduleMedicineReminder(
          id: alarmId,
          medicineName: med.drugName,
          doseTimeLabel: '${slot.label} (${med.mealTiming})',
          hour: slot.hour,
          minute: slot.minute,
          showConfirmation: totalAlarmsScheduled == 0,
        );
        totalAlarmsScheduled++;
      }
    }

    if (!mounted) return;
    setState(() => _isScheduling = false);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 28),
            SizedBox(width: 8),
            Text('Alarms Scheduled!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isSinhala
                  ? 'සියලුම ඖෂධ මාත්‍රා $totalAlarmsScheduled ක් සඳහා මතක් කිරීම් (Reminders) සක්‍රිය කරන ලදී. ඒවා ඔබගේ Today\'s Schedule සහ Medicine Vault එකටද සුරකින ලදී.'
                  : 'Successfully scheduled $totalAlarmsScheduled daily alarms for ${selected.length} medications and saved them to Today\'s Schedule & Medicine Vault.',
              style: AppTheme.sinhalaText(fontSize: 13.5),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.storage_rounded,
                      color: Color(0xFF2563EB), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _isSinhala
                          ? 'ඖෂධ ${selected.length} ක් SQLite දත්ත සමුදායට එක් කරන ලදී.'
                          : '${selected.length} items synced to SQLite Vault.',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('OK / හරි'),
          ),
        ],
      ),
    );
  }

  void _sharePrescriptionSummary() {
    final res = widget.result;
    final buffer = StringBuffer();
    buffer.writeln('📋 MedScan AI - Deciphered Doctor Prescription');
    buffer.writeln('=============================================');
    if (res.doctorOrClinicName != null) {
      buffer.writeln('🏥 Doctor/Clinic: ${res.doctorOrClinicName}');
    }
    if (res.prescriptionDate != null) {
      buffer.writeln('📅 Date: ${res.prescriptionDate}');
    }
    if (res.patientName != null) {
      buffer.writeln('👤 Patient: ${res.patientName}');
    }
    if (res.pillMatchSummarySi != null) {
      buffer.writeln('\n💊 Pill Verification Match:');
      buffer.writeln('   ${res.pillMatchSummarySi}');
      buffer.writeln('   ${res.pillMatchSummaryEn ?? ""}');
    }
    buffer.writeln('\n💊 Prescribed Medications (${res.medicines.length}):');
    for (int i = 0; i < res.medicines.length; i++) {
      final m = res.medicines[i];
      buffer.writeln('\n${i + 1}. ${m.drugName} (${m.dosageStrength})');
      buffer.writeln('   • Generic: ${m.genericName}');
      if (m.clinicalUsesSi.isNotEmpty) {
        buffer.writeln('   • මොකටද ගන්නේ: ${m.clinicalUsesSi.join(", ")}');
      }
      buffer.writeln('   • Frequency: ${m.frequencyCode} - ${m.instructionsEn}');
      buffer.writeln('   • සිංහලෙන්: ${m.instructionsSi} (${m.mealTimingSi})');
      buffer.writeln('   • Duration / කාලය: ${m.duration} (${m.durationSi})');
      if (m.pillAppearanceSi != null) {
        buffer.writeln('   • පෙනුම: ${m.pillAppearanceSi}');
      }
      if (m.specialPrecautions != null) {
        buffer.writeln('   • ⚠️ Caution: ${m.specialPrecautions}');
      }
    }
    buffer.writeln('\n---------------------------------------------');
    buffer.writeln(
      '⚠️ Disclaimer: Always verify with a licensed pharmacist before taking medication.',
    );

    Share.share(
      buffer.toString(),
      subject: 'Prescription Summary - ${res.patientName ?? "MedScan"}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppTheme.getPrimary(isDark);
    final btnColor = AppTheme.getButtonColor(isDark);
    final res = widget.result;
    final allSelected =
        _medicines.isNotEmpty && _medicines.every((m) => m.isSelectedForReminder);

    return Scaffold(
      backgroundColor: AppTheme.getBackground(isDark),
      appBar: AppBar(
        title: Text(
          _isSinhala ? 'වෛද්‍ය බෙහෙත් තුණ්ඩු කියවනය' : 'Doctor Prescription Reader',
          style: (_isSinhala
                  ? AppTheme.sinhalaText(fontWeight: FontWeight.w800)
                  : GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800))
              .copyWith(fontSize: 16.5),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              _ttsService.stop();
              final next = !_isSinhala;
              LanguageService.setLanguage(
                next ? AppLanguage.sinhala : AppLanguage.english,
              );
              setState(() => _isSinhala = next);
            },
            icon: Icon(
              _isSinhala ? Icons.translate_rounded : Icons.language_rounded,
              size: 18,
              color: primary,
            ),
            label: Text(
              _isSinhala ? 'EN' : 'සිං',
              style: TextStyle(fontWeight: FontWeight.w800, color: primary),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: 'Share Prescription',
            onPressed: _sharePrescriptionSummary,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              children: [
                // 1. Prescription Header Summary Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: AppTheme.getBlockGradient(isDark),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: AppTheme.getBorder(isDark), width: 1.2),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: !kIsWeb &&
                                res.imagePath != null &&
                                File(res.imagePath!).existsSync()
                            ? Image.file(
                                File(res.imagePath!),
                                width: 62,
                                height: 62,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: 62,
                                height: 62,
                                color: btnColor.withValues(alpha: 0.14),
                                child: Icon(
                                  Icons.description_outlined,
                                  color: btnColor,
                                  size: 30,
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              res.doctorOrClinicName ??
                                  (_isSinhala
                                      ? 'වෛද්‍ය බෙහෙත් තුණ්ඩුව'
                                      : 'Doctor Prescription'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.getTextPrimary(isDark),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${_medicines.length} ${_isSinhala ? "ඖෂධ හඳුනාගන්නා ලදී" : "Medicines Deciphered"} • ${res.prescriptionDate ?? "Recent"}',
                              style: AppTheme.sinhalaText(
                                fontSize: 12,
                                color: primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (res.patientName != null &&
                                res.patientName!.trim().isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Patient: ${res.patientName}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.getTextSecondary(isDark),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // 2. Bilingual Voice Read-Aloud Bar (බෙහෙත් තුණ්ඩුව හඬින් අහන්න)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: AppTheme.getBlockGradient(isDark),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: btnColor.withValues(alpha: 0.35),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          _ttsService.isSpeaking
                              ? Icons.graphic_eq_rounded
                              : Icons.volume_up_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isSinhala
                                  ? 'බෙහෙත් තුණ්ඩුව හඬින් කියවන්න'
                                  : 'Listen to Full Prescription',
                              style: AppTheme.sinhalaText(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.getTextPrimary(isDark),
                              ),
                            ),
                            Text(
                              _isSinhala
                                  ? 'සියලු ඖෂධ, භාවිතයන් සහ මාත්‍රා හඬින් අහන්න'
                                  : 'Voice reader for all drugs, uses & dosages',
                              style: AppTheme.sinhalaText(
                                fontSize: 10.5,
                                color: AppTheme.getTextSecondary(isDark),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _ttsService.isSpeaking
                              ? const Color(0xFFE11D48)
                              : btnColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          if (_ttsService.isSpeaking) {
                            await _ttsService.stop();
                          } else {
                            final notice = await _ttsService.speak(
                              text: _buildFullPrescriptionSpeech(),
                              isSinhala: _isSinhala,
                            );
                            if (notice != null && mounted) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    notice,
                                    style: AppTheme.sinhalaText(
                                      fontSize: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                  backgroundColor: AppTheme.buttonColor,
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 6),
                                ),
                              );
                            }
                          }
                        },
                        icon: Icon(
                          _ttsService.isSpeaking
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded,
                          size: 18,
                        ),
                        label: Text(
                          _ttsService.isSpeaking
                              ? (_isSinhala ? 'නවතන්න' : 'Stop')
                              : (_isSinhala ? 'අහන්න' : 'Play'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. Pill-to-Prescription Cross-Match Banner (if verified from an unsure pill)
                if ((res.pillMatchSummarySi != null &&
                        res.pillMatchSummarySi!.trim().isNotEmpty) ||
                    (res.pillMatchSummaryEn != null &&
                        res.pillMatchSummaryEn!.trim().isNotEmpty)) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A)
                          .withValues(alpha: isDark ? 0.2 : 0.1),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFF16A34A),
                        width: 1.4,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          color: Color(0xFF16A34A),
                          size: 24,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isSinhala
                                    ? '✨ බෙහෙත් තුණ්ඩුවෙන් පෙත්ත තහවුරු කිරීම'
                                    : '✨ Loose Pill Cross-Match Result',
                                style: AppTheme.sinhalaText(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF16A34A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _isSinhala
                                    ? (res.pillMatchSummarySi ??
                                        res.pillMatchSummaryEn!)
                                    : (res.pillMatchSummaryEn ??
                                        res.pillMatchSummarySi!),
                                style: AppTheme.sinhalaText(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: AppTheme.getTextPrimary(isDark),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // 4. Select All Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Checkbox(
                          value: allSelected,
                          activeColor: btnColor,
                          onChanged: _toggleSelectAll,
                        ),
                        Text(
                          _isSinhala
                              ? 'සියල්ල තෝරන්න (Select All)'
                              : 'Select All for Reminders',
                          style: AppTheme.sinhalaText(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.getTextPrimary(isDark),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: btnColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${_medicines.where((m) => m.isSelectedForReminder).length}/${_medicines.length} Selected',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: primary,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                // 5. Full Detailed Cards for Every Prescribed Medicine
                ..._medicines.map((med) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildMedicineDetailCard(med, isDark),
                    )),

                // 6. Overall Doctor / Pharmacist Clinical Notes
                if (res.clinicalNotesSi.trim().isNotEmpty ||
                    res.clinicalNotesEn.trim().isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: AppTheme.getBlockGradient(isDark),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.getBorder(isDark)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.medical_information_rounded,
                                size: 18, color: primary),
                            const SizedBox(width: 8),
                            Text(
                              _isSinhala
                                  ? 'සමස්ත වෛද්‍ය උපදෙස් (Clinical Notes)'
                                  : 'Overall Clinical Guidance',
                              style: AppTheme.sinhalaText(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isSinhala ? res.clinicalNotesSi : res.clinicalNotesEn,
                          style: AppTheme.sinhalaText(
                            fontSize: 12,
                            height: 1.45,
                            color: AppTheme.getTextPrimary(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 10),
                Text(
                  '⚠️ ${res.generalWarning}',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.getTextSecondary(isDark),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),

          // Bottom 1-Tap Batch Scheduler Button
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: btnColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _isScheduling ? null : _scheduleAllBatchDoses,
                  icon: _isScheduling
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.alarm_add_rounded),
                  label: Text(
                    _isScheduling
                        ? 'Scheduling Reminders...'
                        : (_isSinhala
                            ? '1-Tap සියලු මාත්‍රා මතක් කිරීම් සකසන්න'
                            : '1-Tap Schedule All Dose Alarms'),
                    style: AppTheme.sinhalaText(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicineDetailCard(PrescribedMedicineItem med, bool isDark) {
    final primary = AppTheme.getPrimary(isDark);
    final btnColor = AppTheme.getButtonColor(isDark);
    final allergyReport = _checkAllergyForItem(med);
    final uses = _isSinhala
        ? (med.clinicalUsesSi.isNotEmpty ? med.clinicalUsesSi : med.clinicalUsesEn)
        : (med.clinicalUsesEn.isNotEmpty ? med.clinicalUsesEn : med.clinicalUsesSi);
    final sideEffects = _isSinhala
        ? (med.sideEffectsSi.isNotEmpty ? med.sideEffectsSi : med.sideEffectsEn)
        : (med.sideEffectsEn.isNotEmpty ? med.sideEffectsEn : med.sideEffectsSi);
    final precautionText = _isSinhala
        ? (med.specialPrecautionsSi ?? med.specialPrecautions)
        : (med.specialPrecautions ?? med.specialPrecautionsSi);
    final foodText = _isSinhala
        ? (med.foodAdviceSi ?? med.foodAdviceEn)
        : (med.foodAdviceEn ?? med.foodAdviceSi);
    final appearanceText = _isSinhala
        ? (med.pillAppearanceSi ?? med.pillAppearanceEn)
        : (med.pillAppearanceEn ?? med.pillAppearanceSi);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppTheme.getBlockGradient(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: med.isMatchedToScannedPill
              ? const Color(0xFF16A34A)
              : (allergyReport.hasConflict
                  ? const Color(0xFFDC2626)
                  : (med.isSelectedForReminder
                      ? btnColor.withValues(alpha: 0.55)
                      : AppTheme.getBorder(isDark))),
          width: med.isMatchedToScannedPill || allergyReport.hasConflict ? 1.8 : 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (med.isMatchedToScannedPill) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF16A34A),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _isSinhala
                    ? '✨ ඔබ ස්කෑන් කළ පෙත්තට ගැලපෙන ඖෂධය'
                    : '✨ MATCHED TO YOUR SCANNED PILL',
                style: AppTheme.sinhalaText(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],

          // Header row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: med.isSelectedForReminder,
                activeColor: btnColor,
                onChanged: (val) =>
                    setState(() => med.isSelectedForReminder = val ?? false),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      med.drugName,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.getTextPrimary(isDark),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${med.genericName} • ${med.dosageStrength}',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.getTextSecondary(isDark),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: _isSinhala ? 'හඬින් අහන්න' : 'Read aloud',
                icon: Icon(Icons.volume_up_rounded, color: primary, size: 21),
                onPressed: () => _speakSingleMedicine(med),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: btnColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  med.frequencyCode.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: primary,
                  ),
                ),
              ),
            ],
          ),

          // Allergy Guard conflict inside prescription!
          if (allergyReport.hasConflict) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFDC2626)),
              ),
              child: Text(
                '🚨 ${_activeProfile.nameSi} (${_activeProfile.nameEn}): '
                '${allergyReport.matches.map((m) => _isSinhala ? m.titleSi : m.titleEn).join(" • ")}',
                style: AppTheme.sinhalaText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFDC2626),
                ),
              ),
            ),
          ],

          const SizedBox(height: 8),

          // Dosage & Meal Timing Block
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.white.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.getBorder(isDark)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.schedule_rounded, size: 16, color: primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _isSinhala ? med.instructionsSi : med.instructionsEn,
                        style: AppTheme.sinhalaText(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.getTextPrimary(isDark),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _pillTag(
                      '🍽️ ${_isSinhala ? med.mealTimingSi : med.mealTiming}',
                      primary,
                      isDark,
                    ),
                    _pillTag(
                      '⏳ ${_isSinhala ? med.durationSi : med.duration}',
                      const Color(0xFFD97706),
                      isDark,
                    ),
                    if (appearanceText != null && appearanceText.trim().isNotEmpty)
                      _pillTag(
                        '💊 $appearanceText',
                        const Color(0xFF7C3AED),
                        isDark,
                      ),
                  ],
                ),
              ],
            ),
          ),

          // What it's used for (මොකටද මේක ගන්නේ)
          if (uses.isNotEmpty) ...[
            const SizedBox(height: 10),
            _infoSection(
              icon: Icons.medical_services_outlined,
              color: primary,
              title: _isSinhala
                  ? 'මොකටද මේක ගන්නේ (Clinical Uses)'
                  : 'What It Is Used For',
              body: uses.map((u) => '• $u').join('\n'),
              isDark: isDark,
            ),
          ],

          // Food & Drink Advice
          if (foodText != null && foodText.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            _infoSection(
              icon: Icons.restaurant_menu_rounded,
              color: const Color(0xFF0284C7),
              title: _isSinhala
                  ? 'ආහාර සහ පාන උපදෙස් (Food Advice)'
                  : 'Food & Drink Advice',
              body: foodText,
              isDark: isDark,
            ),
          ],

          // Side Effects
          if (sideEffects.isNotEmpty) ...[
            const SizedBox(height: 8),
            _infoSection(
              icon: Icons.info_outline_rounded,
              color: const Color(0xFF7C3AED),
              title: _isSinhala
                  ? 'සාමාන්‍ය අතුරු ආබාධ (Side Effects)'
                  : 'Common Side Effects',
              body: sideEffects.map((s) => '• $s').join('\n'),
              isDark: isDark,
            ),
          ],

          // Precautions
          if (precautionText != null && precautionText.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            _infoSection(
              icon: Icons.warning_amber_rounded,
              color: const Color(0xFFE11D48),
              title: _isSinhala
                  ? 'විශේෂ අවවාද (Precautions)'
                  : 'Important Precautions',
              body: precautionText,
              isDark: isDark,
            ),
          ],

          // SPC Alternative
          if (med.spcAlternative != null &&
              med.spcAlternative!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            _infoSection(
              icon: Icons.local_pharmacy_outlined,
              color: const Color(0xFF16A34A),
              title: _isSinhala
                  ? 'රාජ්‍ය ඔසු සල / SPC ආදේශකය'
                  : 'SPC / Rajya Osu Sala Generic',
              body: med.spcAlternative!,
              isDark: isDark,
            ),
          ],
        ],
      ),
    );
  }

  Widget _pillTag(String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: AppTheme.sinhalaText(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white.withValues(alpha: 0.92) : color,
        ),
      ),
    );
  }

  Widget _infoSection({
    required IconData icon,
    required Color color,
    required String title,
    required String body,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Text(
              title,
              style: AppTheme.sinhalaText(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Padding(
          padding: const EdgeInsets.only(left: 21),
          child: Text(
            body,
            style: AppTheme.sinhalaText(
              fontSize: 11.5,
              height: 1.4,
              color: AppTheme.getTextPrimary(isDark),
            ),
          ),
        ),
      ],
    );
  }
}
