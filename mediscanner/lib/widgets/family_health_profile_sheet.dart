import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/family_profile.dart';
import '../theme/app_theme.dart';

/// Interactive bilingual sheet to configure Allergies & Health Conditions
/// for each family member (Allergy & Condition Guard).
class FamilyHealthProfileSheet extends StatefulWidget {
  final String initialProfileId;

  const FamilyHealthProfileSheet({
    super.key,
    this.initialProfileId = 'self',
  });

  static Future<bool?> show(
    BuildContext context, {
    String initialProfileId = 'self',
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FamilyHealthProfileSheet(
        initialProfileId: initialProfileId,
      ),
    );
  }

  @override
  State<FamilyHealthProfileSheet> createState() =>
      _FamilyHealthProfileSheetState();
}

class _FamilyHealthProfileSheetState extends State<FamilyHealthProfileSheet> {
  List<FamilyProfile> _profiles = FamilyProfile.defaultProfiles;
  late String _selectedProfileId;
  Set<String> _selectedAllergies = {};
  Set<String> _selectedConditions = {};
  bool _isLoading = true;
  bool _isSaving = false;

  final TextEditingController _customAllergyController = TextEditingController();
  final TextEditingController _customConditionController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedProfileId = widget.initialProfileId;
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    final all = await FamilyProfile.getAllProfiles();
    final target = all.firstWhere(
      (p) => p.id == _selectedProfileId,
      orElse: () => all.first,
    );
    if (mounted) {
      setState(() {
        _profiles = all;
        _selectedProfileId = target.id;
        _selectedAllergies = Set<String>.from(target.allergies);
        _selectedConditions = Set<String>.from(target.conditions);
        _isLoading = false;
      });
    }
  }

  void _switchProfile(FamilyProfile profile) {
    setState(() {
      _selectedProfileId = profile.id;
      _selectedAllergies = Set<String>.from(profile.allergies);
      _selectedConditions = Set<String>.from(profile.conditions);
    });
  }

  void _addCustomAllergy() {
    final text = _customAllergyController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _selectedAllergies.add(text);
      _customAllergyController.clear();
    });
  }

  void _addCustomCondition() {
    final text = _customConditionController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _selectedConditions.add(text);
      _customConditionController.clear();
    });
  }

  Future<void> _saveProfile() async {
    setState(() => _isSaving = true);
    await FamilyProfile.saveHealthProfile(
      _selectedProfileId,
      allergies: _selectedAllergies.toList(),
      conditions: _selectedConditions.toList(),
    );
    await FamilyProfile.setActiveScanProfileId(_selectedProfileId);

    if (!mounted) return;
    setState(() => _isSaving = false);

    final activeProfile = _profiles.firstWhere(
      (p) => p.id == _selectedProfileId,
      orElse: () => _profiles.first,
    );

    Navigator.pop(context, true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.buttonColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          '🛡️ ${activeProfile.nameEn} (${activeProfile.nameSi}) Health Guard saved! '
          '(${_selectedAllergies.length} allergies, ${_selectedConditions.length} conditions)',
          style: GoogleFonts.notoSansSinhala(fontSize: 12.5, color: Colors.white),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _customAllergyController.dispose();
    _customConditionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppTheme.getPrimary(isDark);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final presetAllergyIds =
        FamilyProfile.presetAllergies.map((e) => e['id']!).toSet();
    final customAllergies = _selectedAllergies
        .where((a) => !presetAllergyIds.contains(a))
        .toList();

    final presetConditionIds =
        FamilyProfile.presetConditions.map((e) => e['id']!).toSet();
    final customConditions = _selectedConditions
        .where((c) => !presetConditionIds.contains(c))
        .toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: AppTheme.getBackground(isDark),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: AppTheme.getBorder(isDark), width: 1.2),
      ),
      child: SafeArea(
        top: false,
        child: _isLoading
            ? const SizedBox(
                height: 240,
                child: Center(child: CircularProgressIndicator()),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.getTextSecondary(isDark)
                          .withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.health_and_safety_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Allergy & Condition Guard',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.getTextPrimary(isDark),
                                ),
                              ),
                              Text(
                                'අසාත්මිකතා සහ රෝග ආරක්ෂක පැතිකඩ',
                                style: GoogleFonts.notoSansSinhala(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),

                  // Family Member Selector Row
                  SizedBox(
                    height: 52,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      scrollDirection: Axis.horizontal,
                      itemCount: _profiles.length,
                      itemBuilder: (context, index) {
                        final p = _profiles[index];
                        final isSelected = p.id == _selectedProfileId;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            selected: isSelected,
                            onSelected: (_) => _switchProfile(p),
                            selectedColor: AppTheme.getButtonColor(isDark),
                            backgroundColor: AppTheme.getCard(isDark),
                            side: BorderSide(
                              color: isSelected
                                  ? AppTheme.getButtonColor(isDark)
                                  : AppTheme.getBorder(isDark),
                            ),
                            avatar: Icon(
                              p.icon,
                              size: 16,
                              color: isSelected ? Colors.white : p.color,
                            ),
                            label: Text(
                              '${p.nameEn} (${p.nameSi})',
                              style: GoogleFonts.notoSansSinhala(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? Colors.white
                                    : AppTheme.getTextPrimary(isDark),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Scrollable Allergies & Conditions Editor
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Info banner
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              gradient: AppTheme.getBlockGradient(isDark),
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: AppTheme.getBorder(isDark)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.shield_rounded,
                                    color: primary, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Whenever you scan a medicine, MedScan AI automatically checks against these allergies & conditions and flashes a red warning if unsafe.',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      height: 1.35,
                                      color: AppTheme.getTextSecondary(isDark),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Section 1: Drug Allergies
                          _buildSubHeader(
                            icon: Icons.warning_amber_rounded,
                            iconColor: const Color(0xFFE11D48),
                            titleEn: 'Known Drug Allergies',
                            titleSi: 'ඖෂධ අසාත්මිකතා',
                            count: _selectedAllergies.length,
                            isDark: isDark,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ...FamilyProfile.presetAllergies.map((item) {
                                final id = item['id']!;
                                final selected =
                                    _selectedAllergies.contains(id);
                                return FilterChip(
                                  selected: selected,
                                  selectedColor: const Color(0xFFE11D48)
                                      .withValues(alpha: isDark ? 0.32 : 0.16),
                                  checkmarkColor: const Color(0xFFE11D48),
                                  backgroundColor: AppTheme.getCard(isDark),
                                  side: BorderSide(
                                    color: selected
                                        ? const Color(0xFFE11D48)
                                        : AppTheme.getBorder(isDark),
                                  ),
                                  label: Text(
                                    '${item['en']} • ${item['si']}',
                                    style: GoogleFonts.notoSansSinhala(
                                      fontSize: 11.5,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: selected
                                          ? (isDark
                                              ? const Color(0xFFFFB4C2)
                                              : const Color(0xFFBE123C))
                                          : AppTheme.getTextPrimary(isDark),
                                    ),
                                  ),
                                  onSelected: (val) {
                                    setState(() {
                                      if (val) {
                                        _selectedAllergies.add(id);
                                      } else {
                                        _selectedAllergies.remove(id);
                                      }
                                    });
                                  },
                                );
                              }),
                              ...customAllergies.map(
                                (custom) => Chip(
                                  backgroundColor: const Color(0xFFE11D48)
                                      .withValues(alpha: 0.15),
                                  side: const BorderSide(
                                      color: Color(0xFFE11D48)),
                                  label: Text(
                                    custom,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? const Color(0xFFFFB4C2)
                                          : const Color(0xFFBE123C),
                                    ),
                                  ),
                                  deleteIcon: const Icon(Icons.close, size: 15),
                                  onDeleted: () => setState(
                                    () => _selectedAllergies.remove(custom),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _customAllergyController,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _addCustomAllergy(),
                                  decoration: InputDecoration(
                                    hintText:
                                        'Add other allergy (e.g. Metronidazole)...',
                                    hintStyle: const TextStyle(fontSize: 12.5),
                                    isDense: true,
                                    filled: true,
                                    fillColor: AppTheme.getCard(isDark),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                          color: AppTheme.getBorder(isDark)),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      AppTheme.getButtonColor(isDark),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _addCustomAllergy,
                                child: const Icon(Icons.add_rounded, size: 20),
                              ),
                            ],
                          ),

                          const SizedBox(height: 22),

                          // Section 2: Health & Chronic Conditions
                          _buildSubHeader(
                            icon: Icons.monitor_heart_rounded,
                            iconColor: const Color(0xFF7C3AED),
                            titleEn: 'Health Conditions & Status',
                            titleSi: 'දීර්ඝකාලීන රෝග සහ විශේෂ තත්ත්වයන්',
                            count: _selectedConditions.length,
                            isDark: isDark,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ...FamilyProfile.presetConditions.map((item) {
                                final id = item['id']!;
                                final selected =
                                    _selectedConditions.contains(id);
                                return FilterChip(
                                  selected: selected,
                                  selectedColor: const Color(0xFF7C3AED)
                                      .withValues(alpha: isDark ? 0.34 : 0.15),
                                  checkmarkColor: isDark
                                      ? const Color(0xFFC4B5FD)
                                      : const Color(0xFF6D28D9),
                                  backgroundColor: AppTheme.getCard(isDark),
                                  side: BorderSide(
                                    color: selected
                                        ? const Color(0xFF7C3AED)
                                        : AppTheme.getBorder(isDark),
                                  ),
                                  label: Text(
                                    '${item['en']} • ${item['si']}',
                                    style: GoogleFonts.notoSansSinhala(
                                      fontSize: 11.5,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: selected
                                          ? (isDark
                                              ? const Color(0xFFDDD6FE)
                                              : const Color(0xFF5B21B6))
                                          : AppTheme.getTextPrimary(isDark),
                                    ),
                                  ),
                                  onSelected: (val) {
                                    setState(() {
                                      if (val) {
                                        _selectedConditions.add(id);
                                      } else {
                                        _selectedConditions.remove(id);
                                      }
                                    });
                                  },
                                );
                              }),
                              ...customConditions.map(
                                (custom) => Chip(
                                  backgroundColor: const Color(0xFF7C3AED)
                                      .withValues(alpha: 0.15),
                                  side: const BorderSide(
                                      color: Color(0xFF7C3AED)),
                                  label: Text(
                                    custom,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? const Color(0xFFDDD6FE)
                                          : const Color(0xFF5B21B6),
                                    ),
                                  ),
                                  deleteIcon: const Icon(Icons.close, size: 15),
                                  onDeleted: () => setState(
                                    () => _selectedConditions.remove(custom),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _customConditionController,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _addCustomCondition(),
                                  decoration: InputDecoration(
                                    hintText:
                                        'Add other condition (e.g. Thyroid)...',
                                    hintStyle: const TextStyle(fontSize: 12.5),
                                    isDense: true,
                                    filled: true,
                                    fillColor: AppTheme.getCard(isDark),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                          color: AppTheme.getBorder(isDark)),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      AppTheme.getButtonColor(isDark),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _addCustomCondition,
                                child: const Icon(Icons.add_rounded, size: 20),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Save Action Bar (Unified Blue + White Button)
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                    decoration: BoxDecoration(
                      color: AppTheme.getCard(isDark),
                      border: Border(
                        top: BorderSide(color: AppTheme.getBorder(isDark)),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.getButtonColor(isDark),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _isSaving ? null : _saveProfile,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.verified_user_rounded),
                        label: Text(
                          'Save Safety Profile • ආරක්ෂක පැතිකඩ සුරකින්න',
                          style: GoogleFonts.notoSansSinhala(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSubHeader({
    required IconData icon,
    required Color iconColor,
    required String titleEn,
    required String titleSi,
    required int count,
    required bool isDark,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titleEn,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.getTextPrimary(isDark),
                ),
              ),
              Text(
                titleSi,
                style: GoogleFonts.notoSansSinhala(
                  fontSize: 11,
                  color: AppTheme.getTextSecondary(isDark),
                ),
              ),
            ],
          ),
        ),
        if (count > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count Selected',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: iconColor,
              ),
            ),
          ),
      ],
    );
  }
}
