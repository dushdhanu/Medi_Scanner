import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../models/family_profile.dart';
import '../models/medicine_analysis_result.dart';
import '../services/api_key_service.dart';
import '../services/database_service.dart';
import '../services/gemini_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../widgets/api_key_modal.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/medical_terms_onboarding_modal.dart';
import '../widgets/scan_guide_sheet.dart';
import 'emergency_directory_screen.dart';
import 'history_screen.dart';
import 'interaction_checker_screen.dart';
import 'pdf_report_screen.dart';
import 'prescription_result_screen.dart';
import 'result_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  final ScrollController _scrollController = ScrollController();

  bool _hasApiKey = false;
  bool _isAnalyzing = false;
  String _analysisStatus = '';

  // Live Dashboard Vault State
  List<MedicineAnalysisResult> _savedMedicines = [];
  List<MedicineAnalysisResult> _alertMedicines = [];
  List<FamilyProfile> _familyProfiles = FamilyProfile.defaultProfiles;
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
    _checkApiKey();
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

  /// Load live SQLite medicine vault stats, recent scans & family profiles safely
  Future<void> _loadDashboardData() async {
    try {
      final profiles = await FamilyProfile.getAllProfiles();
      final meds = await DatabaseService.getAllMedicines();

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
          _savedMedicines = meds;
          _alertMedicines = alertMeds;
          _profileCounts = counts;
          _alertCount = alertMeds.length;
        });
      }
    } catch (_) {
      // Safe fallback when SQLite is unavailable (e.g., widget tests or web)
    }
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

  Future<void> _checkApiKey() async {
    try {
      final hasKey = await ApiKeyService.hasApiKey();
      if (mounted) {
        setState(() => _hasApiKey = hasKey);
      }
    } catch (_) {}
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
    if (!_hasApiKey) {
      final proceed = await _showApiKeyRequiredPrompt();
      if (!proceed) return;
    }

    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1400,
        maxHeight: 1400,
        imageQuality: 80,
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

      final result = await GeminiService.analyzeMedicineImage(
        imageBytes: bytes,
        mimeType: mimeType,
        localImagePath: pickedFile.path,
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
          builder: (context) => ResultScreen(result: result),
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
    if (!_hasApiKey) {
      final proceed = await _showApiKeyRequiredPrompt();
      if (!proceed) return;
    }

    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 90,
      );
      if (file == null) return;

      setState(() {
        _isAnalyzing = true;
        _analysisStatus =
            'Deciphering Doctor Handwriting... / බෙහෙත් තිණ්ඩුව කියවමින් පවතී';
      });

      final bytes = await file.readAsBytes();
      final result = await GeminiService.analyzePrescriptionImage(
        imageBytes: bytes,
        imagePath: file.path,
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
                          colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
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
                          style: GoogleFonts.notoSansSinhala(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFFC4B5FD)
                                : const Color(0xFF6D28D9),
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
                    backgroundColor: Color(0xFFEDE9FE),
                    child: Icon(Icons.photo_camera_rounded, color: Color(0xFF6D28D9)),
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
                    backgroundColor: Color(0xFFEDE9FE),
                    child: Icon(Icons.photo_library_rounded, color: Color(0xFF6D28D9)),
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

  Future<bool> _showApiKeyRequiredPrompt() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.key_rounded, color: Color(0xFF00696B)),
            SizedBox(width: 8),
            Text('API Key Needed'),
          ],
        ),
        content: const Text(
          'To scan medicine labels using the Google Gemini Vision API, please provide your free API key from Google AI Studio.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00696B),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context, true);
              ApiKeyModal.show(context, onKeySaved: _checkApiKey);
            },
            child: const Text('Set Up Key'),
          ),
        ],
      ),
    );

    return result ?? false;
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
          if (message.contains('API key'))
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                ApiKeyModal.show(context, onKeySaved: _checkApiKey);
              },
              child: const Text('Configure API Key'),
            ),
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
                        color: const Color(0xFF00696B).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.palette_rounded,
                        color: Color(0xFF00696B),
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
                          style: GoogleFonts.notoSansSinhala(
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
                  subtitle: 'Soft pearl mist & serene ocean teal — eye-friendly',
                  icon: Icons.light_mode_rounded,
                  mode: ThemeMode.light,
                  isSelected: currentMode == ThemeMode.light,
                  isDark: isDark,
                ),
                const SizedBox(height: 8),
                _buildThemeOptionTile(
                  title: 'Dark Mode (අඳුරු මාදිලිය)',
                  subtitle: 'Velvet midnight slate & soothing ocean sky',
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = AppTheme.getBackground(isDark);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: bg,
        extendBody: true,
        body: Stack(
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
                        DashboardHeaderBanner(
                          isDark: isDark,
                          hasApiKey: _hasApiKey,
                          currentThemeMode: ThemeService.themeModeNotifier.value,
                          onApiKeyTap: () =>
                              ApiKeyModal.show(context, onKeySaved: _checkApiKey),
                          onThemeTap: _showThemeSelector,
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
                                      ? 'View All (${_savedMedicines.length})'
                                      : null,
                                  onTrailingTap: () => _openHistoryVault(),
                                ),
                                const SizedBox(height: 12),
                                _buildRecentScansSection(isDark),
                                const SizedBox(height: 24),

                                // 5. Family Medicine Profiles Quick Filter Strip
                                _buildSectionHeader(
                                  titleEn: 'Family Care Profiles',
                                  titleSi: 'පවුලේ සාමාජිකයන්',
                                  isDark: isDark,
                                  trailingText: 'Manage',
                                  onTrailingTap: () => _openHistoryVault(),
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

  Widget _buildSectionHeader({
    required String titleEn,
    required String titleSi,
    required bool isDark,
    String? trailingText,
    VoidCallback? onTrailingTap,
  }) {
    final primary = AppTheme.getPrimary(isDark);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titleEn,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.getTextPrimary(isDark),
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                titleSi,
                style: GoogleFonts.notoSansSinhala(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: primary,
                ),
              ),
            ],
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
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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
    return Column(
      children: [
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
                  gradientColors: const [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
                  tintLight: const Color(0xFFF6F4FF),
                  tintDark: const Color(0xFF211F38),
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
                  gradientColors: const [Color(0xFF0EA5E9), Color(0xFF0284C7)],
                  tintLight: const Color(0xFFF0F7FF),
                  tintDark: const Color(0xFF19283D),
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
                  gradientColors: const [Color(0xFF14B8A6), Color(0xFF0F766E)],
                  tintLight: const Color(0xFFF0FDFA),
                  tintDark: const Color(0xFF172C35),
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
                  gradientColors: const [Color(0xFFF43F5E), Color(0xFFE11D48)],
                  tintLight: const Color(0xFFFFF1F3),
                  tintDark: const Color(0xFF2D1E2B),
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
          color: AppTheme.getCard(isDark),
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
      height: 114,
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
      height: 58,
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
        color: AppTheme.getCard(isDark),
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
                'Supported Formats • හඳුනාගත හැකි වර්ග',
                style: GoogleFonts.notoSansSinhala(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.getTextPrimary(isDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: types.map((item) {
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
                      item['en'] as String,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.getTextPrimary(isDark),
                      ),
                    ),
                    Text(
                      item['si'] as String,
                      style: GoogleFonts.notoSansSinhala(
                        fontSize: 9.5,
                        color: AppTheme.getTextSecondary(isDark),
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
    final accent = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF252436), Color(0xFF1E293B)]
              : const [Color(0xFFFFFBEB), Color(0xFFFEF6DC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.3 : 0.35),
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
                  tip['titleEn']!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.getTextPrimary(isDark),
                  ),
                ),
                Text(
                  tip['titleSi']!,
                  style: GoogleFonts.notoSansSinhala(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: accent,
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
                style: GoogleFonts.notoSansSinhala(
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
