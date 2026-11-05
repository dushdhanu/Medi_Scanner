import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_key_service.dart';
import '../services/database_service.dart';
import '../services/gemini_service.dart';
import '../services/theme_service.dart';
import '../widgets/api_key_modal.dart';
import '../widgets/medical_terms_onboarding_modal.dart';
import '../widgets/scan_guide_sheet.dart';
import 'emergency_directory_screen.dart';
import 'history_screen.dart';
import 'interaction_checker_screen.dart';
import 'prescription_result_screen.dart';
import 'result_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  bool _hasApiKey = false;
  bool _isAnalyzing = false;
  String _analysisStatus = '';
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _checkApiKey();
    _retrieveLostData();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      MedicalTermsOnboardingModal.showIfNeeded(context);
    });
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
    super.dispose();
  }

  Future<void> _checkApiKey() async {
    final hasKey = await ApiKeyService.hasApiKey();
    setState(() => _hasApiKey = hasKey);
  }

  /// Capture image from Camera or Gallery with automatic optimization
  Future<void> _pickAndAnalyzeImage(ImageSource source) async {
    // If no API key configured, prompt the user first
    if (!_hasApiKey) {
      final proceed = await _showApiKeyRequiredPrompt();
      if (!proceed) return;
    }

    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1400, // Balanced for fast upload & crisp OCR
        maxHeight: 1400,
        imageQuality: 80,
      );

      if (pickedFile == null) return; // User cancelled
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
      final mimeType = pickedFile.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';

      setState(() {
        _analysisStatus = 'Extracting label text with Gemini Vision...';
      });

      // Analyze with Gemini Multimodal Vision API
      final result = await GeminiService.analyzeMedicineImage(
        imageBytes: bytes,
        mimeType: mimeType,
        localImagePath: pickedFile.path,
      );

      setState(() {
        _analysisStatus = 'Formatting bilingual insights (Sinhala & English)...';
      });

      // Persist to phone local SQLite database
      await DatabaseService.insertMedicine(result);

      if (!mounted) return;
      setState(() => _isAnalyzing = false);

      // Open Result Screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ResultScreen(result: result),
        ),
      );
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
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 90,
      );
      if (file == null) return;

      setState(() {
        _isAnalyzing = true;
        _analysisStatus = 'Deciphering Doctor Handwriting... / බෙහෙත් තිණ්ඩුව කියවමින් පවතී';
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
    showModalBottomSheet(
      context: context,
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
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6750A4).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.assignment_outlined, color: Color(0xFF6750A4), size: 24),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Scan Doctor Prescription',
                          style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'වෛද්‍ය බෙහෙත් තිණ්ඩු ස්කෑන් කරන්න',
                          style: GoogleFonts.notoSansSinhala(fontSize: 12, color: const Color(0xFF6750A4), fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE8DEF8),
                    child: Icon(Icons.photo_camera_rounded, color: Color(0xFF6750A4)),
                  ),
                  title: const Text('Capture with Camera (කැමරාවෙන් ඡායාරූප ගන්න)', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Position full A4/A5 slip in bright light'),
                  onTap: () {
                    Navigator.pop(context);
                    _startPrescriptionScan(ImageSource.camera);
                  },
                ),
                const SizedBox(height: 4),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE8DEF8),
                    child: Icon(Icons.photo_library_rounded, color: Color(0xFF6750A4)),
                  ),
                  title: const Text('Choose from Gallery (ගැලරියෙන් තෝරන්න)', style: TextStyle(fontWeight: FontWeight.bold)),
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
      backgroundColor: isDark ? const Color(0xFF131F22) : Colors.white,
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
                      child: const Icon(Icons.palette_rounded, color: Color(0xFF00696B), size: 22),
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
                            color: const Color(0xFF00696B),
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
                  subtitle: 'Crisp clinical white & deep medical teal',
                  icon: Icons.light_mode_rounded,
                  mode: ThemeMode.light,
                  isSelected: currentMode == ThemeMode.light,
                  isDark: isDark,
                ),
                const SizedBox(height: 8),
                _buildThemeOptionTile(
                  title: 'Dark Mode (අඳුරු මාදිලිය)',
                  subtitle: 'Deep midnight slate & luminous mint',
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
    final activeColor = isDark ? const Color(0xFF2DD4BF) : const Color(0xFF00696B);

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
              ? activeColor.withValues(alpha: isDark ? 0.2 : 0.1)
              : (isDark ? const Color(0xFF0B1315) : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? activeColor
                : (isDark ? const Color(0xFF1F3337) : const Color(0xFFE2E8F0)),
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
                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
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

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF00696B),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.document_scanner_rounded, color: Colors.white, size: 19),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'MedScan AI',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'ඖෂධ හඳුනාගැනීම',
                    style: GoogleFonts.notoSansSinhala(
                      fontSize: 10,
                      color: const Color(0xFF00696B),
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // API Key status button
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: _hasApiKey ? 'Gemini API Key Configured' : 'Set Gemini API Key',
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.vpn_key_rounded, size: 21),
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _hasApiKey ? const Color(0xFF2E7D32) : Colors.orangeAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            onPressed: () => ApiKeyModal.show(context, onKeySaved: _checkApiKey),
          ),
          // Emergency Directory Button
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Emergency Hotlines & Poisons Info',
            icon: const Icon(Icons.emergency_rounded, color: Colors.redAccent, size: 21),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const EmergencyDirectoryScreen()),
              );
            },
          ),
          // Best practices guide button
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Scanning Tips',
            icon: const Icon(Icons.help_outline_rounded, size: 21),
            onPressed: () => ScanGuideSheet.show(context),
          ),
          // Theme Mode Switcher
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: ThemeService.getLabel(ThemeService.themeModeNotifier.value),
            icon: Icon(
              ThemeService.themeModeNotifier.value == ThemeMode.dark
                  ? Icons.dark_mode_rounded
                  : (ThemeService.themeModeNotifier.value == ThemeMode.light
                      ? Icons.light_mode_rounded
                      : Icons.brightness_auto_rounded),
              size: 21,
            ),
            onPressed: _showThemeSelector,
          ),
          // History button
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Scan History',
            icon: const Icon(Icons.history_rounded, size: 21),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HistoryScreen()),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Welcome / Mode Header
                _buildHeroBanner(isDark),
                const SizedBox(height: 20),

                // Viewfinder / Interactive Camera Area
                _buildScanTargetVisual(isDark),
                const SizedBox(height: 24),

                // Main Capture Action Buttons
                _buildCaptureButtons(isDark),
                const SizedBox(height: 16),

                // Phase 6: Handwritten Doctor's Prescription Scanner Card
                _buildPrescriptionScannerCard(isDark),
                const SizedBox(height: 14),

                // Phase 2: Drug Interaction Checker Card
                _buildInteractionCheckerCard(isDark),
                const SizedBox(height: 14),

                // Phase 3: Emergency Helpline Quick Access Banner
                _buildEmergencyHotlineBanner(isDark),
                const SizedBox(height: 20),

                // Supported Medicine Types Section
                _buildSupportedTypesCard(isDark),
                const SizedBox(height: 24),
              ],
            ),
          ),

          // Loading Overlay during Vision Analysis
          if (_isAnalyzing) _buildAnalyzingOverlay(isDark),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF003737), const Color(0xFF004D40)]
              : [const Color(0xFFE0F2F1), const Color(0xFFE8F5E9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF00696B) : const Color(0xFFB2DFDB),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00696B),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'MULTIMODAL VISION AI',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Photograph & Decipher Any Medicine',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF003737),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'පෙති, බිබිලි තීරු, සිරප් බෝතල් හෝ ආලේපන සිංහලෙන් සහ ඉංග්‍රීසියෙන් ක්ෂණිකව හඳුනාගන්න.',
                  style: GoogleFonts.notoSansSinhala(
                    fontSize: 12,
                    color: isDark ? const Color(0xFFB2DFDB) : const Color(0xFF004D40),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF004D40) : Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Color(0xFF00696B),
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScanTargetVisual(bool isDark) {
    return ScaleTransition(
      scale: _pulseAnimation,
      child: Container(
        height: 220,
        width: double.infinity,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF141C1C) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDark ? const Color(0xFF233232) : const Color(0xFFE2EBEB),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00696B).withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Viewfinder Corner Brackets
            Positioned(
              top: 16,
              left: 16,
              child: _buildCornerBracket(isTop: true, isLeft: true),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: _buildCornerBracket(isTop: true, isLeft: false),
            ),
            Positioned(
              bottom: 16,
              left: 16,
              child: _buildCornerBracket(isTop: false, isLeft: true),
            ),
            Positioned(
              bottom: 16,
              right: 16,
              child: _buildCornerBracket(isTop: false, isLeft: false),
            ),

            // Center Content
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00696B).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    size: 44,
                    color: Color(0xFF00696B),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Align Medicine Package Here',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF191C1C),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'පැහැදිලි ආලෝකය යටතේ ඡායාරූපගත කරන්න',
                  style: GoogleFonts.notoSansSinhala(
                    fontSize: 12,
                    color: isDark ? const Color(0xFF8C9E9E) : const Color(0xFF6C7C7C),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCornerBracket({required bool isTop, required bool isLeft}) {
    const double size = 22;
    const double thickness = 3.5;
    const Color color = Color(0xFF00696B);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        border: Border(
          top: isTop ? const BorderSide(color: color, width: thickness) : BorderSide.none,
          bottom: !isTop ? const BorderSide(color: color, width: thickness) : BorderSide.none,
          left: isLeft ? const BorderSide(color: color, width: thickness) : BorderSide.none,
          right: !isLeft ? const BorderSide(color: color, width: thickness) : BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildPrescriptionScannerCard(bool isDark) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1A29) : const Color(0xFFF7F2FA),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF49454F) : const Color(0xFFE8DEF8),
          width: 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _showPrescriptionSourceSheet,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6750A4),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.assignment_turned_in_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6750A4).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'PHASE 6 • OCR',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6750A4),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Doctor Handwriting',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: isDark ? const Color(0xFFD0BCFF) : const Color(0xFF6750A4),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Prescription Scanner (බෙහෙත් තිණ්ඩු)',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF1D1B20),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'වෛද්‍ය අත්අකුරු කියවා මාත්‍රා මතක් කිරීම් සකසන්න',
                        style: GoogleFonts.notoSansSinhala(
                          fontSize: 11.5,
                          color: isDark ? const Color(0xFFCAC4D0) : const Color(0xFF49454F),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: Color(0xFF6750A4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCaptureButtons(bool isDark) {
    return Row(
      children: [
        // Camera Button
        Expanded(
          flex: 3,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00696B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 2,
            ),
            onPressed: () => _pickAndAnalyzeImage(ImageSource.camera),
            icon: const Icon(Icons.photo_camera_rounded, size: 22),
            label: const Text(
              'Camera Scan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Gallery Button
        Expanded(
          flex: 2,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF00696B),
              side: const BorderSide(color: Color(0xFF00696B), width: 1.5),
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: () => _pickAndAnalyzeImage(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined, size: 20),
            label: const Text(
              'Gallery',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSupportedTypesCard(bool isDark) {
    final types = [
      {'icon': Icons.medical_services_outlined, 'name': 'Tablets & Pills\n(පෙති වර්ග)'},
      {'icon': Icons.view_column_rounded, 'name': 'Blister Strips\n(බිබිලි තීරු)'},
      {'icon': Icons.vaccines_outlined, 'name': 'Syrup Bottles\n(සිරප් වර්ග)'},
      {'icon': Icons.healing_outlined, 'name': 'Ointment Tubes\n(ආලේපන)'},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161F20) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF283636) : const Color(0xFFE2EDED),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Supported Formats (හඳුනාගත හැකි වර්ග)',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: types.map((item) {
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00696B).withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        item['icon'] as IconData,
                        color: const Color(0xFF00696B),
                        size: 20,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item['name'] as String,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        color: isDark ? const Color(0xFF8C9E9E) : const Color(0xFF5A6B6B),
                        height: 1.25,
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



  Widget _buildAnalyzingOverlay(bool isDark) {
    return Container(
      color: Colors.black.withValues(alpha: 0.65),
      width: double.infinity,
      height: double.infinity,
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A2424) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 56,
                height: 56,
                child: CircularProgressIndicator(
                  strokeWidth: 3.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00696B)),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Analyzing Medicine Label',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF191C1C),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _analysisStatus,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? const Color(0xFF8C9E9E) : const Color(0xFF5A6A6A),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF00696B).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Powered by Google Gemini Multimodal Vision',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF00696B),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInteractionCheckerCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161F20) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF283636) : const Color(0xFFE2EDED),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0288D1).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.compare_arrows_rounded, color: Color(0xFF0288D1), size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Drug Interaction Checker',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                  ),
                ),
                Text(
                  'බෙහෙත් 2ක් එකවර ගැනීම ආරක්ෂිතදැයි පරීක්ෂා කරන්න',
                  style: GoogleFonts.notoSansSinhala(
                    fontSize: 11,
                    color: isDark ? const Color(0xFF8C9E9E) : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0288D1),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const InteractionCheckerScreen()),
              );
            },
            child: const Text('Check', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyHotlineBanner(bool isDark) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const EmergencyDirectoryScreen()),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF281313) : const Color(0xFFFFF1F2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF5A2020) : const Color(0xFFFFCCD2),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.emergency_rounded, color: Color(0xFFC62828), size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Emergency Hotlines & Poisons Info (1990 / 011-2686143)',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: isDark ? const Color(0xFFFFB4AB) : const Color(0xFFBA1A1A),
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xFFC62828)),
          ],
        ),
      ),
    );
  }
}
