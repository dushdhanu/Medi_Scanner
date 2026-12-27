import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../models/family_profile.dart';
import '../models/medicine_analysis_result.dart';
import '../services/allergy_guard_service.dart';
import '../services/database_service.dart';
import '../services/gemini_service.dart';
import '../services/language_service.dart';
import '../services/notification_service.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';
import 'pdf_report_screen.dart';
import 'prescription_result_screen.dart';
import '../widgets/family_health_profile_sheet.dart';
import '../widgets/medical_disclaimer_banner.dart';
import '../widgets/medicine_detail_card.dart';
import '../widgets/reminder_dialog.dart';

class ResultScreen extends StatefulWidget {
  final MedicineAnalysisResult result;
  final Uint8List? referenceImageBytes;

  const ResultScreen({
    super.key,
    required this.result,
    this.referenceImageBytes,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TtsService _ttsService = TtsService();
  final ImagePicker _picker = ImagePicker();
  late MedicineAnalysisResult _currentResult;
  late int _pillCount;
  bool _isVerifyingPrescription = false;
  List<FamilyProfile> _familyProfiles = FamilyProfile.defaultProfiles;

  @override
  void initState() {
    super.initState();
    _currentResult = widget.result;
    _pillCount = _currentResult.remainingPills ?? 10;
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: LanguageService.isSinhala ? 0 : 1,
    );
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _ttsService.init();
    _ttsService.onStateChanged = () {
      if (mounted) setState(() {});
    };
    NotificationService().scheduleExpiryAlerts(_currentResult);
    _reloadFamilyProfiles();
  }

  Future<void> _reloadFamilyProfiles() async {
    final list = await FamilyProfile.getAllProfiles();
    if (mounted) setState(() => _familyProfiles = list);
  }

  FamilyProfile get _assignedProfile => _familyProfiles.firstWhere(
        (p) => p.id == _currentResult.profileId,
        orElse: () => FamilyProfile.defaultProfiles.first,
      );

  Future<void> _openAllergyGuardEditor() async {
    final updated = await FamilyHealthProfileSheet.show(
      context,
      initialProfileId: _assignedProfile.id,
    );
    if (updated == true) {
      await _reloadFamilyProfiles();
    }
  }

  bool get _isUncertainOrLowConfidence {
    final conf = _currentResult.confidenceRating.toLowerCase().trim();
    return !_currentResult.isMedicine || conf == 'uncertain' || conf == 'low';
  }

  /// Request the Doctor's Prescription when a scanned pill is not 100% certain,
  /// then read the prescription and cross-match it against the scanned pill!
  Future<void> _verifyWithPrescription(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 78,
      );
      if (file == null) return;

      setState(() => _isVerifyingPrescription = true);

      final rxBytes = await file.readAsBytes();
      Uint8List? pillBytes = widget.referenceImageBytes;
      if (pillBytes == null &&
          !kIsWeb &&
          _currentResult.imagePath != null &&
          File(_currentResult.imagePath!).existsSync()) {
        pillBytes = await File(_currentResult.imagePath!).readAsBytes();
      }

      final rxResult = await GeminiService.analyzePrescriptionImage(
        imageBytes: rxBytes,
        imagePath: file.path,
        referencePillBytes: pillBytes,
        referencePillHint:
            'Initial uncertain scan: ${_currentResult.english.brandName} (${_currentResult.packageType})',
        activeProfile: _assignedProfile,
      );

      if (!mounted) return;
      setState(() => _isVerifyingPrescription = false);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PrescriptionResultScreen(result: rxResult),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isVerifyingPrescription = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not read prescription: $e'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _updatePillCount(int newCount) async {
    final count = newCount < 0 ? 0 : newCount;
    setState(() {
      _pillCount = count;
      _currentResult = _currentResult.copyWith(remainingPills: count);
    });
    await DatabaseService.updateRemainingPills(_currentResult.id, count);

    if (count <= 2) {
      await NotificationService().showRefillAlert(
        medicineName: _currentResult.english.brandName,
        remainingPills: count,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade800,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    count == 0 
                      ? 'ඖෂධ අවසන්! කරුණාකර ෆාමසියකින් ලබා ගන්න.'
                      : 'අවධානයයි: ඉතිරිව ඇත්තේ පෙති $count පමණි. Refill එකක් ලබා ගන්න.',
                    style: AppTheme.sinhalaText(fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }
  }

  Future<void> _showSetPillCountDialog() async {
    final controller = TextEditingController(text: _pillCount.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.edit_note_rounded, color: Color(0xFF2563EB)),
            const SizedBox(width: 8),
            Text(
              'Set Pill Count / පෙති ගණන',
              style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter total number of tablets/capsules in this pack:',
              style: TextStyle(fontSize: 13, color: Colors.grey[700]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Remaining Pills (ඉතිරි පෙති)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.medication_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final parsed = int.tryParse(controller.text);
              if (parsed != null && parsed >= 0) {
                Navigator.pop(context, parsed);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null) {
      await _updatePillCount(result);
    }
  }

  Future<void> _showProfileSelectionSheet() async {
    final isSinhala = _tabController.index == 0;
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.group_rounded, color: Color(0xFF2563EB)),
                    const SizedBox(width: 8),
                    Text(
                      isSinhala ? 'පවුලේ සාමාජිකයා තෝරන්න' : 'Assign to Family Member',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ..._familyProfiles.map((p) {
                  final isCurrent = _currentResult.profileId == p.id;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: p.color.withValues(alpha: 0.15),
                      child: Icon(p.icon, color: p.color, size: 22),
                    ),
                    title: Text(
                      '${p.nameSi} (${p.nameEn})',
                      style: TextStyle(
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                        color: isCurrent ? p.color : null,
                      ),
                    ),
                    trailing: isCurrent ? Icon(Icons.check_circle_rounded, color: p.color) : null,
                    onTap: () async {
                      Navigator.pop(context);
                      setState(() {
                        _currentResult = _currentResult.copyWith(profileId: p.id);
                      });
                      await DatabaseService.updateMedicineProfile(_currentResult.id, p.id);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _ttsService.stop();
    _tabController.dispose();
    super.dispose();
  }

  void _shareResult() {
    final res = _currentResult;
    final isSinhalaTab = _tabController.index == 0;
    final data = isSinhalaTab ? res.sinhala : res.english;

    final buffer = StringBuffer();
    buffer.writeln('📋 MedScan AI - Medicine Analysis Report');
    buffer.writeln('=======================================');
    buffer.writeln('🏷️ Brand Name: ${data.brandName}');
    buffer.writeln('🧪 Generic/Active: ${data.genericName}');
    buffer.writeln('⚖️ Strength: ${data.dosageStrength}');
    buffer.writeln('📦 Package Type: ${res.packageType}');
    buffer.writeln('🏭 Manufacturer: ${res.identifiedManufacturer}');
    buffer.writeln('\n🩺 Clinical Uses / භාවිත:');
    for (final use in data.clinicalUses) {
      buffer.writeln(' • $use');
    }
    buffer.writeln('\n💊 Usage Instructions / උපදෙස්:');
    buffer.writeln(data.usageInstructions);
    buffer.writeln('\n⚠️ Side Effects / අතුරු ආබාධ:');
    for (final se in data.sideEffects) {
      buffer.writeln(' • $se');
    }
    buffer.writeln('\n🛡️ Precautions / පූර්වාරක්ෂාවන්:');
    for (final pre in data.precautions) {
      buffer.writeln(' • $pre');
    }
    buffer.writeln('\n🌡️ Storage / ගබඩා කිරීම:');
    buffer.writeln(data.storageGuidelines);

    if (data.unreadableNotice != null && data.unreadableNotice!.isNotEmpty) {
      buffer.writeln('\n🔍 OCR Note:');
      buffer.writeln(data.unreadableNotice);
    }

    buffer.writeln('\n---------------------------------------');
    buffer.writeln('⚠️ Medical Disclaimer: Always consult a licensed doctor or pharmacist before taking any medication.');

    Share.share(buffer.toString(), subject: 'MedScan AI Report - ${data.brandName}');
  }

  Color _getConfidenceColor(String confidence) {
    switch (confidence.toLowerCase()) {
      case 'high':
        return const Color(0xFF2E7D32); // Green
      case 'moderate':
        return const Color(0xFF0288D1); // Blue
      case 'low':
        return const Color(0xFFE65100); // Orange
      default:
        return const Color(0xFFC62828); // Red
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final res = _currentResult;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Analysis Results',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.alarm_add_rounded),
            tooltip: 'Set Dose Reminder (මාත්‍රා මතක් කිරීම්)',
            onPressed: () {
              ReminderDialog.show(
                context,
                medicineName: res.english.brandName,
                isSinhala: _tabController.index == 0,
                medicineId: res.id,
                profileId: res.profileId,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded),
            tooltip: 'View & Export PDF (PDF වාර්තාව)',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PdfReportScreen(
                    result: res,
                    initialIsSinhala: _tabController.index == 0,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: 'Share Report',
            onPressed: _shareResult,
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Done',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Overview Card
                    _buildOverviewHeader(isDark),
                    const SizedBox(height: 10),

                    // Allergy & Health Condition Guard Banner
                    _buildAllergyGuardBanner(isDark),
                    const SizedBox(height: 10),

                    // Phase 5: Expiry & Pill Inventory Card
                    _buildExpiryAndInventoryCard(isDark),
                    const SizedBox(height: 10),

                    // Uncertainty / Unverified Pill Warning + Doctor's Prescription Request
                    if (_isUncertainOrLowConfidence)
                      _buildUncertaintyNotice(isDark),

                    // Material 3 TabBar Container
                    Container(
                      margin: const EdgeInsets.only(top: 8, bottom: 4),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E2828) : const Color(0xFFE8F2F2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: TabBar(
                        controller: _tabController,
                        indicatorSize: TabBarIndicatorSize.tab,
                        labelPadding: EdgeInsets.zero,
                        indicator: BoxDecoration(
                          color: isDark ? const Color(0xFF2563EB) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        labelColor: isDark ? Colors.white : const Color(0xFF2563EB),
                        unselectedLabelColor: isDark ? const Color(0xFF8C9E9E) : const Color(0xFF5A6B6B),
                        tabs: [
                          Tab(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.language_rounded, size: 16),
                                    const SizedBox(width: 6),
                                    Text(
                                      'සිංහල (Sinhala)',
                                      style: AppTheme.sinhalaText(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Tab(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.translate_rounded, size: 16),
                                    const SizedBox(width: 6),
                                    Text(
                                      'English',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Sinhala
            _buildLanguageContent(
              data: res.sinhala,
              isSinhala: true,
              isDark: isDark,
            ),
            // Tab 2: English
            _buildLanguageContent(
              data: res.english,
              isSinhala: false,
              isDark: isDark,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text(
              'Scan Another Medicine',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewHeader(bool isDark) {
    final res = _currentResult;
    final confColor = _getConfidenceColor(res.confidenceRating);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161F20) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF283636) : const Color(0xFFE2EDED),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Image thumbnail or placeholder icon
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: res.imagePath != null && File(res.imagePath!).existsSync()
                ? Image.file(
                    File(res.imagePath!),
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                  )
                : Container(
                    width: 72,
                    height: 72,
                    color: const Color(0xFF2563EB).withValues(alpha: 0.12),
                    child: const Icon(
                      Icons.medication_liquid_rounded,
                      color: Color(0xFF2563EB),
                      size: 36,
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          // Metadata tags & Package type
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: confColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_outlined, size: 13, color: confColor),
                          const SizedBox(width: 4),
                          Text(
                            'Confidence: ${res.confidenceRating}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: confColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0288D1).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          res.packageType,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0288D1),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  res.english.brandName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF191C1C),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Mfr: ${res.identifiedManufacturer}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? const Color(0xFF90A1A1) : const Color(0xFF5A6A6A),
                  ),
                ),
                const SizedBox(height: 6),
                // Phase 7: Assigned Family Member Profile Chip
                Builder(
                  builder: (context) {
                    final assigned = _familyProfiles.firstWhere(
                      (p) => p.id == _currentResult.profileId,
                      orElse: () => FamilyProfile.defaultProfiles.first,
                    );
                    return InkWell(
                      onTap: _showProfileSelectionSheet,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: assigned.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: assigned.color.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(assigned.icon, size: 13, color: assigned.color),
                            const SizedBox(width: 4),
                            Text(
                              '${assigned.nameSi} (${assigned.nameEn})',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: assigned.color,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(Icons.arrow_drop_down, size: 16, color: assigned.color),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllergyGuardBanner(bool isDark) {
    final profile = _assignedProfile;
    final report = AllergyGuardService.evaluate(
      medicine: _currentResult,
      profile: profile,
    );
    final isSinhala = _tabController.index == 0;

    if (report.isUnconfigured) {
      final primary = AppTheme.getPrimary(isDark);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          gradient: AppTheme.getBlockGradient(isDark),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.getBorder(isDark)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: isDark ? 0.2 : 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.health_and_safety_rounded,
                  color: primary, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSinhala
                        ? '${profile.nameSi} සඳහා අසාත්මිකතා ආරක්ෂකය සකසන්න'
                        : 'Enable Allergy Guard for ${profile.nameEn}',
                    style: AppTheme.sinhalaText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.getTextPrimary(isDark),
                    ),
                  ),
                  Text(
                    isSinhala
                        ? 'අසාත්මිකතා / රෝග සටහන් කළ විට අවදානම් ඖෂධ ස්වයංක්‍රීයව හඳුනාගනී'
                        : 'Save allergies or chronic conditions to auto-detect conflicts.',
                    style: AppTheme.sinhalaText(
                      fontSize: 10.5,
                      color: AppTheme.getTextSecondary(isDark),
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: _openAllergyGuardEditor,
              child: Text(
                isSinhala ? 'සකසන්න' : 'Set Up',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  color: primary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (report.isSafe) {
      const safeColor = Color(0xFF16A34A);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: safeColor.withValues(alpha: isDark ? 0.16 : 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: safeColor.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.verified_user_rounded, color: safeColor, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSinhala
                        ? 'ආරක්ෂිතයි • ${profile.nameSi} ගේ අසාත්මිකතා සමඟ ගැටුමක් නැත'
                        : 'Profile Safe • No conflicts for ${profile.nameEn}',
                    style: AppTheme.sinhalaText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: safeColor,
                    ),
                  ),
                  Text(
                    'Checked against ${profile.allergies.length} allergies & ${profile.conditions.length} conditions',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5,
                      color: AppTheme.getTextSecondary(isDark),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Edit Profile Guard',
              icon: Icon(Icons.tune_rounded,
                  size: 18, color: AppTheme.getPrimary(isDark)),
              onPressed: _openAllergyGuardEditor,
            ),
          ],
        ),
      );
    }

    // Critical or Caution Conflict Banner (High-visibility RED / Crimson)
    final alertColor = report.isCritical
        ? const Color(0xFFDC2626)
        : const Color(0xFFD97706);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: alertColor.withValues(alpha: isDark ? 0.22 : 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: alertColor, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: alertColor.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: alertColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.gpp_bad_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.isCritical
                          ? '🚨 HIGH-RISK PROFILE WARNING'
                          : '⚠️ HEALTH CONDITION CAUTION',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: alertColor,
                        letterSpacing: 0.3,
                      ),
                    ),
                    Text(
                      '${profile.nameSi} (${profile.nameEn}) සඳහා අවදානම් ගැටුම් ${report.matches.length}ක් හමුවිය!',
                      style: AppTheme.sinhalaText(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.getTextPrimary(isDark),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _openAllergyGuardEditor,
                child: Text(
                  'Edit',
                  style: TextStyle(
                    color: alertColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...report.matches.map(
            (match) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.25)
                    : Colors.white.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: alertColor.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSinhala ? match.titleSi : match.titleEn,
                    style: AppTheme.sinhalaText(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: alertColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isSinhala ? match.explanationSi : match.explanationEn,
                    style: AppTheme.sinhalaText(
                      fontSize: 11.5,
                      height: 1.4,
                      color: AppTheme.getTextPrimary(isDark),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpiryAndInventoryCard(bool isDark) {
    final isSinhala = _tabController.index == 0;
    final expDate = _currentResult.expiryDate;
    final isExp = _currentResult.isExpired;
    final days = _currentResult.daysUntilExpiry;
    final batchNo = _currentResult.batchNumber;

    Color badgeColor;
    IconData badgeIcon;
    String badgeText;

    if (expDate == null || expDate.trim().isEmpty) {
      badgeColor = Colors.grey;
      badgeIcon = Icons.help_outline_rounded;
      badgeText = isSinhala ? 'කල් ඉකුත්වීමේ දිනය හඳුනාගෙන නැත' : 'EXP: Not visible on packaging';
    } else if (isExp) {
      badgeColor = const Color(0xFFD32F2F);
      badgeIcon = Icons.error_outline_rounded;
      badgeText = _currentResult.getExpiryStatusString(isSinhala: isSinhala);
    } else if (days != null && days <= 30) {
      badgeColor = const Color(0xFFF57C00);
      badgeIcon = Icons.warning_amber_rounded;
      badgeText = _currentResult.getExpiryStatusString(isSinhala: isSinhala);
    } else {
      badgeColor = const Color(0xFF2E7D32);
      badgeIcon = Icons.check_circle_outline_rounded;
      badgeText = _currentResult.getExpiryStatusString(isSinhala: isSinhala);
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161F20) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isExp 
              ? Colors.redAccent.withValues(alpha: 0.5) 
              : (days != null && days <= 30 
                  ? Colors.orangeAccent.withValues(alpha: 0.5) 
                  : (isDark ? const Color(0xFF283636) : const Color(0xFFE2EDED))),
          width: isExp || (days != null && days <= 30) ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Expiry & Batch Number
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Expiry Section
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(badgeIcon, size: 16, color: badgeColor),
                        const SizedBox(width: 6),
                        Text(
                          isSinhala ? 'කල් ඉකුත්වීමේ තත්ත්වය' : 'Expiry Status',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: badgeColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: badgeColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Batch No Badge
              if (batchNo != null && batchNo.trim().isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF202C2C) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? const Color(0xFF334444) : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Batch / B.No',
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark ? const Color(0xFF90A1A1) : const Color(0xFF64748B),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        batchNo,
                        style: GoogleFonts.firaCode(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1),
          ),

          // Row 2: Pill Inventory Counter & Refill Alarm
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.inventory_2_outlined, color: Color(0xFF2563EB), size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSinhala ? 'පෙති ගණන (Pill Inventory)' : 'Pill Inventory',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF191C1C),
                      ),
                    ),
                    Text(
                      _pillCount <= 2
                          ? (isSinhala ? '⚠️ තොග අවසන් වෙමින් පවතී!' : '⚠️ Low Stock - Refill!')
                          : (isSinhala ? 'ඉතිරිව ඇති පෙති ප්‍රමාණය' : 'Remaining in blister pack'),
                      style: TextStyle(
                        fontSize: 11,
                        color: _pillCount <= 2 ? Colors.redAccent : (isDark ? const Color(0xFF8C9E9E) : const Color(0xFF64748B)),
                        fontWeight: _pillCount <= 2 ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),

              // Pill Counter controls
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF202C2C) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _pillCount <= 2 
                        ? Colors.redAccent.withValues(alpha: 0.4) 
                        : (isDark ? const Color(0xFF334444) : const Color(0xFFCBD5E1)),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Decrement (-1 Dose)
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, size: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      constraints: const BoxConstraints(),
                      tooltip: 'Take 1 Pill (පෙත්තක් බිව්වා)',
                      color: Colors.redAccent,
                      onPressed: _pillCount > 0 ? () => _updatePillCount(_pillCount - 1) : null,
                    ),
                    // Current Count (tap to edit)
                    InkWell(
                      onTap: _showSetPillCountDialog,
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Text(
                          '$_pillCount',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: _pillCount <= 2 ? Colors.redAccent : (isDark ? Colors.white : const Color(0xFF2563EB)),
                          ),
                        ),
                      ),
                    ),
                    // Increment (+1)
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      constraints: const BoxConstraints(),
                      tooltip: 'Add 1 Pill',
                      color: const Color(0xFF2563EB),
                      onPressed: () => _updatePillCount(_pillCount + 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUncertaintyNotice(bool isDark) {
    final btnColor = AppTheme.getButtonColor(isDark);
    const dangerColor = Color(0xFFDC2626);
    final isSi = _tabController.index == 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: dangerColor.withValues(alpha: isDark ? 0.2 : 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: dangerColor, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: dangerColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSi
                          ? '⚠️ පෙත්ත 100% තහවුරු කළ නොහැක'
                          : '⚠️ Pill Not 100% Confirmed',
                      style: (isSi
                              ? AppTheme.sinhalaText(
                                  fontWeight: FontWeight.w800)
                              : GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w800))
                          .copyWith(
                        fontSize: 12.5,
                        color: dangerColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isSi
                          ? 'මෙම ඖෂධය/පෙත්ත ඡායාරූපයෙන් පමණක් 100% නිවැරදිව හඳුනාගැනීමට අපහසුයි. සැක සහිත පෙති කිසිවිටෙකත් තහවුරු නොකර ගැනීමෙන් වළකින්න!\nකරුණාකර මෙයට අදාළ වෛද්‍ය බෙහෙත් තුණ්ඩුව ලබා දෙන්න — අපි බෙහෙත් තුණ්ඩුව කියවා මෙම පෙත්ත නිවැරදිව හඳුනාගෙන සියලු විස්තර ලබා දෙන්නම්.'
                          : 'This pill/medicine cannot be 100% verified from the photo alone. Never take an unconfirmed tablet!\nPlease upload the related Doctor\'s Prescription — we will read the prescription and cross-match your pill safely.',
                      style: (isSi
                              ? AppTheme.sinhalaText()
                              : GoogleFonts.plusJakartaSans())
                          .copyWith(
                        fontSize: 11.5,
                        color: AppTheme.getTextPrimary(isDark),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isVerifyingPrescription)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isSi
                          ? 'බෙහෙත් තුණ්ඩුව කියවා පෙත්ත ගලපමින් පවතී...'
                          : 'Reading prescription & matching pill...',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: btnColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () =>
                        _verifyWithPrescription(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_rounded, size: 17),
                    label: Text(
                      isSi ? 'බෙහෙත් තුණ්ඩුව ගන්න' : 'Scan Prescription',
                      style: (isSi
                              ? AppTheme.sinhalaText(
                                  fontWeight: FontWeight.w700)
                              : GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700))
                          .copyWith(fontSize: 11.5),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () =>
                        _verifyWithPrescription(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded, size: 17),
                    label: Text(
                      isSi ? 'ගැලරියෙන් දෙන්න' : 'Upload Rx',
                      style: (isSi
                              ? AppTheme.sinhalaText(
                                  fontWeight: FontWeight.w700)
                              : GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700))
                          .copyWith(fontSize: 11.5),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildLanguageContent({
    required MedicineLanguageData data,
    required bool isSinhala,
    required bool isDark,
  }) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // 1. Prominent Medical Disclaimer Banner
        MedicalDisclaimerBanner(isSinhala: isSinhala),

        // 2. Voice Reader (Text-to-Speech) Audio Bar
        _buildVoiceReaderBar(data: data, isSinhala: isSinhala, isDark: isDark),

        // 3. Unreadable / OCR Notice Card (if any text was blurry or obscured)
        if (data.unreadableNotice != null && data.unreadableNotice!.trim().isNotEmpty)
          MedicineDetailCard(
            title: isSinhala ? 'ලේබල කියවීමේ සටහන (OCR Clarification)' : 'Label Readability Notice',
            icon: Icons.visibility_off_outlined,
            accentColor: const Color(0xFFE65100),
            isSinhala: isSinhala,
            contentText: data.unreadableNotice,
            badgeText: isSinhala ? 'අවධානය' : 'Notice',
          ),

        // 3. Brand & Active Ingredients Card
        MedicineDetailCard(
          title: isSinhala ? 'වෙළඳ නාමය සහ ක්‍රියාකාරී ද්‍රව්‍ය' : 'Brand & Active Ingredients',
          icon: Icons.medication_rounded,
          accentColor: const Color(0xFF2563EB),
          isSinhala: isSinhala,
          badgeText: isSinhala ? 'මූලික තොරතුරු' : 'Core Details',
          customContent: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoRow(
                label: isSinhala ? 'වෙළඳ නාමය (Brand):' : 'Brand Name:',
                value: data.brandName,
                isHighlight: true,
                isSinhala: isSinhala,
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildInfoRow(
                label: isSinhala ? 'ක්‍රියාකාරී රසායනික (Active):' : 'Active Generic:',
                value: data.genericName,
                isSinhala: isSinhala,
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildInfoRow(
                label: isSinhala ? 'මාත්‍රාව සහ ප්‍රබලතාව (Strength):' : 'Dosage Strength:',
                value: data.dosageStrength,
                isSinhala: isSinhala,
                isDark: isDark,
              ),
            ],
          ),
        ),

        // Phase 8.1: SPC / Rajya Osu Sala Generic Alternative Card
        if (data.spcGenericAlternative != null && data.spcGenericAlternative!.trim().isNotEmpty)
          MedicineDetailCard(
            title: isSinhala 
                ? 'රාජ්‍ය ඔසු සල / SPC ලාභදායී ආදේශක (Generic Alternative)' 
                : 'Rajya Osu Sala / SPC Generic Alternative',
            icon: Icons.local_pharmacy_rounded,
            accentColor: const Color(0xFF2E7D32),
            isSinhala: isSinhala,
            badgeText: isSinhala ? 'ලාභදායී ආදේශක' : 'Affordable SPC',
            customContent: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF2E7D32).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded, color: Color(0xFF2E7D32), size: 26),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.spcGenericAlternative!,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF1B5E20),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isSinhala 
                              ? 'රාජ්‍ය ඖෂධ නීතිගත සංස්ථාව (SPC) මඟින් සහතික කළ ගුණාත්මක, අඩුමිල විකල්පයකි.'
                              : 'State Pharmaceuticals Corporation (SPC) certified affordable generic equivalent.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark ? const Color(0xFFA5D6A7) : const Color(0xFF2E7D32),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

        // 4. Clinical Uses / Indications
        MedicineDetailCard(
          title: isSinhala ? 'භාවිතය සඳහා රෝග තත්ත්ව (Clinical Uses)' : 'Clinical Indications & Uses',
          icon: Icons.healing_rounded,
          accentColor: const Color(0xFF0288D1),
          isSinhala: isSinhala,
          bulletPoints: data.clinicalUses,
        ),

        // Phase 8.2: Food & Beverage Contraindication Badges
        if (data.dietaryWarnings.isNotEmpty)
          MedicineDetailCard(
            title: isSinhala 
                ? 'ආහාර සහ පාන වර්ග අවවාද (Food & Drink Warnings)' 
                : 'Dietary & Beverage Contraindications',
            icon: Icons.no_food_rounded,
            accentColor: const Color(0xFFD84315),
            isSinhala: isSinhala,
            badgeText: isSinhala ? 'ආහාර අවවාද' : 'Dietary Alert',
            bulletPoints: data.dietaryWarnings,
          ),

        // 5. Usage Instructions
        MedicineDetailCard(
          title: isSinhala ? 'භාවිතය සඳහා උපදෙස් (Usage Instructions)' : 'General Usage Instructions',
          icon: Icons.schedule_rounded,
          accentColor: const Color(0xFF00796B),
          isSinhala: isSinhala,
          contentText: data.usageInstructions,
        ),

        // 6. Side Effects
        MedicineDetailCard(
          title: isSinhala ? 'හැකියාවක් ඇති අතුරු ආබාධ (Side Effects)' : 'Potential Side Effects',
          icon: Icons.error_outline_rounded,
          accentColor: const Color(0xFFE65100),
          isSinhala: isSinhala,
          bulletPoints: data.sideEffects,
        ),

        // 7. Precautions & Warnings
        MedicineDetailCard(
          title: isSinhala ? 'පූර්වාරක්ෂාවන් සහ අනතුරු ඇඟවීම් (Precautions)' : 'Precautions & Warnings',
          icon: Icons.shield_outlined,
          accentColor: const Color(0xFFC62828),
          isSinhala: isSinhala,
          bulletPoints: data.precautions,
        ),

        // 8. Storage Guidelines
        MedicineDetailCard(
          title: isSinhala ? 'ගබඩා කිරීමේ උපදෙස් (Storage Guidelines)' : 'Proper Storage Guidelines',
          icon: Icons.thermostat_outlined,
          accentColor: const Color(0xFF5E35B1),
          isSinhala: isSinhala,
          contentText: data.storageGuidelines,
        ),

        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildInfoRow({
    required String label,
    required String value,
    required bool isSinhala,
    required bool isDark,
    bool isHighlight = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFF8C9E9E) : const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: (isSinhala
                  ? AppTheme.sinhalaText(
                      fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
                    )
                  : GoogleFonts.plusJakartaSans(
                      fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
                    ))
              .copyWith(
            fontSize: isHighlight ? 16 : 14,
            color: isHighlight
                ? (isDark ? const Color(0xFF80DEEA) : const Color(0xFF2563EB))
                : (isDark ? Colors.white : const Color(0xFF1E293B)),
          ),
        ),
      ],
    );
  }

  Widget _buildVoiceReaderBar({
    required MedicineLanguageData data,
    required bool isSinhala,
    required bool isDark,
  }) {
    final isPlaying = _ttsService.state == TtsState.playing;

    final speechBuffer = StringBuffer();
    if (isSinhala) {
      speechBuffer.write('ඖෂධයේ නම: ${data.brandName}. ');
      speechBuffer.write('ක්‍රියාකාරී රසායනික ද්‍රව්‍ය: ${data.genericName}. ');
      speechBuffer.write('මාත්‍රාව: ${data.dosageStrength}. ');
      speechBuffer.write('භාවිතය සඳහා උපදෙස්: ${data.usageInstructions}. ');
      if (data.precautions.isNotEmpty) {
        speechBuffer.write('පූර්වාරක්ෂාවන්: ${data.precautions.join(", ")}. ');
      }
    } else {
      speechBuffer.write('Medicine: ${data.brandName}. ');
      speechBuffer.write('Active generic: ${data.genericName}, ${data.dosageStrength}. ');
      speechBuffer.write('Instructions: ${data.usageInstructions}. ');
      if (data.precautions.isNotEmpty) {
        speechBuffer.write('Precautions: ${data.precautions.join(", ")}. ');
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF142424) : const Color(0xFFE0F2F1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF2563EB) : const Color(0xFF80CBC4),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFF2563EB),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: Icon(
                isPlaying ? Icons.stop_rounded : Icons.volume_up_rounded,
                size: 20,
                color: Colors.white,
              ),
              onPressed: () async {
                if (isPlaying) {
                  await _ttsService.stop();
                } else {
                  final notice = await _ttsService.speak(
                    text: speechBuffer.toString(),
                    isSinhala: isSinhala,
                  );
                  if (notice != null && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          notice,
                          style: AppTheme.sinhalaText(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                        backgroundColor: const Color(0xFF2563EB),
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 6),
                      ),
                    );
                  }
                }
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPlaying
                      ? (isSinhala ? 'හඬින් කියවමින් පවතී...' : 'Reading aloud...')
                      : (isSinhala ? 'හඬින් අසන්න (Audio Voice Reader)' : 'Audio Voice Reader'),
                  style: (isSinhala
                          ? AppTheme.sinhalaText(fontWeight: FontWeight.bold)
                          : GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold))
                      .copyWith(
                    fontSize: 13,
                    color: isDark ? Colors.white : const Color(0xFF004D40),
                  ),
                ),
                Text(
                  isPlaying
                      ? (isSinhala ? 'නැවැත්වීමට Stop ඔබන්න' : 'Tap stop to pause')
                      : (isSinhala ? 'විස්තරය ශ්‍රවණය කිරීමට Play ඔබන්න' : 'Listen to instructions aloud'),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? const Color(0xFF80CBC4) : const Color(0xFF2563EB),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
