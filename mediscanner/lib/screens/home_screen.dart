import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../models/dose_reminder.dart';
import '../models/family_profile.dart';
import '../models/medicine_analysis_result.dart';
import '../models/user_account.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/gemini_service.dart';
import '../services/language_service.dart';
import '../services/notification_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/family_health_profile_sheet.dart';
import '../widgets/medical_terms_onboarding_modal.dart';
import '../widgets/scan_guide_sheet.dart';
import 'account_screen.dart';
import 'emergency_directory_screen.dart';
import 'history_screen.dart';
import 'illness_remedy_screen.dart';
import 'interaction_checker_screen.dart';
import 'pdf_report_screen.dart';
import 'pill_identifier_screen.dart';
import 'prescription_result_screen.dart';
import 'reminders_screen.dart';
import 'result_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  final ScrollController _scrollController = ScrollController();

  bool _isAnalyzing = false;
  String _analysisStatus = '';

  // Live Dashboard Vault State
  List<MedicineAnalysisResult> _savedMedicines = [];
  List<MedicineAnalysisResult> _alertMedicines = [];
  List<TodayDoseItem> _todayDoses = [];
  List<FamilyProfile> _familyProfiles = FamilyProfile.defaultProfiles;
  String _activeScanProfileId = 'self';
  Map<String, int> _profileCounts = {};
  int _alertCount = 0;
  int _tipIndex = 0;

  // Smooth Animations
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _scanLineController;
  late Animation<double> _scanLineAnimation;
  late AnimationController _entranceController;
  late Animation<double> _fadeAnimation;

  static const List<Map<String, String>> _wellnessTips = [
    {
      'titleEn': 'Check Expiry Dates Monthly',
      'titleSi': 'මසකට වරක් කල් ඉකුත්වීමේ දින පරීක්ෂා කරන්න',
      'body': 'Store tablets & syrups away from bathroom humidity and direct sunlight to preserve effectiveness.',
    },
    {
      'titleEn': 'Complete Your Antibiotic Course',
      'titleSi': 'ප්‍රතිජීවක ඖෂධ නියමිත දින ගණන සම්පූර්ණ කරන්න',
      'body': 'Never stop prescribed antibiotics early even if symptoms improve—always follow your doctor\'s schedule.',
    },
    {
      'titleEn': 'Verify Drug Interactions First',
      'titleSi': 'ඖෂධ කිහිපයක් එකවර ගැනීමට පෙර පරීක්ෂා කරන්න',
      'body': 'Use the built-in Drug Interaction Checker before combining new over-the-counter medicines.',
    },
    {
      'titleEn': 'Organize by Family Member',
      'titleSi': 'පවුලේ සාමාජිකයන් අනුව ඖෂධ වෙන්කර තබන්න',
      'body': 'Assign scanned medicines to Myself, Father, Mother, or Child profiles to avoid accidental mix-ups.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _retrieveLostData();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _scanLineAnimation = CurvedAnimation(
      parent: _scanLineController,
      curve: Curves.easeInOutSine,
    );

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    )..forward();
    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      MedicalTermsOnboardingModal.showIfNeeded(context);
    });
  }

  /// Load live SQLite medicine vault stats, today's doses & family profiles safely
  Future<void> _loadDashboardData() async {
    try {
      final profiles = await FamilyProfile.getAllProfiles();
      final activeProfileId = await FamilyProfile.getActiveScanProfileId();
      final meds = await DatabaseService.getAllMedicines();
      final todayDoses = await DatabaseService.getTodayDoses();

      final counts = <String, int>{};
      final alertMeds = <MedicineAnalysisResult>[];
      for (final m in meds) {
        counts[m.profileId] = (counts[m.profileId] ?? 0) + 1;
        final days = m.daysUntilExpiry;
        final hasExpiryAlert = m.isExpired || (days != null && days <= 30);
        final hasLowStock = m.remainingPills != null && m.remainingPills! <= 5;
        if (hasExpiryAlert || hasLowStock) {
          alertMeds.add(m);
        }
      }

      if (mounted) {
        setState(() {
          _familyProfiles = profiles;
          _activeScanProfileId = activeProfileId;
          _savedMedicines = meds;
          _todayDoses = todayDoses;
          _alertMedicines = alertMeds;
          _profileCounts = counts;
          _alertCount = alertMeds.length;
        });
      }
    } catch (_) {
      // Safe fallback when SQLite is unavailable (e.g., widget tests or web)
    }
  }

  Future<void> _openRemindersManager() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const RemindersScreen(),
      ),
    );
    _loadDashboardData();
  }

  Future<void> _openAllergyGuardSheet({String? profileId}) async {
    final updated = await FamilyHealthProfileSheet.show(
      context,
      initialProfileId: profileId ?? _activeScanProfileId,
    );
    if (updated == true) {
      _loadDashboardData();
    }
  }

  Future<void> _toggleDashboardDose(TodayDoseItem item) async {
    final nextTaken = !item.isTakenToday;
    final updatedPills = await DatabaseService.setDoseTaken(
      item.reminder,
      nextTaken,
    );
    await _loadDashboardData();

    if (!mounted) return;
    if (nextTaken && updatedPills != null && updatedPills <= 2) {
      await NotificationService().showRefillAlert(
        medicineName: item.reminder.medicineName,
        remainingPills: updatedPills,
      );
    }
    if (!mounted) return;
    final pillNote =
        updatedPills != null ? ' • $updatedPills pills left' : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor:
            nextTaken ? const Color(0xFF16A34A) : AppTheme.buttonColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          nextTaken
              ? '✓ ${item.reminder.medicineName} marked taken$pillNote'
              : 'Unmarked ${item.reminder.medicineName}$pillNote',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  /// Retrieve photo if Android killed the Activity while camera was open
  Future<void> _retrieveLostData() async {
    try {
      final LostDataResponse response = await _picker.retrieveLostData();
      if (response.isEmpty) return;
      if (response.file != null) {
        _processImageFile(response.file!);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scanLineController.dispose();
    _entranceController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openAccountScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AccountScreen(),
      ),
    );
    _loadDashboardData();
  }

  /// Navigate to Vault/History and refresh dashboard metrics upon return
  Future<void> _openHistoryVault({
    String profileId = 'all',
    bool autoFocusSearch = false,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HistoryScreen(
          initialProfileId: profileId,
          autoFocusSearch: autoFocusSearch,
        ),
      ),
    );
    _loadDashboardData();
  }

  /// Capture image from Camera or Gallery with automatic optimization
  Future<void> _pickAndAnalyzeImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 72,
      );

      if (pickedFile == null) return;
      await _processImageFile(pickedFile);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      _showErrorDialog(e.toString());
    }
  }

  /// Process the medicine photograph through Gemini Multimodal Vision and display results
  Future<void> _processImageFile(XFile pickedFile) async {
    try {
      setState(() {
        _isAnalyzing = true;
        _analysisStatus = 'Preparing medicine photograph...';
      });

      final bytes = await pickedFile.readAsBytes();
      final mimeType =
          pickedFile.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';

      setState(() {
        _analysisStatus = 'Extracting label text with Gemini Vision...';
      });

      final activeProfile = _familyProfiles.firstWhere(
        (p) => p.id == _activeScanProfileId,
        orElse: () => _familyProfiles.first,
      );

      final result = await GeminiService.analyzeMedicineImage(
        imageBytes: bytes,
        mimeType: mimeType,
        localImagePath: pickedFile.path,
        activeProfile: activeProfile,
      );

      setState(() {
        _analysisStatus = 'Formatting bilingual insights (Sinhala & English)...';
      });

      await DatabaseService.insertMedicine(result);

      if (!mounted) return;
      setState(() => _isAnalyzing = false);

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ResultScreen(
            result: result,
            referenceImageBytes: bytes,
          ),
        ),
      );
      _loadDashboardData();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      _showErrorDialog(e.toString());
    }
  }

  /// Start scanning and deciphering a doctor's handwritten prescription
  Future<void> _startPrescriptionScan(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 78,
      );
      if (file == null) return;

      setState(() {
        _isAnalyzing = true;
        _analysisStatus =
            'Deciphering Doctor Handwriting... / බෙහෙත් තිණ්ඩුව කියවමින් පවතී';
      });

      final bytes = await file.readAsBytes();
      final activeProfile = _familyProfiles.firstWhere(
        (p) => p.id == _activeScanProfileId,
        orElse: () => _familyProfiles.first,
      );
      final result = await GeminiService.analyzePrescriptionImage(
        imageBytes: bytes,
        imagePath: file.path,
        activeProfile: activeProfile,
      );

      if (!mounted) return;
      setState(() => _isAnalyzing = false);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PrescriptionResultScreen(result: result),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      _showErrorDialog(e.toString());
    }
  }

  void _showPrescriptionSourceSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.getCard(isDark),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.assignment_outlined,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Scan Doctor Prescription',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'වෛද්‍ය බෙහෙත් තිණ්ඩු ස්කෑන් කරන්න',
                          style: AppTheme.sinhalaText(
                            fontSize: 12,
                            color: AppTheme.getPrimary(isDark),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFDBEAFE),
                    child: Icon(Icons.photo_camera_rounded, color: Color(0xFF2563EB)),
                  ),
                  title: const Text(
                    'Capture with Camera (කැමරාවෙන් ඡායාරූප ගන්න)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                  ),
                  subtitle: const Text('Position full A4/A5 slip in bright light'),
                  onTap: () {
                    Navigator.pop(context);
                    _startPrescriptionScan(ImageSource.camera);
                  },
                ),
                const SizedBox(height: 6),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFDBEAFE),
                    child: Icon(Icons.photo_library_rounded, color: Color(0xFF2563EB)),
                  ),
                  title: const Text(
                    'Choose from Gallery (ගැලරියෙන් තෝරන්න)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                  ),
                  subtitle: const Text('Select existing photo of prescription'),
                  onTap: () {
                    Navigator.pop(context);
                    _startPrescriptionScan(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.error_outline_rounded, color: Colors.redAccent),
            SizedBox(width: 10),
            Text('Scan Notice'),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(fontSize: 14, height: 1.4),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showThemeSelector() {
    final currentMode = ThemeService.themeModeNotifier.value;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.getCard(isDark),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.palette_rounded,
                        color: Color(0xFF2563EB),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Theme Mode',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'වර්ණ මාදිලිය තෝරන්න',
                          style: AppTheme.sinhalaText(
                            fontSize: 11.5,
                            color: AppTheme.getPrimary(isDark),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildThemeOptionTile(
                  title: 'Light Mode (දීප්තිමත් මාදිලිය)',
                  subtitle: 'Light blue, white & purple soft pastel theme',
                  icon: Icons.light_mode_rounded,
                  mode: ThemeMode.light,
                  isSelected: currentMode == ThemeMode.light,
                  isDark: isDark,
                ),
                const SizedBox(height: 8),
                _buildThemeOptionTile(
                  title: 'Dark Mode (අඳුරු මාදිලිය)',
                  subtitle: 'Midnight blue, frosted mist & velvet purple',
                  icon: Icons.dark_mode_rounded,
                  mode: ThemeMode.dark,
                  isSelected: currentMode == ThemeMode.dark,
                  isDark: isDark,
                ),
                const SizedBox(height: 8),
                _buildThemeOptionTile(
                  title: 'System Default (පද්ධතිය අනුව)',
                  subtitle: 'Automatically sync with device appearance',
                  icon: Icons.brightness_auto_rounded,
                  mode: ThemeMode.system,
                  isSelected: currentMode == ThemeMode.system,
                  isDark: isDark,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildThemeOptionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required ThemeMode mode,
    required bool isSelected,
    required bool isDark,
  }) {
    final activeColor = AppTheme.getPrimary(isDark);

    return InkWell(
      onTap: () {
        ThemeService.setThemeMode(mode);
        Navigator.pop(context);
        setState(() {});
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: isDark ? 0.18 : 0.1)
              : AppTheme.getBackground(isDark),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? activeColor : AppTheme.getBorder(isDark),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? activeColor : Colors.grey, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: activeColor, size: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, _, _) => _buildHomeScaffold(context),
    );
  }

  Widget _buildHomeScaffold(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = AppTheme.getBackground(isDark);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: bg,
        extendBody: true,
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? const [
                      Color(0xFF0C1426), // Deep Midnight Blue
                      Color(0xFF111C34), // Indigo Slate
                      Color(0xFF17142E), // Deep Soft Purple
                    ]
                  : const [
                      Color(0xFFF0F7FF), // Light Blue-White
                      Color(0xFFFFFFFF), // Cloud White
                      Color(0xFFF5F0FF), // Soft Purple-White
                      Color(0xFFEEF6FF), // Baby Sky-White
                    ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Stack(
            children: [
            RefreshIndicator(
              color: AppTheme.getPrimary(isDark),
              onRefresh: _loadDashboardData,
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Curved Hero Greeting Header + Overlapping Floating Health KPI Strip
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ValueListenableBuilder<UserAccount?>(
                          valueListenable: AuthService.currentUserNotifier,
                          builder: (context, activeUser, _) {
                            return DashboardHeaderBanner(
                              isDark: isDark,
                              currentThemeMode:
                                  ThemeService.themeModeNotifier.value,
                              currentUser: activeUser,
                              onAccountTap: _openAccountScreen,
                              onThemeModeChanged: (mode) {
                                ThemeService.setThemeMode(mode);
                                setState(() {});
                              },
                              onThemeSettingsTap: _showThemeSelector,
                              onGuideTap: () => ScanGuideSheet.show(context),
                              onEmergencyTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const EmergencyDirectoryScreen(),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                        Positioned(
                          left: 20,
                          right: 20,
                          bottom: -36,
                          child: HealthStatsStrip(
                            isDark: isDark,
                            savedCount: _savedMedicines.length,
                            profileCount: _familyProfiles.length,
                            alertCount: _alertCount,
                            onVaultTap: () => _openHistoryVault(),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 52),

                    // Main Dashboard Body Content
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 820),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Quick Vault Search Bar
                                DashboardSearchBar(
                                  isDark: isDark,
                                  savedCount: _savedMedicines.length,
                                  onTap: () =>
                                      _openHistoryVault(autoFocusSearch: true),
                                ),
                                if (_alertMedicines.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  DashboardSafetyAlertBanner(
                                    isDark: isDark,
                                    alertMedicines: _alertMedicines,
                                    onTap: () => _openHistoryVault(),
                                  ),
                                ],
                                const SizedBox(height: 16),

                                // 2. Signature Interactive AI Scanner Studio Card
                                AiScannerStudioCard(
                                  isDark: isDark,
                                  pulseAnimation: _pulseAnimation,
                                  scanLineAnimation: _scanLineAnimation,
                                  onCameraScan: () =>
                                      _pickAndAnalyzeImage(ImageSource.camera),
                                  onGalleryScan: () =>
                                      _pickAndAnalyzeImage(ImageSource.gallery),
                                ),
                                const SizedBox(height: 12),

                                // 2.2 Specialist Scanner Quick Launch Row: Loose Pill ID + Prescription Reader
                                _buildSpecialistScannerRow(isDark),
                                const SizedBox(height: 12),

                                // 2.3 Featured Mode: Illness Guide, Instant Relief & Sinhala Remedies
                                _buildSinhalaRemedyModeCard(isDark),
                                const SizedBox(height: 18),

                                // 2.5 Interactive Today's Dose Schedule & Adherence Tracker
                                TodayDoseTrackerCard(
                                  isDark: isDark,
                                  todayDoses: _todayDoses,
                                  onToggleDose: _toggleDashboardDose,
                                  onManageTap: _openRemindersManager,
                                ),
                                const SizedBox(height: 24),

                                // 3. Smart Clinical Tools 2x2 Charming Bento Grid
                                _buildSectionHeader(
                                  titleEn: 'Clinical Care Suite',
                                  titleSi: 'විශේෂ සෞඛ්‍ය සේවා',
                                  isDark: isDark,
                                ),
                                const SizedBox(height: 12),
                                _buildBentoToolsGrid(isDark),
                                const SizedBox(height: 24),

                                // 4. Recent Scans Live Showcase Carousel
                                _buildSectionHeader(
                                  titleEn: 'Recent Medicine Vault',
                                  titleSi: 'මෑතකදී ස්කෑන් කළ ඖෂධ',
                                  isDark: isDark,
                                  trailingText: _savedMedicines.isNotEmpty
                                      ? (LanguageService.isSinhala
                                          ? 'සියල්ල (${_savedMedicines.length})'
                                          : 'View All (${_savedMedicines.length})')
                                      : null,
                                  onTrailingTap: () => _openHistoryVault(),
                                ),
                                const SizedBox(height: 12),
                                _buildRecentScansSection(isDark),
                                const SizedBox(height: 24),

                                // 5. Family Medicine Profiles Quick Filter Strip
                                _buildSectionHeader(
                                  titleEn: 'Family Care & Allergy Guard',
                                  titleSi: 'පවුලේ සාමාජිකයන් සහ අසාත්මිකතා ආරක්ෂකය',
                                  isDark: isDark,
                                  trailingText: LanguageService.isSinhala
                                      ? 'සකසන්න'
                                      : 'Edit Guard',
                                  onTrailingTap: () => _openAllergyGuardSheet(),
                                ),
                                const SizedBox(height: 10),
                                _buildFamilyProfilesStrip(isDark),
                                const SizedBox(height: 24),

                                // 6. Supported Formats & Daily Wellness Safety Tip
                                _buildSupportedFormatsStrip(isDark),
                                const SizedBox(height: 14),
                                _buildDailyWellnessTipCard(isDark),

                                // Bottom clearance for Floating Navigation Dock
                                const SizedBox(height: 108),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Loading Overlay during Vision Analysis
            if (_isAnalyzing) _buildAnalyzingOverlay(isDark),
          ],
        ),
        ),
        bottomNavigationBar: FloatingDashboardDock(
          isDark: isDark,
          onHomeTap: () {
            if (_scrollController.hasClients) {
              _scrollController.animateTo(
                0,
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
              );
            }
          },
          onVaultTap: () => _openHistoryVault(),
          onScanTap: () => _pickAndAnalyzeImage(ImageSource.camera),
          onInteractionsTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const InteractionCheckerScreen(),
              ),
            );
          },
          onEmergencyTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const EmergencyDirectoryScreen(),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSpecialistScannerRow(bool isDark) {
    final btnColor = AppTheme.getButtonColor(isDark);
    final isSi = LanguageService.isSinhala;
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              gradient: AppTheme.getBlockGradient(isDark),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.getBorder(isDark), width: 1.2),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const PillIdentifierScreen(),
                    ),
                  );
                  _loadDashboardData();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                          ),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.medication_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isSi ? 'තනි පෙති හඳුනාගැනීම' : 'Loose Pill ID',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: (isSi
                                      ? AppTheme.sinhalaText(
                                          fontWeight: FontWeight.w800)
                                      : GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w800))
                                  .copyWith(
                                fontSize: 12.5,
                                color: AppTheme.getTextPrimary(isDark),
                              ),
                            ),
                            Text(
                              isSi ? 'පෙත්තේ අකුරු හා හැඩයෙන්' : 'Identify by shape & imprint',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: (isSi
                                      ? AppTheme.sinhalaText(
                                          fontWeight: FontWeight.w600)
                                      : GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w600))
                                  .copyWith(
                                fontSize: 10,
                                color: btnColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              gradient: AppTheme.getBlockGradient(isDark),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.getBorder(isDark), width: 1.2),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: _showPrescriptionSourceSheet,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                          ),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.record_voice_over_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isSi ? 'බෙහෙත් තුණ්ඩු කියවීම' : 'Prescription Reader',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: (isSi
                                      ? AppTheme.sinhalaText(
                                          fontWeight: FontWeight.w800)
                                      : GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w800))
                                  .copyWith(
                                fontSize: 12.5,
                                color: AppTheme.getTextPrimary(isDark),
                              ),
                            ),
                            Text(
                              isSi ? 'හඬින් අසන්න + විස්තර' : 'OCR + Voice Read-Aloud',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: (isSi
                                      ? AppTheme.sinhalaText(
                                          fontWeight: FontWeight.w600)
                                      : GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w600))
                                  .copyWith(
                                fontSize: 10,
                                color: btnColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSinhalaRemedyModeCard(bool isDark) {
    final primary = AppTheme.getPrimary(isDark);
    final btnColor = AppTheme.getButtonColor(isDark);
    final isSi = LanguageService.isSinhala;

    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.getBlockGradient(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: btnColor.withValues(alpha: isDark ? 0.45 : 0.35),
          width: 1.25,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFF040814) : const Color(0xFF3B82F6))
                .withValues(alpha: isDark ? 0.28 : 0.08),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const IllnessRemedyScreen(),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.spa_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              isSi
                                  ? 'රෝග විස්තර සහ සිංහල වෙදකම්'
                                  : 'Illness Guide & Sinhala Remedies',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: (isSi
                                      ? AppTheme.sinhalaText(
                                          fontWeight: FontWeight.w800)
                                      : GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w800))
                                  .copyWith(
                                fontSize: 13.5,
                                color: AppTheme.getTextPrimary(isDark),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF16A34A)
                                  .withValues(alpha: isDark ? 0.25 : 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isSi ? 'හෙළ වෙදකම' : 'AYURVEDA',
                              style: (isSi
                                      ? AppTheme.sinhalaText(
                                          fontWeight: FontWeight.w800)
                                      : GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w800))
                                  .copyWith(
                                fontSize: 9,
                                color: isDark
                                    ? const Color(0xFF86EFAC)
                                    : const Color(0xFF15803D),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isSi
                            ? 'ඕනෑම ලෙඩක් ගැන විස්තර, එවෙලෙට සහනය සහ පාරම්පරික සිංහල බෙහෙත්'
                            : 'Learn about any illness with instant relief & authentic herbal remedies',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: (isSi
                                ? AppTheme.sinhalaText(
                                    fontWeight: FontWeight.w600)
                                : GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w500))
                            .copyWith(
                          fontSize: 10.5,
                          color: AppTheme.getTextSecondary(isDark),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_ios_rounded, size: 15, color: primary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String titleEn,
    required String titleSi,
    required bool isDark,
    String? trailingText,
    VoidCallback? onTrailingTap,
  }) {
    final primary = AppTheme.getPrimary(isDark);
    final isSi = LanguageService.isSinhala;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            isSi ? titleSi : titleEn,
            style: isSi
                ? AppTheme.sinhalaText(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.getTextPrimary(isDark),
                    height: 1.45,
                  )
                : GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: AppTheme.getTextPrimary(isDark),
                    letterSpacing: -0.3,
                  ),
          ),
        ),
        if (trailingText != null && onTrailingTap != null)
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: onTrailingTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  trailingText,
                  style: (isSi
                          ? AppTheme.sinhalaText(
                              fontWeight: FontWeight.w700)
                          : GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w700))
                      .copyWith(
                    fontSize: 12,
                    color: primary,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.arrow_forward_ios_rounded, size: 11, color: primary),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildBentoToolsGrid(bool isDark) {
    final totalGuardRules = _familyProfiles.fold<int>(
      0,
      (sum, p) => sum + p.healthGuardCount,
    );
    final takenDoses = _todayDoses.where((d) => d.isTakenToday).length;

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: BentoToolCard(
                  isDark: isDark,
                  titleEn: 'Allergy Guard',
                  titleSi: 'අසාත්මිකතා සහ රෝග ආරක්ෂකය',
                  badgeText:
                      totalGuardRules > 0 ? '$totalGuardRules ACTIVE' : 'SETUP',
                  icon: Icons.health_and_safety_rounded,
                  gradientColors: const [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                  tintLight: const Color(0xFFEEE5FF),
                  tintDark: const Color(0xFF2B1E4D),
                  onTap: () => _openAllergyGuardSheet(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: BentoToolCard(
                  isDark: isDark,
                  titleEn: 'Dose Reminders',
                  titleSi: 'මාත්‍රා කාලසටහන සහ මතක් කිරීම්',
                  badgeText: _todayDoses.isNotEmpty
                      ? '$takenDoses/${_todayDoses.length} TODAY'
                      : 'SCHEDULE',
                  icon: Icons.alarm_on_rounded,
                  gradientColors: const [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                  tintLight: const Color(0xFFECE6FF),
                  tintDark: const Color(0xFF251E4A),
                  onTap: _openRemindersManager,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: BentoToolCard(
                  isDark: isDark,
                  titleEn: 'Prescription OCR',
                  titleSi: 'වෛද්‍ය බෙහෙත් තිණ්ඩු කියවීම',
                  badgeText: 'OCR AI',
                  icon: Icons.assignment_turned_in_rounded,
                  gradientColors: const [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                  tintLight: const Color(0xFFEEE5FF),
                  tintDark: const Color(0xFF2B1E4D),
                  onTap: _showPrescriptionSourceSheet,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: BentoToolCard(
                  isDark: isDark,
                  titleEn: 'Drug Interactions',
                  titleSi: 'බෙහෙත් ගැටුම් පරීක්ෂාව',
                  badgeText: 'SAFETY',
                  icon: Icons.compare_arrows_rounded,
                  gradientColors: const [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                  tintLight: const Color(0xFFECE6FF),
                  tintDark: const Color(0xFF251E4A),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const InteractionCheckerScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: BentoToolCard(
                  isDark: isDark,
                  titleEn: 'Medicine Vault',
                  titleSi: 'සුරැකි ඖෂධ සහ PDF වාර්තා',
                  badgeText: '${_savedMedicines.length} SAVED',
                  icon: Icons.inventory_2_rounded,
                  gradientColors: const [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                  tintLight: const Color(0xFFEDE6FF),
                  tintDark: const Color(0xFF271F4B),
                  onTap: () => _openHistoryVault(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: BentoToolCard(
                  isDark: isDark,
                  titleEn: 'Emergency 1990',
                  titleSi: 'හදිසි ඇමතුම් සහ විෂ තොරතුරු',
                  badgeText: '24/7 SOS',
                  icon: Icons.emergency_rounded,
                  gradientColors: const [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                  tintLight: const Color(0xFFF0E7FF),
                  tintDark: const Color(0xFF291E48),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EmergencyDirectoryScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRecentScansSection(bool isDark) {
    if (_savedMedicines.isEmpty) {
      final primary = AppTheme.getPrimary(isDark);
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: AppTheme.getBlockGradient(isDark),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppTheme.getBorder(isDark),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: isDark ? 0.16 : 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.medical_information_rounded, color: primary, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your Medicine Vault is Ready',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.getTextPrimary(isDark),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Scan your first medicine label to unlock offline history, expiry alerts & clear PDF reports.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      color: AppTheme.getTextSecondary(isDark),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final recent = _savedMedicines.take(6).toList();
    return SizedBox(
      height: 128,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: recent.length,
        itemBuilder: (context, index) {
          final med = recent[index];
          return RecentMedicineCarouselCard(
            isDark: isDark,
            medicine: med,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ResultScreen(result: med),
                ),
              );
              _loadDashboardData();
            },
            onPdfTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PdfReportScreen(result: med),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildFamilyProfilesStrip(bool isDark) {
    return SizedBox(
      height: 70,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: _familyProfiles.length,
        itemBuilder: (context, index) {
          final profile = _familyProfiles[index];
          return FamilyProfileChip(
            isDark: isDark,
            profile: profile,
            medicineCount: _profileCounts[profile.id] ?? 0,
            onTap: () => _openHistoryVault(profileId: profile.id),
            onGuardTap: () => _openAllergyGuardSheet(profileId: profile.id),
          );
        },
      ),
    );
  }

  Widget _buildSupportedFormatsStrip(bool isDark) {
    final primary = AppTheme.getPrimary(isDark);
    final types = [
      {'icon': Icons.medication_rounded, 'en': 'Tablets', 'si': 'පෙති'},
      {'icon': Icons.view_column_rounded, 'en': 'Blisters', 'si': 'බිබිලි තීරු'},
      {'icon': Icons.vaccines_outlined, 'en': 'Syrups', 'si': 'සිරප්'},
      {'icon': Icons.healing_outlined, 'en': 'Ointments', 'si': 'ආලේපන'},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.getBlockGradient(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.getBorder(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_outline_rounded, size: 16, color: primary),
              const SizedBox(width: 6),
              Text(
                LanguageService.isSinhala
                    ? 'හඳුනාගත හැකි ඖෂධ වර්ග'
                    : 'Supported Medicine Formats',
                style: (LanguageService.isSinhala
                        ? AppTheme.sinhalaText(
                            fontWeight: FontWeight.w700)
                        : GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w700))
                    .copyWith(
                  fontSize: 12.5,
                  color: AppTheme.getTextPrimary(isDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: types.map((item) {
              final isSi = LanguageService.isSinhala;
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: isDark ? 0.14 : 0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        item['icon'] as IconData,
                        color: primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      (isSi ? item['si'] : item['en']) as String,
                      style: (isSi
                              ? AppTheme.sinhalaText(
                                  fontWeight: FontWeight.w700)
                              : GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700))
                          .copyWith(
                        fontSize: 11,
                        color: AppTheme.getTextPrimary(isDark),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyWellnessTipCard(bool isDark) {
    final tip = _wellnessTips[_tipIndex % _wellnessTips.length];
    final accent = isDark ? const Color(0xFFA78BFA) : const Color(0xFF6D28D9);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.getBlockGradient(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.getBorder(isDark),
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.2 : 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.tips_and_updates_rounded, color: accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'DAILY SAFETY TIP',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: accent,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        setState(() {
                          _tipIndex = (_tipIndex + 1) % _wellnessTips.length;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Next',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, size: 15, color: accent),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  LanguageService.isSinhala ? tip['titleSi']! : tip['titleEn']!,
                  style: (LanguageService.isSinhala
                          ? AppTheme.sinhalaText(
                              fontWeight: FontWeight.w800)
                          : GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800))
                      .copyWith(
                    fontSize: 13.5,
                    color: AppTheme.getTextPrimary(isDark),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tip['body']!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: AppTheme.getTextSecondary(isDark),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyzingOverlay(bool isDark) {
    final primary = AppTheme.getPrimary(isDark);

    return Container(
      color: Colors.black.withValues(alpha: 0.68),
      width: double.infinity,
      height: double.infinity,
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 30),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppTheme.getCard(isDark),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: primary.withValues(alpha: 0.3),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.32),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: CircularProgressIndicator(
                  strokeWidth: 3.5,
                  valueColor: AlwaysStoppedAnimation<Color>(primary),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Analyzing Medicine Label',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.getTextPrimary(isDark),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _analysisStatus,
                textAlign: TextAlign.center,
                style: AppTheme.sinhalaText(
                  fontSize: 13,
                  color: AppTheme.getTextSecondary(isDark),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Powered by Google Gemini Multimodal Vision',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
