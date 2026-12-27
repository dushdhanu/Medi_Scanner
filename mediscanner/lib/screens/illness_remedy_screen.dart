import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/offline_sinhala_remedies.dart';
import '../models/family_profile.dart';
import '../models/illness_remedy_result.dart';
import '../services/gemini_service.dart';
import '../services/language_service.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';
import 'emergency_directory_screen.dart';

/// Illness Guide, Instant Relief & Authentic Sinhala / Hela Wedakama Remedies Mode
/// (රෝග විස්තර, එවෙලෙට සහනය සහ පාරම්පරික සිංහල බෙහෙත්)
class IllnessRemedyScreen extends StatefulWidget {
  const IllnessRemedyScreen({super.key});

  @override
  State<IllnessRemedyScreen> createState() => _IllnessRemedyScreenState();
}

class _IllnessRemedyScreenState extends State<IllnessRemedyScreen> {
  static const String _prefRecentKey = 'mediscan_illness_remedy_history_v1';

  final TextEditingController _searchController = TextEditingController();
  final TtsService _ttsService = TtsService();

  late bool _isSinhala;
  bool _isLoading = false;
  IllnessRemedyResult? _currentResult;
  List<IllnessRemedyResult> _recentResults = [];
  FamilyProfile _activeProfile = FamilyProfile.defaultProfiles.first;

  static const List<Map<String, String>> _quickIllnesses = [
    {'query': 'හිසරදය (Headache)', 'si': 'හිසරදය', 'en': 'Headache'},
    {
      'query': 'සෙම්ප්‍රතිශ්‍යාව සහ කැස්ස (Cold & Cough)',
      'si': 'සෙම්ප්‍රතිශ්‍යාව / කැස්ස',
      'en': 'Cold & Cough',
    },
    {'query': 'ගැස්ට්‍රයිටිස් (Gastritis / Acidity)', 'si': 'ගැස්ට්‍රයිටිස්', 'en': 'Gastritis'},
    {'query': 'උගුරේ අමාරුව (Sore Throat)', 'si': 'උගුරේ අමාරුව', 'en': 'Sore Throat'},
    {'query': 'දත් කැක්කුම (Toothache)', 'si': 'දත් කැක්කුම', 'en': 'Toothache'},
    {'query': 'බඩේ අමාරුව / අජීර්ණය (Stomach Pain)', 'si': 'බඩේ අමාරුව', 'en': 'Stomach Ache'},
    {'query': 'සාමාන්‍ය උණ (Mild Fever)', 'si': 'උණ', 'en': 'Fever'},
    {'query': 'හන්දි කැක්කුම (Joint & Knee Pain)', 'si': 'හන්දි කැක්කුම', 'en': 'Joint Pain'},
    {'query': 'කොන්දේ කැක්කුම (Back Pain)', 'si': 'කොන්දේ කැක්කුම', 'en': 'Back Pain'},
    {'query': 'පීනස (Sinusitis / Peenasa)', 'si': 'පීනස', 'en': 'Sinusitis'},
    {'query': 'සමේ කැසීම / පලු (Skin Rash / Itching)', 'si': 'සමේ කැසීම', 'en': 'Skin Rash'},
    {'query': 'නින්ද නොයාම (Insomnia)', 'si': 'නින්ද නොයාම', 'en': 'Insomnia'},
  ];

  @override
  void initState() {
    super.initState();
    _isSinhala = LanguageService.isSinhala;
    _ttsService.init();
    _ttsService.onStateChanged = () {
      if (mounted) setState(() {});
    };
    _loadInitialState();
  }

  Future<void> _loadInitialState() async {
    try {
      final activeId = await FamilyProfile.getActiveScanProfileId();
      final profile = await FamilyProfile.getProfileById(activeId);
      final prefs = await SharedPreferences.getInstance();
      final savedList = prefs.getStringList(_prefRecentKey) ?? [];
      final parsed = <IllnessRemedyResult>[];
      for (final raw in savedList) {
        try {
          parsed.add(IllnessRemedyResult.fromJsonString(raw));
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _activeProfile = profile;
          _recentResults = parsed;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveToRecent(IllnessRemedyResult result) async {
    try {
      final updated = [
        result,
        ..._recentResults.where(
          (r) => r.query.toLowerCase() != result.query.toLowerCase(),
        ),
      ].take(10).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _prefRecentKey,
        updated.map((r) => r.toJsonString()).toList(),
      );
      if (mounted) setState(() => _recentResults = updated);
    } catch (_) {}
  }

  @override
  void dispose() {
    _ttsService.stop();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchIllness([String? presetQuery]) async {
    final query = (presetQuery ?? _searchController.text).trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'කරුණාකර රෝගයේ නම හෝ ලක්ෂණය ටයිප් කරන්න • Please enter an illness or symptom.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (presetQuery != null) {
      _searchController.text = presetQuery;
    }
    FocusScope.of(context).unfocus();
    _ttsService.stop();

    setState(() => _isLoading = true);

    try {
      final result = await GeminiService.analyzeIllnessAndRemedies(
        query: query,
        activeProfile: _activeProfile,
      );

      await _saveToRecent(result);

      if (!mounted) return;
      setState(() {
        _currentResult = result;
        _isLoading = false;
      });
    } catch (e) {
      // Automatic fallback to curated authentic Sri Lankan offline guide if network drops
      final offlineFallback = OfflineSinhalaRemedies.findMatch(query);
      if (offlineFallback != null) {
        await _saveToRecent(offlineFallback);
        if (!mounted) return;
        setState(() {
          _currentResult = offlineFallback;
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.buttonColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Text(
              _isSinhala
                  ? 'අන්තර්ජාල සබඳතාව මන්දගාමී බැවින් අපගේ විශ්වසනීය Offline සිංහල වෙදකම් මාර්ගෝපදේශය පෙන්වන ලදී.'
                  : 'Network temporarily unavailable — loaded verified offline Sri Lankan remedy guide.',
              style: _isSinhala
                  ? AppTheme.sinhalaText(fontSize: 12, color: Colors.white)
                  : const TextStyle(fontSize: 12, color: Colors.white),
            ),
          ),
        );
        return;
      }

      if (!mounted) return;
      setState(() => _isLoading = false);
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Icon(Icons.wifi_off_rounded, color: Colors.redAccent),
              const SizedBox(width: 8),
              Text(_isSinhala ? 'සබඳතා දෝෂයක්' : 'Connection Notice'),
            ],
          ),
          content: Text(
            _isSinhala
                ? 'දැනට අන්තර්ජාල සබඳතාවයේ ගැටළුවක් ඇත. කරුණාකර ඔබගේ අන්තර්ජාල සබඳතාව පරීක්ෂා කර නැවත උත්සාහ කරන්න.'
                : 'Could not reach Gemini AI right now. Please check your internet connection and try again.',
            style: _isSinhala
                ? AppTheme.sinhalaText(fontSize: 13)
                : const TextStyle(height: 1.4, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_isSinhala ? 'වසන්න' : 'Close'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _searchIllness(query);
              },
              child: Text(_isSinhala ? 'නැවත උත්සාහ කරන්න' : 'Retry'),
            ),
          ],
        ),
      );
    }
  }

  String _buildSpeechText(IllnessRemedyResult res) {
    final guide = _isSinhala ? res.sinhala : res.english;
    final buffer = StringBuffer();
    buffer.write('${guide.illnessName}. ${guide.overview}. ');
    if (res.isEmergencyCondition) {
      buffer.write(
        _isSinhala
            ? (res.emergencyAlertSi ?? 'වහාම 1990 සුව සැරිය අමතන්න. ')
            : (res.emergencyAlertEn ?? 'Seek emergency medical care immediately. '),
      );
    }
    if (guide.instantReliefRemedies.isNotEmpty) {
      buffer.write(
        _isSinhala
            ? 'එවෙලෙට සහනයක් ලැබෙන ප්‍රතිකාර: '
            : 'Immediate relief remedies: ',
      );
      for (final item in guide.instantReliefRemedies) {
        buffer.write('${item.title}. ${item.method}. ');
      }
    }
    if (guide.sinhalaRemedies.isNotEmpty) {
      buffer.write(
        _isSinhala
            ? 'පාරම්පරික සිංහල බෙහෙත්: '
            : 'Traditional Sinhala remedies: ',
      );
      for (final rem in guide.sinhalaRemedies) {
        buffer.write('${rem.name}. ${rem.preparationAndUsage}. ');
      }
    }
    return buffer.toString();
  }

  void _shareGuide(IllnessRemedyResult res) {
    final guide = _isSinhala ? res.sinhala : res.english;
    final buffer = StringBuffer();
    buffer.writeln('🌿 MedScan AI - ${guide.illnessName}');
    buffer.writeln('====================================');
    buffer.writeln(guide.overview);

    if (guide.instantReliefRemedies.isNotEmpty) {
      buffer.writeln(
        _isSinhala
            ? '\n⚡ එවෙලෙට සහනයක් ලැබෙන ප්‍රතිකාර:'
            : '\n⚡ Instant Relief Remedies:',
      );
      for (final r in guide.instantReliefRemedies) {
        buffer.writeln('• ${r.title}: ${r.method}');
      }
    }

    if (guide.sinhalaRemedies.isNotEmpty) {
      buffer.writeln(
        _isSinhala
            ? '\n🌿 පාරම්පරික සිංහල බෙහෙත් (හෙළ වෙදකම):'
            : '\n🌿 Authentic Sinhala / Ayurvedic Remedies:',
      );
      for (final s in guide.sinhalaRemedies) {
        buffer.writeln('• ${s.name}');
        if (s.ingredients.isNotEmpty) {
          buffer.writeln('  අවශ්‍ය ද්‍රව්‍ය: ${s.ingredients.join(", ")}');
        }
        buffer.writeln('  සාදන ආකාරය: ${s.preparationAndUsage}');
      }
    }

    buffer.writeln('\n⚠️ ${res.medicalDisclaimer}');
    Share.share(buffer.toString(), subject: guide.illnessName);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppTheme.getPrimary(isDark);
    final btnColor = AppTheme.getButtonColor(isDark);

    return Scaffold(
      backgroundColor: AppTheme.getBackground(isDark),
      appBar: AppBar(
        title: Text(
          _isSinhala
              ? 'රෝග විස්තර සහ සිංහල වෙදකම්'
              : 'Illness & Sinhala Remedies',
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
          if (_currentResult != null)
            IconButton(
              icon: const Icon(Icons.share_rounded),
              tooltip: 'Share Guide',
              onPressed: () => _shareGuide(_currentResult!),
            ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Hero Block (Light Blue + White + Purple gradient)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: AppTheme.getBlockGradient(isDark),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppTheme.getBorder(isDark), width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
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
                              Icons.spa_rounded,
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
                                  _isSinhala
                                      ? 'ඕනෑම ලෙඩක් ගැන විමසන්න'
                                      : 'Ask About Any Illness or Symptom',
                                  style: AppTheme.sinhalaText(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.getTextPrimary(isDark),
                                  ),
                                ),
                                Text(
                                  _isSinhala
                                      ? 'රෝග විස්තර + එවෙලෙට සහනය + පාරම්පරික සිංහල බෙහෙත්'
                                      : 'Full details + instant relief + authentic Sinhala remedies',
                                  style: AppTheme.sinhalaText(
                                    fontSize: 10.5,
                                    color: AppTheme.getTextSecondary(isDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              textInputAction: TextInputAction.search,
                              onSubmitted: (_) => _searchIllness(),
                              decoration: InputDecoration(
                                hintText: _isSinhala
                                    ? 'උදා: හිසරදය, ගැස්ට්‍රයිටිස්, dath kakkuma...'
                                    : 'e.g. headache, gastritis, cough, hisaradaya...',
                                hintStyle: const TextStyle(fontSize: 12.5),
                                prefixIcon: const Icon(Icons.search_rounded),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear, size: 18),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {});
                                        },
                                      )
                                    : null,
                                filled: true,
                                fillColor: AppTheme.getCard(isDark),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(
                                    color: AppTheme.getBorder(isDark),
                                  ),
                                ),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: btnColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _isLoading ? null : () => _searchIllness(),
                            child: Text(
                              _isSinhala ? 'සොයන්න' : 'Search',
                              style: AppTheme.sinhalaText(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Quick-Tap Common Sri Lankan Illnesses
                Text(
                  _isSinhala
                      ? 'බහුල රෝග සහ ලක්ෂණ (ඉක්මන් තේරීම)'
                      : 'Common Conditions (Quick Tap)',
                  style: AppTheme.sinhalaText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.getTextPrimary(isDark),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: _quickIllnesses.map((item) {
                    return ActionChip(
                      backgroundColor: AppTheme.getCard(isDark),
                      side: BorderSide(color: AppTheme.getBorder(isDark)),
                      label: Text(
                        _isSinhala ? item['si']! : item['en']!,
                        style: AppTheme.sinhalaText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.getTextPrimary(isDark),
                        ),
                      ),
                      onPressed: () => _searchIllness(item['query']!),
                    );
                  }).toList(),
                ),

                // Recent Offline History Strip
                if (_recentResults.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    _isSinhala
                        ? 'මෑතකදී බැලූ රෝග (Offline ලබාගත හැක)'
                        : 'Recent Lookups (Available Offline)',
                    style: AppTheme.sinhalaText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.getTextSecondary(isDark),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 36,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _recentResults.length,
                      itemBuilder: (_, idx) {
                        final item = _recentResults[idx];
                        final isActive = _currentResult?.id == item.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            selected: isActive,
                            selectedColor: btnColor,
                            label: Text(
                              _isSinhala
                                  ? item.sinhala.illnessName
                                  : item.english.illnessName,
                              style: AppTheme.sinhalaText(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isActive ? Colors.white : null,
                              ),
                            ),
                            onSelected: (_) {
                              _ttsService.stop();
                              setState(() => _currentResult = item);
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                // Result Content
                if (_currentResult != null)
                  _buildResultView(_currentResult!, isDark)
                else
                  _buildWelcomeGuideCard(isDark),
              ],
            ),
          ),

          if (_isLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.6),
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
                        _isSinhala
                            ? 'රෝග විස්තර සහ සිංහල වෙදකම් සූදානම් කරමින් පවතී...'
                            : 'Preparing authentic illness guide & Sinhala remedies...',
                        textAlign: TextAlign.center,
                        style: AppTheme.sinhalaText(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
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

  Widget _buildWelcomeGuideCard(bool isDark) {
    final primary = AppTheme.getPrimary(isDark);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.getBlockGradient(isDark),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.getBorder(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: primary, size: 22),
              const SizedBox(width: 8),
              Text(
                _isSinhala
                    ? 'මෙම මාදිලියෙන් ලැබෙන දේවල්'
                    : 'What You Get in This Mode',
                style: AppTheme.sinhalaText(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.getTextPrimary(isDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _bulletRow(
            '📖',
            _isSinhala
                ? 'ඕනෑම ලෙඩක් පිළිබඳ පැහැදිලි විස්තර, හේතු සහ රෝග ලක්ෂණ'
                : 'Clear clinical overview, causes & symptoms of any illness',
            isDark,
          ),
          _bulletRow(
            '⚡',
            _isSinhala
                ? 'එවෙලෙට සහනයක් ලැබෙන ඇත්ත ප්‍රථමාධාර සහ ආරක්ෂිත ප්‍රතිකාර'
                : 'Genuine, practical immediate-relief steps that actually work',
            isDark,
          ),
          _bulletRow(
            '🌿',
            _isSinhala
                ? 'ශ්‍රී ලාංකීය පාරම්පරික සිංහල බෙහෙත් (හෙළ වෙදකම) — අවශ්‍ය ද්‍රව්‍ය සහ සාදන ආකාරය සමඟ'
                : 'Authentic Sri Lankan Sinhala / Ayurvedic remedies with ingredients & preparation',
            isDark,
          ),
          _bulletRow(
            '🍽️',
            _isSinhala
                ? 'පථ්‍ය / අපථ්‍ය ආහාර උපදෙස් සහ වෛද්‍යවරයෙකු හමුවිය යුතු අවස්ථා'
                : 'Dietary guidance (what to eat/avoid) & doctor warning signs',
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _bulletRow(String emoji, String text, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: AppTheme.sinhalaText(
                fontSize: 12,
                height: 1.4,
                color: AppTheme.getTextSecondary(isDark),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultView(IllnessRemedyResult res, bool isDark) {
    final guide = _isSinhala ? res.sinhala : res.english;
    final primary = AppTheme.getPrimary(isDark);
    final btnColor = AppTheme.getButtonColor(isDark);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Emergency 1990 Red-Flag Banner (if urgent condition!)
        if (res.isEmergencyCondition) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626).withValues(alpha: isDark ? 0.24 : 0.1),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFDC2626), width: 1.6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.emergency_rounded,
                        color: Color(0xFFDC2626), size: 24),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _isSinhala
                            ? '🚨 හදිසි වෛද්‍ය අවස්ථාවක් විය හැක!'
                            : '🚨 POTENTIAL MEDICAL EMERGENCY!',
                        style: AppTheme.sinhalaText(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFFDC2626),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _isSinhala
                      ? (res.emergencyAlertSi ??
                          'මෙම තත්ත්වයට ගෙදර බෙහෙත් පමණක් ප්‍රමාණවත් නොවේ. වහාම 1990 සුව සැරිය අමතන්න හෝ රෝහලකට යන්න!')
                      : (res.emergencyAlertEn ??
                          'Home remedies alone are NOT safe for this condition. Call 1990 Suwa Seriya or visit the nearest hospital immediately!'),
                  style: AppTheme.sinhalaText(
                    fontSize: 12,
                    height: 1.4,
                    color: AppTheme.getTextPrimary(isDark),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EmergencyDirectoryScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.phone_in_talk_rounded, size: 18),
                    label: Text(
                      _isSinhala
                          ? '1990 හදිසි ඇමතුම් අංක විවෘත කරන්න'
                          : 'Open 1990 Emergency Hotlines',
                      style: AppTheme.sinhalaText(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // 2. Illness Title + Voice Read-Aloud Bar
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppTheme.getBlockGradient(isDark),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.getBorder(isDark), width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      guide.illnessName,
                      style: AppTheme.sinhalaText(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.getTextPrimary(isDark),
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _ttsService.isSpeaking
                          ? const Color(0xFFE11D48)
                          : btnColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      if (_ttsService.isSpeaking) {
                        await _ttsService.stop();
                      } else {
                        final notice = await _ttsService.speak(
                          text: _buildSpeechText(res),
                          isSinhala: _isSinhala,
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
                          : Icons.volume_up_rounded,
                      size: 17,
                    ),
                    label: Text(
                      _ttsService.isSpeaking
                          ? (_isSinhala ? 'නවතන්න' : 'Stop')
                          : (_isSinhala ? 'අහන්න' : 'Listen'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                guide.overview,
                style: AppTheme.sinhalaText(
                  fontSize: 12.5,
                  height: 1.5,
                  color: AppTheme.getTextPrimary(isDark),
                ),
              ),
              if (guide.profileSafetyNote != null &&
                  guide.profileSafetyNote!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFD97706).withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.health_and_safety_rounded,
                          size: 18, color: Color(0xFFD97706)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${_activeProfile.nameSi} (${_activeProfile.nameEn}): ${guide.profileSafetyNote}',
                          style: AppTheme.sinhalaText(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.getTextPrimary(isDark),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // 3. ⚡ Instant Relief Authentic Remedies (එවෙලෙට සහනයක් ලැබෙන ඇත්ත ප්‍රතිකාර)
        if (guide.instantReliefRemedies.isNotEmpty) ...[
          _sectionTitle(
            icon: Icons.bolt_rounded,
            color: btnColor,
            title: _isSinhala
                ? '⚡ එවෙලෙට සහනයක් ලැබෙන ඇත්ත ප්‍රතිකාර'
                : '⚡ Authentic Instant Relief Remedies',
            isDark: isDark,
          ),
          const SizedBox(height: 8),
          ...guide.instantReliefRemedies.map((item) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: AppTheme.getBlockGradient(isDark),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: btnColor.withValues(alpha: 0.4),
                  width: 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: btnColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(Icons.flash_on_rounded,
                            size: 16, color: btnColor),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.title,
                          style: AppTheme.sinhalaText(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.method,
                    style: AppTheme.sinhalaText(
                      fontSize: 12.5,
                      height: 1.45,
                      color: AppTheme.getTextPrimary(isDark),
                    ),
                  ),
                  if (item.howItHelps.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16A34A)
                            .withValues(alpha: isDark ? 0.18 : 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '✓ ${item.howItHelps}',
                        style: AppTheme.sinhalaText(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFF86EFAC)
                              : const Color(0xFF15803D),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
        ],

        // 4. 🌿 Traditional Sinhala / Ayurvedic Remedies (පාරම්පරික සිංහල බෙහෙත්)
        if (guide.sinhalaRemedies.isNotEmpty) ...[
          _sectionTitle(
            icon: Icons.eco_rounded,
            color: const Color(0xFF16A34A),
            title: _isSinhala
                ? '🌿 පාරම්පරික සිංහල බෙහෙත් (හෙළ වෙදකම)'
                : '🌿 Authentic Sinhala / Ayurvedic Remedies',
            isDark: isDark,
          ),
          const SizedBox(height: 8),
          ...guide.sinhalaRemedies.map((rem) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: AppTheme.getBlockGradient(isDark),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFF16A34A).withValues(alpha: 0.4),
                  width: 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.spa_rounded,
                          size: 18, color: Color(0xFF16A34A)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rem.name,
                          style: AppTheme.sinhalaText(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? const Color(0xFF86EFAC)
                                : const Color(0xFF15803D),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (rem.ingredients.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      _isSinhala ? 'අවශ්‍ය ඖෂධීය ද්‍රව්‍ය:' : 'Ingredients:',
                      style: AppTheme.sinhalaText(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.getTextSecondary(isDark),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: rem.ingredients
                          .map(
                            (ing) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF16A34A)
                                    .withValues(alpha: isDark ? 0.2 : 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                ing,
                                style: AppTheme.sinhalaText(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.getTextPrimary(isDark),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    _isSinhala
                        ? 'සාදන සහ ගන්නා ආකාරය:'
                        : 'Preparation & Usage:',
                    style: AppTheme.sinhalaText(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.getTextSecondary(isDark),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    rem.preparationAndUsage,
                    style: AppTheme.sinhalaText(
                      fontSize: 12.5,
                      height: 1.45,
                      color: AppTheme.getTextPrimary(isDark),
                    ),
                  ),
                  if (rem.caution != null && rem.caution!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD97706)
                            .withValues(alpha: isDark ? 0.18 : 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '⚠️ ${rem.caution}',
                        style: AppTheme.sinhalaText(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFFFDE68A)
                              : const Color(0xFFB45309),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
        ],

        // 5. Causes & Symptoms Card
        if (guide.commonCauses.isNotEmpty || guide.keySymptoms.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              gradient: AppTheme.getBlockGradient(isDark),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.getBorder(isDark)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (guide.commonCauses.isNotEmpty) ...[
                  Text(
                    _isSinhala ? '🔍 ප්‍රධාන හේතු (Causes)' : '🔍 Common Causes',
                    style: AppTheme.sinhalaText(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: primary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  ...guide.commonCauses.map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $c',
                        style: AppTheme.sinhalaText(
                          fontSize: 12,
                          height: 1.4,
                          color: AppTheme.getTextPrimary(isDark),
                        ),
                      ),
                    ),
                  ),
                ],
                if (guide.commonCauses.isNotEmpty &&
                    guide.keySymptoms.isNotEmpty)
                  const Divider(height: 18),
                if (guide.keySymptoms.isNotEmpty) ...[
                  Text(
                    _isSinhala
                        ? '🩺 රෝග ලක්ෂණ (Symptoms)'
                        : '🩺 Key Symptoms',
                    style: AppTheme.sinhalaText(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF7C3AED),
                    ),
                  ),
                  const SizedBox(height: 5),
                  ...guide.keySymptoms.map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $s',
                        style: AppTheme.sinhalaText(
                          fontSize: 12,
                          height: 1.4,
                          color: AppTheme.getTextPrimary(isDark),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],

        // 6. Dietary Guidance (පථ්‍ය / අපථ්‍ය ආහාර)
        if (guide.helpfulFoods.isNotEmpty || guide.foodsToAvoid.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              gradient: AppTheme.getBlockGradient(isDark),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.getBorder(isDark)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isSinhala
                      ? '🍽️ පථ්‍ය සහ අපථ්‍ය ආහාර උපදෙස්'
                      : '🍽️ Foods to Eat & Avoid',
                  style: AppTheme.sinhalaText(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.getTextPrimary(isDark),
                  ),
                ),
                const SizedBox(height: 8),
                if (guide.helpfulFoods.isNotEmpty) ...[
                  Text(
                    _isSinhala ? '✅ ගුණදායක ආහාර:' : '✅ Helpful Foods:',
                    style: AppTheme.sinhalaText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF16A34A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...guide.helpfulFoods.map(
                    (f) => Text(
                      '  • $f',
                      style: AppTheme.sinhalaText(
                        fontSize: 12,
                        height: 1.4,
                        color: AppTheme.getTextPrimary(isDark),
                      ),
                    ),
                  ),
                ],
                if (guide.foodsToAvoid.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _isSinhala ? '❌ වළකින්න ඕනේ ආහාර:' : '❌ Foods to Avoid:',
                    style: AppTheme.sinhalaText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFE11D48),
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...guide.foodsToAvoid.map(
                    (f) => Text(
                      '  • $f',
                      style: AppTheme.sinhalaText(
                        fontSize: 12,
                        height: 1.4,
                        color: AppTheme.getTextPrimary(isDark),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],

        // 7. When to See a Doctor Immediately
        if (guide.whenToSeeDoctor.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE11D48)
                  .withValues(alpha: isDark ? 0.16 : 0.07),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFE11D48).withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isSinhala
                      ? '🏥 වහාම වෛද්‍යවරයෙකු හමුවිය යුතු අවස්ථා'
                      : '🏥 When to See a Doctor Immediately',
                  style: AppTheme.sinhalaText(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFE11D48),
                  ),
                ),
                const SizedBox(height: 6),
                ...guide.whenToSeeDoctor.map(
                  (w) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• $w',
                      style: AppTheme.sinhalaText(
                        fontSize: 12,
                        height: 1.4,
                        color: AppTheme.getTextPrimary(isDark),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Disclaimer
        Text(
          '⚠️ ${res.medicalDisclaimer}',
          style: AppTheme.sinhalaText(
            fontSize: 11,
            height: 1.4,
            color: AppTheme.getTextSecondary(isDark),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle({
    required IconData icon,
    required Color color,
    required String title,
    required bool isDark,
  }) {
    return Row(
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: AppTheme.sinhalaText(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppTheme.getTextPrimary(isDark),
            ),
          ),
        ),
      ],
    );
  }
}
