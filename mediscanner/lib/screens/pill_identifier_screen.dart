import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../models/family_profile.dart';
import '../services/database_service.dart';
import '../services/gemini_service.dart';
import '../services/language_service.dart';
import '../theme/app_theme.dart';
import 'prescription_result_screen.dart';
import 'result_screen.dart';

/// Dedicated Loose Pill / Tablet / Capsule Identifier screen.
/// Captures front (and optional back) photos + optional imprint/shape/color clues,
/// returns full bilingual details, or warns & asks for a Doctor's Prescription when unsure.
class PillIdentifierScreen extends StatefulWidget {
  const PillIdentifierScreen({super.key});

  @override
  State<PillIdentifierScreen> createState() => _PillIdentifierScreenState();
}

class _PillIdentifierScreenState extends State<PillIdentifierScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _imprintController = TextEditingController();

  Uint8List? _frontBytes;
  String? _frontPath;
  Uint8List? _backBytes;

  String? _selectedShape;
  String? _selectedColor;
  String? _selectedScoreLine;

  bool _isAnalyzing = false;
  String _statusMessage = '';

  static const List<Map<String, String>> _shapes = [
    {'id': 'Round', 'label': 'Round • රවුම්'},
    {'id': 'Oval', 'label': 'Oval • ඉලිප්ස'},
    {'id': 'Capsule', 'label': 'Capsule • කරල්'},
    {'id': 'Oblong', 'label': 'Oblong • දිගටි'},
    {'id': 'Diamond', 'label': 'Diamond • දියමන්ති'},
    {'id': 'Square / Triangle', 'label': 'Other • වෙනත්'},
  ];

  static const List<Map<String, String>> _colors = [
    {'id': 'White', 'label': 'White • සුදු'},
    {'id': 'Yellow', 'label': 'Yellow • කහ'},
    {'id': 'Pink', 'label': 'Pink • රෝස'},
    {'id': 'Blue', 'label': 'Blue • නිල්'},
    {'id': 'Red', 'label': 'Red • රතු'},
    {'id': 'Green', 'label': 'Green • කොළ'},
    {'id': 'Orange', 'label': 'Orange • තැඹිලි'},
    {'id': 'Two-Tone', 'label': 'Two-Tone • ද්වි-වර්ණ'},
  ];

  static const List<Map<String, String>> _scoreLines = [
    {'id': 'None (Smooth)', 'label': 'None • ඉරක් නැත'},
    {'id': 'Single Line', 'label': 'Single Line • තනි ඉර'},
    {'id': 'Cross Score', 'label': 'Cross • කතිර ඉර'},
  ];

  @override
  void dispose() {
    _imprintController.dispose();
    super.dispose();
  }

  Future<void> _pickPillPhoto({
    required bool isFront,
    required ImageSource source,
  }) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1400,
        maxHeight: 1400,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        if (isFront) {
          _frontBytes = bytes;
          _frontPath = file.path;
        } else {
          _backBytes = bytes;
        }
      });
    } catch (e) {
      if (mounted) _showError(e.toString());
    }
  }

  Future<void> _identifyPill() async {
    if (_frontBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'කරුණාකර පළමුව පෙත්තේ ඡායාරූපයක් ගන්න • Please capture the pill photo first.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _statusMessage =
          'Analyzing pill imprint, shape & color...\nපෙත්තේ අකුරු, හැඩය සහ පාට පරීක්ෂා කරමින් පවතී...';
    });

    try {
      final activeProfileId = await FamilyProfile.getActiveScanProfileId();
      final activeProfile = await FamilyProfile.getProfileById(activeProfileId);

      final result = await GeminiService.identifyLoosePill(
        frontImageBytes: _frontBytes!,
        backImageBytes: _backBytes,
        imprintHint: _imprintController.text.trim(),
        shapeHint: _selectedShape,
        colorHint: _selectedColor,
        scoreLineHint: _selectedScoreLine,
        localImagePath: _frontPath,
        activeProfile: activeProfile,
      );

      // Save to SQLite vault if reliably recognized
      final conf = result.confidenceRating.toLowerCase();
      if (result.isMedicine && conf != 'uncertain' && conf != 'low') {
        try {
          await DatabaseService.insertMedicine(result);
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() => _isAnalyzing = false);

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ResultScreen(
            result: result,
            referenceImageBytes: _frontBytes,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      _showError(e.toString());
    }
  }

  Future<void> _scanPrescriptionDirect(ImageSource source) async {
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
        _statusMessage = _frontBytes != null
            ? 'Reading prescription & matching your pill...\nබෙහෙත් තුණ්ඩුව කියවා ඔබේ පෙත්ත ගලපමින් පවතී...'
            : 'Deciphering Doctor\'s Prescription...\nවෛද්‍ය බෙහෙත් තුණ්ඩුව කියවමින් පවතී...';
      });

      final rxBytes = await file.readAsBytes();
      final activeId = await FamilyProfile.getActiveScanProfileId();
      final activeProfile = await FamilyProfile.getProfileById(activeId);

      final hintParts = <String>[
        if (_imprintController.text.trim().isNotEmpty)
          'Imprint: ${_imprintController.text.trim()}',
        if (_selectedShape != null) 'Shape: $_selectedShape',
        if (_selectedColor != null) 'Color: $_selectedColor',
      ];

      final rxResult = await GeminiService.analyzePrescriptionImage(
        imageBytes: rxBytes,
        imagePath: file.path,
        referencePillBytes: _frontBytes,
        referencePillHint: hintParts.join(', '),
        activeProfile: activeProfile,
      );

      if (!mounted) return;
      setState(() => _isAnalyzing = false);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PrescriptionResultScreen(result: rxResult),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      _showError(e.toString());
    }
  }

  void _showError(String msg) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.error_outline_rounded, color: Colors.redAccent),
            SizedBox(width: 8),
            Text('Notice'),
          ],
        ),
        content: Text(msg, style: const TextStyle(fontSize: 13.5, height: 1.4)),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, _, _) => _buildPillScaffold(context),
    );
  }

  Widget _buildPillScaffold(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppTheme.getPrimary(isDark);
    final btnColor = AppTheme.getButtonColor(isDark);

    return Scaffold(
      backgroundColor: AppTheme.getBackground(isDark),
      appBar: AppBar(
        title: Text(
          LanguageService.isSinhala
              ? 'තනි බෙහෙත් පෙති හඳුනාගැනීම'
              : 'Loose Pill Identifier',
          style: (LanguageService.isSinhala
                  ? GoogleFonts.notoSansSinhala(fontWeight: FontWeight.w800)
                  : GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800))
              .copyWith(fontSize: 16.5),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Safety Info Banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: AppTheme.getBlockGradient(isDark),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.getBorder(isDark)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.medication_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              LanguageService.isSinhala
                                  ? 'පෙත්තේ අකුරු / අංක පැහැදිලිව පෙනෙන සේ ඡායාරූප ගන්න'
                                  : 'Capture a clear close-up showing any pill markings',
                              style: (LanguageService.isSinhala
                                      ? GoogleFonts.notoSansSinhala(
                                          fontWeight: FontWeight.w800)
                                      : GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w800))
                                  .copyWith(
                                fontSize: 12.5,
                                color: AppTheme.getTextPrimary(isDark),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              LanguageService.isSinhala
                                  ? 'පෙත්තේ අකුරු නැති නම් හෝ 100% තහවුරු කළ නොහැකි නම්, අනතුරු ඇඟවීමක් පෙන්වා වෛද්‍ය බෙහෙත් තුණ්ඩුවෙන් තහවුරු කිරීමට අවස්ථාව ලබා දේ.'
                                  : 'If a loose pill has no printed markings and cannot be 100% confirmed, MedScan AI will show a safety warning and let you verify it with your Doctor\'s Prescription.',
                              style: (LanguageService.isSinhala
                                      ? GoogleFonts.notoSansSinhala()
                                      : GoogleFonts.plusJakartaSans())
                                  .copyWith(
                                fontSize: 11.5,
                                height: 1.35,
                                color: AppTheme.getTextSecondary(isDark),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Step 1: Front & Back Pill Photos
                Text(
                  '1. Capture Pill Photo • පෙත්තේ ඡායාරූපය',
                  style: GoogleFonts.notoSansSinhala(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.getTextPrimary(isDark),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildPhotoSlot(
                        title: 'Front Side (Required)',
                        subtitle: 'ඉදිරිපස ඡායාරූපය',
                        bytes: _frontBytes,
                        isDark: isDark,
                        onCamera: () => _pickPillPhoto(
                          isFront: true,
                          source: ImageSource.camera,
                        ),
                        onGallery: () => _pickPillPhoto(
                          isFront: true,
                          source: ImageSource.gallery,
                        ),
                        onClear: _frontBytes != null
                            ? () => setState(() {
                                  _frontBytes = null;
                                  _frontPath = null;
                                })
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildPhotoSlot(
                        title: 'Back Side (Optional)',
                        subtitle: 'පිටුපස ඡායාරූපය',
                        bytes: _backBytes,
                        isDark: isDark,
                        onCamera: () => _pickPillPhoto(
                          isFront: false,
                          source: ImageSource.camera,
                        ),
                        onGallery: () => _pickPillPhoto(
                          isFront: false,
                          source: ImageSource.gallery,
                        ),
                        onClear: _backBytes != null
                            ? () => setState(() => _backBytes = null)
                            : null,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Step 2: Optional Visual Hints
                Text(
                  '2. Optional Details (Improves Accuracy) • අමතර විස්තර',
                  style: GoogleFonts.notoSansSinhala(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.getTextPrimary(isDark),
                  ),
                ),
                const SizedBox(height: 10),

                TextField(
                  controller: _imprintController,
                  decoration: InputDecoration(
                    labelText: 'Imprint Letters / Numbers (පෙත්තේ ඇති අකුරු/අංක)',
                    hintText: 'e.g. PANADOL, 500, A10, GLAXO',
                    prefixIcon: const Icon(Icons.text_fields_rounded),
                    filled: true,
                    fillColor: AppTheme.getCard(isDark),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Text(
                  'Shape • හැඩය',
                  style: GoogleFonts.notoSansSinhala(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.getTextSecondary(isDark),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _shapes.map((item) {
                    final selected = _selectedShape == item['id'];
                    return ChoiceChip(
                      selected: selected,
                      selectedColor: btnColor,
                      label: Text(
                        item['label']!,
                        style: GoogleFonts.notoSansSinhala(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : null,
                        ),
                      ),
                      onSelected: (val) => setState(
                        () => _selectedShape = val ? item['id'] : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                Text(
                  'Color • පාට',
                  style: GoogleFonts.notoSansSinhala(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.getTextSecondary(isDark),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _colors.map((item) {
                    final selected = _selectedColor == item['id'];
                    return ChoiceChip(
                      selected: selected,
                      selectedColor: btnColor,
                      label: Text(
                        item['label']!,
                        style: GoogleFonts.notoSansSinhala(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : null,
                        ),
                      ),
                      onSelected: (val) => setState(
                        () => _selectedColor = val ? item['id'] : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                Text(
                  'Score Line • මැද ඉර',
                  style: GoogleFonts.notoSansSinhala(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.getTextSecondary(isDark),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _scoreLines.map((item) {
                    final selected = _selectedScoreLine == item['id'];
                    return ChoiceChip(
                      selected: selected,
                      selectedColor: btnColor,
                      label: Text(
                        item['label']!,
                        style: GoogleFonts.notoSansSinhala(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : null,
                        ),
                      ),
                      onSelected: (val) => setState(
                        () => _selectedScoreLine = val ? item['id'] : null,
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 22),

                // Primary Identify Button (Unified Blue + White)
                SizedBox(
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
                    onPressed: _isAnalyzing ? null : _identifyPill,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(
                      LanguageService.isSinhala
                          ? 'මේ පෙත්ත හඳුනාගන්න'
                          : 'Identify This Pill',
                      style: (LanguageService.isSinhala
                              ? GoogleFonts.notoSansSinhala(
                                  fontWeight: FontWeight.w800)
                              : GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w800))
                          .copyWith(fontSize: 14),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Direct Prescription Match Helper Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: AppTheme.getBlockGradient(isDark),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: primary.withValues(alpha: 0.35),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.assignment_turned_in_rounded,
                              color: primary, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'පෙත්තේ අකුරු නැද්ද? වෛද්‍ය බෙහෙත් තුණ්ඩුවෙන් තහවුරු කරන්න!',
                              style: GoogleFonts.notoSansSinhala(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.getTextPrimary(isDark),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Upload your Doctor\'s Prescription and MedScan AI will read every medicine aloud in Sinhala & English and cross-match your pill safely.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: AppTheme.getTextSecondary(isDark),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: btnColor,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () =>
                                  _scanPrescriptionDirect(ImageSource.camera),
                              icon: const Icon(Icons.photo_camera_rounded,
                                  size: 17),
                              label: const Text(
                                'Scan Rx',
                                style: TextStyle(fontSize: 12.5),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () =>
                                  _scanPrescriptionDirect(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_rounded,
                                  size: 17),
                              label: const Text(
                                'Upload Rx',
                                style: TextStyle(fontSize: 12.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (_isAnalyzing)
            Container(
              color: Colors.black.withValues(alpha: 0.65),
              child: Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 28),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.getCard(isDark),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: primary),
                      const SizedBox(height: 16),
                      Text(
                        _statusMessage,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.notoSansSinhala(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.getTextPrimary(isDark),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPhotoSlot({
    required String title,
    required String subtitle,
    required Uint8List? bytes,
    required bool isDark,
    required VoidCallback onCamera,
    required VoidCallback onGallery,
    VoidCallback? onClear,
  }) {
    final btnColor = AppTheme.getButtonColor(isDark);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: AppTheme.getBlockGradient(isDark),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: bytes != null ? btnColor : AppTheme.getBorder(isDark),
          width: bytes != null ? 1.5 : 1.1,
        ),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: bytes != null
                    ? Image.memory(
                        bytes,
                        height: 112,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        height: 112,
                        width: double.infinity,
                        color: btnColor.withValues(alpha: isDark ? 0.14 : 0.08),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.medication_outlined,
                                color: btnColor, size: 30),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.notoSansSinhala(
                                fontSize: 10.5,
                                color: AppTheme.getTextSecondary(isDark),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
              if (onClear != null)
                Positioned(
                  top: 4,
                  right: 4,
                  child: GestureDetector(
                    onTap: onClear,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close,
                          color: Colors.white, size: 14),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppTheme.getTextPrimary(isDark),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: btnColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: onCamera,
                  child: const Icon(Icons.photo_camera_rounded, size: 16),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: onGallery,
                  child: const Icon(Icons.photo_library_rounded, size: 16),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
