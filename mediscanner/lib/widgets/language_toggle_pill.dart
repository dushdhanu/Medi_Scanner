import '../theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/language_service.dart';

/// Compact 1-tap EN | සිං medium switcher pill matching the Light/Dark pill aesthetic.
class LanguageTogglePill extends StatelessWidget {
  final bool isDark;
  final bool compact;

  const LanguageTogglePill({
    super.key,
    required this.isDark,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, lang, _) {
        final isSi = lang == AppLanguage.sinhala;
        return Tooltip(
          message: isSi
              ? 'Switch to English Medium'
              : 'සිංහල මාධ්‍යයට මාරු වන්න',
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF0E1629).withValues(alpha: 0.72)
                  : Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF475582)
                    : const Color(0xFFCDE0FA),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2563EB)
                      .withValues(alpha: isDark ? 0.18 : 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LangPillOption(
                  label: 'EN',
                  isSelected: !isSi,
                  compact: compact,
                  isDark: isDark,
                  onTap: () => LanguageService.setLanguage(AppLanguage.english),
                ),
                const SizedBox(width: 2),
                _LangPillOption(
                  label: 'සිං',
                  isSelected: isSi,
                  compact: compact,
                  isDark: isDark,
                  isSinhalaFont: true,
                  onTap: () => LanguageService.setLanguage(AppLanguage.sinhala),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LangPillOption extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool compact;
  final bool isDark;
  final bool isSinhalaFont;
  final VoidCallback onTap;

  const _LangPillOption({
    required this.label,
    required this.isSelected,
    required this.compact,
    required this.isDark,
    this.isSinhalaFont = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 10,
          vertical: compact ? 5 : 6,
        ),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          borderRadius: BorderRadius.circular(14),
          border: isSelected
              ? Border.all(
                  color: Colors.white.withValues(alpha: 0.7),
                  width: 1,
                )
              : null,
        ),
        child: Text(
          label,
          style: (isSinhalaFont
                  ? AppTheme.sinhalaText(fontWeight: FontWeight.w800)
                  : GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800))
              .copyWith(
            fontSize: compact ? 10.5 : 11.5,
            color: isSelected
                ? Colors.white
                : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
          ),
        ),
      ),
    );
  }
}
