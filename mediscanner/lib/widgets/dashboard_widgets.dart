import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/dose_reminder.dart';
import '../models/family_profile.dart';
import '../models/medicine_analysis_result.dart';
import '../models/user_account.dart';
import '../services/language_service.dart';
import '../theme/app_theme.dart';
import 'language_toggle_pill.dart';

/// Top curved hero header with Light Blue + White + Purple gradient,
/// dynamic bilingual greeting, and an instant 1-tap Light / Dark mode switcher pill.
class DashboardHeaderBanner extends StatelessWidget {
  final bool isDark;
  final ThemeMode currentThemeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onThemeSettingsTap;
  final VoidCallback onGuideTap;
  final VoidCallback onEmergencyTap;
  final UserAccount? currentUser;
  final VoidCallback? onAccountTap;

  const DashboardHeaderBanner({
    super.key,
    required this.isDark,
    required this.currentThemeMode,
    required this.onThemeModeChanged,
    required this.onThemeSettingsTap,
    required this.onGuideTap,
    required this.onEmergencyTap,
    this.currentUser,
    this.onAccountTap,
  });

  (String, String, IconData) _getTimeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return ('Good Morning', 'සුභ උදෑසනක්', Icons.wb_sunny_rounded);
    } else if (hour < 17) {
      return ('Good Afternoon', 'සුභ දහවලක්', Icons.light_mode_rounded);
    } else {
      return ('Good Evening', 'සුභ සන්ධ්‍යාවක්', Icons.nights_stay_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (greetEn, greetSi, greetIcon) = _getTimeGreeting();
    final topPadding = MediaQuery.of(context).padding.top;

    final headerTitleColor = isDark ? const Color(0xFFF3F6FF) : const Color(0xFF16233B);
    final headerSubColor = isDark
        ? const Color(0xFFA5B4FC)
        : const Color(0xFF3B5BDB);
    final headerBodyColor = isDark
        ? const Color(0xFFC7D2FE).withValues(alpha: 0.9)
        : const Color(0xFF4B5B78);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topPadding + 14, 20, 56),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [
                  Color(0xFF132245), // Midnight Light-Blue
                  Color(0xFF1D2C52), // Frosted Blue-White Mist
                  Color(0xFF2D1E54), // Velvet Royal Purple
                ]
              : const [
                  Color(0xFFD6EEFF), // Soft Light Blue (ලා නිල්)
                  Color(0xFFF9FBFF), // Pure Cloud White (සුදු)
                  Color(0xFFECE2FF), // Soft Pastel Purple (දම්)
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(34),
          bottomRight: Radius.circular(34),
        ),
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF34416B) : const Color(0xFFD9E1FA),
            width: 1.2,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFF050A18) : const Color(0xFF4F46E5))
                .withValues(alpha: isDark ? 0.45 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Soft ambient Blue + Purple decorative clouds
              Positioned(
                right: -36,
                top: -32,
                child: IgnorePointer(
                  child: Container(
                    width: 155,
                    height: 155,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF60A5FA)
                          .withValues(alpha: isDark ? 0.1 : 0.16),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: -28,
                bottom: -44,
                child: IgnorePointer(
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFA78BFA)
                          .withValues(alpha: isDark ? 0.12 : 0.16),
                    ),
                  ),
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Brand + 1-Tap Light/Dark Pill + Utility Icons Row
                  Row(
                    children: [
                      // Custom Medi Scan App Logo Badge
                      Container(
                        width: 40,
                        height: 40,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.85),
                            width: 1.4,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF2563EB)
                                  .withValues(alpha: 0.28),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFF1D4ED8),
                                  Color(0xFF38BDF8),
                                ],
                              ),
                            ),
                            child: const Icon(
                              Icons.document_scanner_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'MedScan AI',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                color: headerTitleColor,
                                letterSpacing: -0.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              LanguageService.isSinhala
                                  ? 'ඖෂධ හඳුනාගැනීමේ සහායක'
                                  : 'Smart Medicine Companion',
                              style: (LanguageService.isSinhala
                                      ? AppTheme.sinhalaText(
                                          fontWeight: FontWeight.w600)
                                      : GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w600))
                                  .copyWith(
                                fontSize: 10.5,
                                color: headerSubColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),

                      // 1-Tap EN | සිං Medium Switcher Pill
                      LanguageTogglePill(isDark: isDark, compact: true),
                      const SizedBox(width: 6),

                      // 1-Tap Light / Dark Mode Switch Pill
                      _LightDarkTogglePill(
                        isDark: isDark,
                        onSelectLight: () => onThemeModeChanged(ThemeMode.light),
                        onSelectDark: () => onThemeModeChanged(ThemeMode.dark),
                        onLongPress: onThemeSettingsTap,
                      ),
                      const SizedBox(width: 6),
                      _GlassActionButton(
                        isDark: isDark,
                        tooltip: 'Scanning Tips',
                        icon: Icons.lightbulb_outline_rounded,
                        onTap: onGuideTap,
                      ),
                      const SizedBox(width: 6),
                      _GlassActionButton(
                        isDark: isDark,
                        tooltip: 'Emergency Hotlines (1990)',
                        icon: Icons.emergency_rounded,
                        onTap: onEmergencyTap,
                      ),
                      if (onAccountTap != null) ...[
                        const SizedBox(width: 6),
                        Tooltip(
                          message: currentUser != null
                              ? 'Account: ${currentUser!.fullName}'
                              : 'My Account',
                          child: GestureDetector(
                            onTap: onAccountTap,
                            child: Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF2563EB)
                                        .withValues(alpha: 0.28),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: currentUser != null
                                  ? Text(
                                      currentUser!.initials,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.person_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Charming Greeting Chip + Quick Account Tap
                  GestureDetector(
                    onTap: onAccountTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF60A5FA).withValues(alpha: 0.35)
                              : const Color(0xFFD0DDFB),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            greetIcon,
                            size: 14,
                            color: isDark
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFF2563EB),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            LanguageService.isSinhala
                                ? (currentUser != null
                                    ? '$greetSi, ${currentUser!.firstName}'
                                    : greetSi)
                                : (currentUser != null
                                    ? '$greetEn, ${currentUser!.firstName}'
                                    : greetEn),
                            style: (LanguageService.isSinhala
                                    ? AppTheme.sinhalaText(
                                        fontWeight: FontWeight.w600)
                                    : GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w600))
                                .copyWith(
                              fontSize: 11.5,
                              color: headerTitleColor,
                            ),
                          ),
                          if (onAccountTap != null) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 15,
                              color: headerSubColor,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    LanguageService.isSinhala
                        ? 'ඔබේ ස්මාර්ට් ඖෂධ සහ සෞඛ්‍ය සහායක'
                        : 'Your Smart Medicine Companion',
                    style: LanguageService.isSinhala
                        ? AppTheme.sinhalaText(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: headerTitleColor,
                            height: 1.45,
                          )
                        : GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                            color: headerTitleColor,
                            height: 1.2,
                            letterSpacing: -0.4,
                          ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    LanguageService.isSinhala
                        ? 'පෙති, බිබිලි තීරු, සිරප් හෝ වෛද්‍ය බෙහෙත් තුණ්ඩු ක්ෂණිකව හඳුනාගන්න.'
                        : 'Instantly identify tablets, blisters, syrups, loose pills & handwritten prescriptions.',
                    style: LanguageService.isSinhala
                        ? AppTheme.sinhalaText(
                            fontSize: 12,
                            color: headerBodyColor,
                            height: 1.5,
                          )
                        : GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: headerBodyColor,
                            height: 1.4,
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive 1-Tap Light & Dark Mode Toggle Pill with animated Blue+White active indicator.
class _LightDarkTogglePill extends StatelessWidget {
  final bool isDark;
  final VoidCallback onSelectLight;
  final VoidCallback onSelectDark;
  final VoidCallback onLongPress;

  const _LightDarkTogglePill({
    required this.isDark,
    required this.onSelectLight,
    required this.onSelectDark,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Switch Light / Dark Mode',
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF0E1629).withValues(alpha: 0.72)
                : Colors.white.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? const Color(0xFF475582)
                  : const Color(0xFFCDE0FA),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2563EB).withValues(alpha: isDark ? 0.18 : 0.08),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ThemePillButton(
                isSelected: !isDark,
                icon: Icons.light_mode_rounded,
                activeGradient: const [Color(0xFF2563EB), Color(0xFF60A5FA)],
                inactiveColor: const Color(0xFF94A3B8),
                onTap: onSelectLight,
              ),
              const SizedBox(width: 2),
              _ThemePillButton(
                isSelected: isDark,
                icon: Icons.dark_mode_rounded,
                activeGradient: const [Color(0xFF1D4ED8), Color(0xFF60A5FA)],
                inactiveColor: const Color(0xFF64748B),
                onTap: onSelectDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemePillButton extends StatelessWidget {
  final bool isSelected;
  final IconData icon;
  final List<Color> activeGradient;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _ThemePillButton({
    required this.isSelected,
    required this.icon,
    required this.activeGradient,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  colors: activeGradient,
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
        child: Icon(
          icon,
          size: 16,
          color: isSelected ? Colors.white : inactiveColor,
        ),
      ),
    );
  }
}

class _GlassActionButton extends StatelessWidget {
  final bool isDark;
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _GlassActionButton({
    required this.isDark,
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final defaultFill = isDark
        ? Colors.white.withValues(alpha: 0.13)
        : Colors.white.withValues(alpha: 0.88);
    final defaultIconColor = isDark ? Colors.white : const Color(0xFF2563EB);
    final borderColor = isDark
        ? const Color(0xFF475582)
        : const Color(0xFFD2E0FA);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: defaultFill,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Icon(icon, color: defaultIconColor, size: 19),
          ),
        ),
      ),
    );
  }
}

/// Floating 3-metric Health Vault KPI Strip in Light Blue + White + Purple gradient.
class HealthStatsStrip extends StatelessWidget {
  final bool isDark;
  final int savedCount;
  final int profileCount;
  final int alertCount;
  final VoidCallback onVaultTap;

  const HealthStatsStrip({
    super.key,
    required this.isDark,
    required this.savedCount,
    required this.profileCount,
    required this.alertCount,
    required this.onVaultTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            gradient: AppTheme.getBlockGradient(isDark),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.getBorder(isDark), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: (isDark
                        ? const Color(0xFF040814)
                        : const Color(0xFF3B82F6))
                    .withValues(alpha: isDark ? 0.42 : 0.1),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: _StatPill(
                  icon: Icons.medication_rounded,
                  accent: isDark
                      ? const Color(0xFF60A5FA)
                      : const Color(0xFF2563EB),
                  value: '$savedCount',
                  labelEn: 'Saved Meds',
                  labelSi: 'සුරැකි ඖෂධ',
                  isDark: isDark,
                  onTap: onVaultTap,
                ),
              ),
              _verticalDivider(isDark),
              Expanded(
                child: _StatPill(
                  icon: Icons.family_restroom_rounded,
                  accent: isDark
                      ? const Color(0xFFA78BFA)
                      : const Color(0xFF7C3AED),
                  value: '$profileCount',
                  labelEn: 'Family',
                  labelSi: 'පවුලේ අය',
                  isDark: isDark,
                  onTap: onVaultTap,
                ),
              ),
              _verticalDivider(isDark),
              Expanded(
                child: _StatPill(
                  icon: alertCount > 0
                      ? Icons.warning_amber_rounded
                      : Icons.verified_user_rounded,
                  accent: alertCount > 0
                      ? const Color(0xFFF59E0B)
                      : (isDark
                          ? const Color(0xFF38BDF8)
                          : const Color(0xFF0284C7)),
                  value: alertCount > 0
                      ? '$alertCount'
                      : (LanguageService.isSinhala ? 'සුරක්ෂිතයි' : 'Safe'),
                  labelEn: alertCount > 0 ? 'Alerts' : 'Vault Status',
                  labelSi: alertCount > 0 ? 'අවධානයට' : 'ගබඩා තත්ත්වය',
                  isDark: isDark,
                  onTap: onVaultTap,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _verticalDivider(bool isDark) {
    return Container(
      height: 36,
      width: 1,
      color: AppTheme.getBorder(isDark),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String value;
  final String labelEn;
  final String labelSi;
  final bool isDark;
  final VoidCallback onTap;

  const _StatPill({
    required this.icon,
    required this.accent,
    required this.value,
    required this.labelEn,
    required this.labelSi,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 15, color: accent),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    value,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.getTextPrimary(isDark),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              LanguageService.isSinhala ? labelSi : labelEn,
              style: (LanguageService.isSinhala
                      ? AppTheme.sinhalaText(fontWeight: FontWeight.w700)
                      : GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700))
                  .copyWith(
                fontSize: 10.5,
                color: AppTheme.getTextSecondary(isDark),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Centerpiece Interactive AI Scanner Studio Block:
/// Block surface = Light Blue + White + Purple mix;
/// Animated laser, breathing camera orb & Camera Scan button = Blue + White mix.
class AiScannerStudioCard extends StatelessWidget {
  final bool isDark;
  final Animation<double> pulseAnimation;
  final Animation<double> scanLineAnimation;
  final VoidCallback onCameraScan;
  final VoidCallback onGalleryScan;

  const AiScannerStudioCard({
    super.key,
    required this.isDark,
    required this.pulseAnimation,
    required this.scanLineAnimation,
    required this.onCameraScan,
    required this.onGalleryScan,
  });

  @override
  Widget build(BuildContext context) {
    final blueAccent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);
    final skyAccent = isDark ? const Color(0xFF93C5FD) : const Color(0xFF38BDF8);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.getBlockGradient(isDark),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: AppTheme.getBorder(isDark),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFF040814) : const Color(0xFF6366F1))
                .withValues(alpha: isDark ? 0.38 : 0.09),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top AI Vision Status Bar (Blue + White pill)
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1D4ED8), Color(0xFF38BDF8)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.65),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome_rounded,
                        color: Colors.white, size: 12),
                    const SizedBox(width: 5),
                    Text(
                      'GEMINI VISION AI',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: blueAccent.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: blueAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      LanguageService.isSinhala ? 'සිංහල' : 'ENGLISH',
                      style: (LanguageService.isSinhala
                              ? AppTheme.sinhalaText(
                                  fontWeight: FontWeight.w700)
                              : GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700))
                          .copyWith(
                        fontSize: 10,
                        color: blueAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Interactive Viewfinder Preview Box (Light Blue + White + Purple mist)
          GestureDetector(
            onTap: onCameraScan,
            child: Container(
              height: 180,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [
                          Color(0xFF111C38),
                          Color(0xFF1A284B),
                          Color(0xFF231A44),
                        ]
                      : const [
                          Color(0xFFEAF5FF),
                          Color(0xFFFFFFFF),
                          Color(0xFFF3ECFF),
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: blueAccent.withValues(alpha: isDark ? 0.35 : 0.25),
                  width: 1.2,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Animated Blue + White Luminous Laser Scan Beam
                  AnimatedBuilder(
                    animation: scanLineAnimation,
                    builder: (context, _) {
                      return Positioned(
                        top: 14 + (scanLineAnimation.value * 128),
                        left: 18,
                        right: 18,
                        child: Container(
                          height: 3.0,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            gradient: LinearGradient(
                              colors: [
                                skyAccent.withValues(alpha: 0.0),
                                blueAccent.withValues(alpha: 0.9),
                                Colors.white,
                                blueAccent.withValues(alpha: 0.9),
                                skyAccent.withValues(alpha: 0.0),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF38BDF8)
                                    .withValues(alpha: 0.55),
                                blurRadius: 12,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // 4 Viewfinder Corner Brackets (Blue + White glow)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: _ViewfinderCorner(
                      isTop: true,
                      isLeft: true,
                      color: blueAccent,
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: _ViewfinderCorner(
                      isTop: true,
                      isLeft: false,
                      color: blueAccent,
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    left: 12,
                    child: _ViewfinderCorner(
                      isTop: false,
                      isLeft: true,
                      color: blueAccent,
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: _ViewfinderCorner(
                      isTop: false,
                      isLeft: false,
                      color: blueAccent,
                    ),
                  ),

                  // Breathing Blue + White Center Camera Orb
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ScaleTransition(
                        scale: pulseAnimation,
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF1D4ED8),
                                Color(0xFF3B82F6),
                                Color(0xFFBAE6FD),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 2.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF3B82F6)
                                    .withValues(alpha: 0.38),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 30,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Text(
                          LanguageService.isSinhala
                              ? 'ඖෂධ පැකට්ටුව ස්කෑන් කරන්න'
                              : 'Tap to Scan Medicine Package',
                          textAlign: TextAlign.center,
                          style: LanguageService.isSinhala
                              ? AppTheme.sinhalaText(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.getTextPrimary(isDark),
                                  height: 1.45,
                                )
                              : GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                  color: AppTheme.getTextPrimary(isDark),
                                ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Text(
                          LanguageService.isSinhala
                              ? 'පැහැදිලි ආලෝකය යටතේ ඖෂධය ඡායාරූපගත කරන්න'
                              : 'Capture a clear photo in good lighting',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: LanguageService.isSinhala
                              ? AppTheme.sinhalaText(
                                  fontSize: 11,
                                  color: AppTheme.getTextSecondary(isDark),
                                  height: 1.45,
                                )
                              : GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: AppTheme.getTextSecondary(isDark),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Primary Capture Buttons: Animated Blue + White Shimmer Camera Button & White-Blue Gallery Button
          Row(
            children: [
              Expanded(
                flex: 3,
                child: AnimatedBuilder(
                  animation: scanLineAnimation,
                  builder: (context, child) {
                    final sweep = -1.2 + (scanLineAnimation.value * 2.4);
                    return Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: const [
                            Color(0xFF1D4ED8), // Deep Royal Blue
                            Color(0xFF2563EB), // Vibrant Blue
                            Color(0xFF93C5FD), // White-Blue Gloss Peak
                            Color(0xFF2563EB), // Vibrant Blue
                            Color(0xFF0284C7), // Sky Blue
                          ],
                          stops: [
                            0.0,
                            (sweep - 0.25).clamp(0.0, 1.0),
                            sweep.clamp(0.0, 1.0),
                            (sweep + 0.25).clamp(0.0, 1.0),
                            1.0,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: isDark ? 0.45 : 0.7),
                          width: 1.3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2563EB)
                                .withValues(alpha: isDark ? 0.38 : 0.28),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: child,
                    );
                  },
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: onCameraScan,
                    icon: const Icon(Icons.photo_camera_rounded, size: 20),
                    label: Text(
                      LanguageService.isSinhala ? 'කැමරා ස්කෑන්' : 'Camera Scan',
                      style: (LanguageService.isSinhala
                              ? AppTheme.sinhalaText(
                                  fontWeight: FontWeight.w700)
                              : GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700))
                          .copyWith(fontSize: 15),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0xFF1B2E54), Color(0xFF223866)]
                          : const [Color(0xFFFFFFFF), Color(0xFFDCF0FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: blueAccent.withValues(alpha: isDark ? 0.55 : 0.4),
                      width: 1.4,
                    ),
                  ),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark
                          ? const Color(0xFFDBEAFE)
                          : const Color(0xFF1D4ED8),
                      backgroundColor: Colors.transparent,
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: onGalleryScan,
                    icon: const Icon(Icons.photo_library_rounded, size: 19),
                    label: Text(
                      LanguageService.isSinhala ? 'ගැලරිය' : 'Gallery',
                      style: (LanguageService.isSinhala
                              ? AppTheme.sinhalaText(
                                  fontWeight: FontWeight.w700)
                              : GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700))
                          .copyWith(fontSize: 14.5),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ViewfinderCorner extends StatelessWidget {
  final bool isTop;
  final bool isLeft;
  final Color color;

  const _ViewfinderCorner({
    required this.isTop,
    required this.isLeft,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    const double size = 20;
    const double thickness = 3.2;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.only(
          topLeft: isTop && isLeft ? const Radius.circular(6) : Radius.zero,
          topRight: isTop && !isLeft ? const Radius.circular(6) : Radius.zero,
          bottomLeft: !isTop && isLeft ? const Radius.circular(6) : Radius.zero,
          bottomRight:
              !isTop && !isLeft ? const Radius.circular(6) : Radius.zero,
        ),
        border: Border(
          top: isTop ? BorderSide(color: color, width: thickness) : BorderSide.none,
          bottom:
              !isTop ? BorderSide(color: color, width: thickness) : BorderSide.none,
          left:
              isLeft ? BorderSide(color: color, width: thickness) : BorderSide.none,
          right:
              !isLeft ? BorderSide(color: color, width: thickness) : BorderSide.none,
        ),
      ),
    );
  }
}

/// Charming Bento Tool Block in Light Blue + White + Purple gradient mix.
class BentoToolCard extends StatelessWidget {
  final bool isDark;
  final String titleEn;
  final String titleSi;
  final String badgeText;
  final IconData icon;
  final List<Color> gradientColors;
  final Color tintLight;
  final Color tintDark;
  final VoidCallback onTap;

  const BentoToolCard({
    super.key,
    required this.isDark,
    required this.titleEn,
    required this.titleSi,
    required this.badgeText,
    required this.icon,
    required this.gradientColors,
    required this.tintLight,
    required this.tintDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = gradientColors.first;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  const Color(0xFF162544), // Light-blue dark base
                  const Color(0xFF1E2B4A), // Frosted white-mist mid
                  tintDark, // Velvet purple/accent end
                ]
              : [
                  const Color(0xFFE6F3FF), // Soft Light Blue (ලා නිල්)
                  const Color(0xFFFFFFFF), // Cloud White (සුදු)
                  tintLight, // Soft Pastel Purple/Tint (දම්)
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark
              ? const Color(0xFF394670)
              : const Color(0xFFD7DDF8),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFF050A18) : accent)
                .withValues(alpha: isDark ? 0.28 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: gradientColors,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.65),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.32),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(icon, color: Colors.white, size: 22),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDark
                            ? accent.withValues(alpha: 0.22)
                            : Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        badgeText,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.92)
                              : accent,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  LanguageService.isSinhala ? titleSi : titleEn,
                  style: LanguageService.isSinhala
                      ? AppTheme.sinhalaText(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.getTextPrimary(isDark),
                          height: 1.48,
                        )
                      : GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: AppTheme.getTextPrimary(isDark),
                          height: 1.25,
                        ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Recent Scan Medicine Card in Light Blue + White + Purple gradient mix.
class RecentMedicineCarouselCard extends StatelessWidget {
  final bool isDark;
  final MedicineAnalysisResult medicine;
  final VoidCallback onTap;
  final VoidCallback onPdfTap;

  const RecentMedicineCarouselCard({
    super.key,
    required this.isDark,
    required this.medicine,
    required this.onTap,
    required this.onPdfTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.getPrimary(isDark);
    final hasImage = !kIsWeb &&
        medicine.imagePath != null &&
        medicine.imagePath!.isNotEmpty &&
        File(medicine.imagePath!).existsSync();

    final isExpired = medicine.isExpired;
    final days = medicine.daysUntilExpiry;
    final isSoon = days != null && days >= 0 && days <= 30;
    final isLowPills =
        medicine.remainingPills != null && medicine.remainingPills! <= 5;

    return Container(
      width: 224,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        gradient: AppTheme.getBlockGradient(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isExpired
              ? const Color(0xFFDC2626).withValues(alpha: 0.45)
              : AppTheme.getBorder(isDark),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFF040814) : const Color(0xFF4F46E5))
                .withValues(alpha: isDark ? 0.28 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: hasImage
                          ? Image.file(
                              File(medicine.imagePath!),
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _fallbackThumb(primary),
                            )
                          : _fallbackThumb(primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            LanguageService.isSinhala
                                ? medicine.sinhala.brandName
                                : medicine.english.brandName,
                            style: (LanguageService.isSinhala
                                    ? AppTheme.sinhalaText(
                                        fontWeight: FontWeight.w800)
                                    : GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w800))
                                .copyWith(
                              fontSize: 13.5,
                              color: AppTheme.getTextPrimary(isDark),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            LanguageService.isSinhala
                                ? medicine.sinhala.genericName
                                : medicine.english.genericName,
                            style: (LanguageService.isSinhala
                                    ? AppTheme.sinhalaText(
                                        fontWeight: FontWeight.w600)
                                    : GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w600))
                                .copyWith(
                              fontSize: 11,
                              color: primary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    // 1-Tap Blue + White PDF Button
                    Tooltip(
                      message: 'View PDF Report',
                      child: InkWell(
                        onTap: onPdfTap,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF2563EB), Color(0xFF60A5FA)],
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.picture_as_pdf_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF141E36)
                              : Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          medicine.english.dosageStrength,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.getTextSecondary(isDark),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (isExpired)
                      _miniBadge('Expired', const Color(0xFFDC2626))
                    else if (isSoon)
                      _miniBadge('Exp Soon', const Color(0xFFD97706))
                    else if (isLowPills)
                      _miniBadge(
                          '${medicine.remainingPills} left', const Color(0xFFD97706))
                    else
                      _miniBadge(medicine.packageType, const Color(0xFF7C3AED)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fallbackThumb(Color primary) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: primary.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.medication_liquid_rounded, color: primary, size: 22),
    );
  }

  Widget _miniBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white.withValues(alpha: 0.9) : color,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Charming Family Member Profile Chip in Light Blue + White + Purple gradient
/// with Allergy & Condition Guard shield indicator.
class FamilyProfileChip extends StatelessWidget {
  final bool isDark;
  final FamilyProfile profile;
  final int medicineCount;
  final VoidCallback onTap;
  final VoidCallback? onGuardTap;

  const FamilyProfileChip({
    super.key,
    required this.isDark,
    required this.profile,
    required this.medicineCount,
    required this.onTap,
    this.onGuardTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = profile.color;
    final hasGuard = profile.hasHealthGuard;

    return Container(
      margin: const EdgeInsets.only(right: 10),
      decoration: BoxDecoration(
        gradient: AppTheme.getBlockGradient(isDark),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: hasGuard
              ? const Color(0xFF2563EB).withValues(alpha: isDark ? 0.55 : 0.4)
              : AppTheme.getBorder(isDark),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.14 : 0.07),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: accent.withValues(alpha: isDark ? 0.25 : 0.14),
                  child: Icon(profile.icon, size: 18, color: accent),
                ),
                const SizedBox(width: 9),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          LanguageService.isSinhala
                              ? profile.nameSi
                              : profile.nameEn,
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
                        if (hasGuard) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE11D48)
                                  .withValues(alpha: isDark ? 0.28 : 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.shield_rounded,
                                  size: 10,
                                  color: Color(0xFFE11D48),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '${profile.healthGuardCount}',
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFE11D48),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      LanguageService.isSinhala
                          ? 'ඖෂධ $medicineCount'
                          : '$medicineCount meds',
                      style: (LanguageService.isSinhala
                              ? AppTheme.sinhalaText(
                                  fontWeight: FontWeight.w600)
                              : GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w600))
                          .copyWith(
                        fontSize: 10,
                        color: AppTheme.getTextSecondary(isDark),
                      ),
                    ),
                  ],
                ),
                if (onGuardTap != null) ...[
                  const SizedBox(width: 6),
                  Tooltip(
                    message: 'Configure Allergy & Condition Guard',
                    child: InkWell(
                      onTap: onGuardTap,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppTheme.getButtonColor(isDark)
                              .withValues(alpha: isDark ? 0.2 : 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.health_and_safety_rounded,
                          size: 15,
                          color: AppTheme.getPrimary(isDark),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive Today's Dose Schedule & Adherence Card for the Dashboard
class TodayDoseTrackerCard extends StatelessWidget {
  final bool isDark;
  final List<TodayDoseItem> todayDoses;
  final ValueChanged<TodayDoseItem> onToggleDose;
  final VoidCallback onManageTap;

  const TodayDoseTrackerCard({
    super.key,
    required this.isDark,
    required this.todayDoses,
    required this.onToggleDose,
    required this.onManageTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.getPrimary(isDark);
    final btnColor = AppTheme.getButtonColor(isDark);
    final total = todayDoses.length;
    final taken = todayDoses.where((d) => d.isTakenToday).length;
    final progress = total == 0 ? 0.0 : taken / total;
    final allDone = total > 0 && taken == total;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.getBlockGradient(isDark),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.getBorder(isDark), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFF040814) : const Color(0xFF3B82F6))
                .withValues(alpha: isDark ? 0.28 : 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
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
                  Icons.event_available_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LanguageService.isSinhala
                          ? 'අද ගත යුතු බෙහෙත් කාලසටහන'
                          : 'Today\'s Dose Schedule',
                      style: (LanguageService.isSinhala
                              ? AppTheme.sinhalaText(
                                  fontWeight: FontWeight.w800)
                              : GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w800))
                          .copyWith(
                        fontSize: 14.5,
                        color: AppTheme.getTextPrimary(isDark),
                      ),
                    ),
                    Text(
                      LanguageService.isSinhala
                          ? 'දෛනික මාත්‍රා ලකුණු කරන්න'
                          : 'Track your daily medicine doses',
                      style: (LanguageService.isSinhala
                              ? AppTheme.sinhalaText(
                                  fontWeight: FontWeight.w600)
                              : GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w600))
                          .copyWith(
                        fontSize: 10.5,
                        color: primary,
                      ),
                    ),
                  ],
                ),
              ),
              if (total > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: (allDone ? const Color(0xFF16A34A) : btnColor)
                        .withValues(alpha: isDark ? 0.25 : 0.13),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    LanguageService.isSinhala
                        ? '$taken/$total ගත්තා'
                        : '$taken/$total Taken',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: allDone ? const Color(0xFF16A34A) : primary,
                    ),
                  ),
                ),
              const SizedBox(width: 6),
              TextButton(
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: onManageTap,
                child: Text(
                  LanguageService.isSinhala
                      ? (total > 0 ? 'පාලනය' : 'සකසන්න')
                      : (total > 0 ? 'Manage' : 'Set Up'),
                  style: (LanguageService.isSinhala
                          ? AppTheme.sinhalaText(
                              fontWeight: FontWeight.w800)
                          : GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800))
                      .copyWith(
                    fontSize: 12,
                    color: primary,
                  ),
                ),
              ),
            ],
          ),
          if (total == 0) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    LanguageService.isSinhala
                        ? 'උදේ, දවල් සහ රාත්‍රී මාත්‍රා සකසන්න — ලකුණු කළ විට පෙති ගණන ස්වයංක්‍රීයව යාවත්කාලීන වේ.'
                        : 'Schedule Morning, Afternoon & Night reminders — ticking doses automatically updates your pill count.',
                    style: (LanguageService.isSinhala
                            ? AppTheme.sinhalaText()
                            : GoogleFonts.plusJakartaSans())
                        .copyWith(
                      fontSize: 11.5,
                      color: AppTheme.getTextSecondary(isDark),
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: btnColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: onManageTap,
                  child: Text(
                    LanguageService.isSinhala ? '+ එක් කරන්න' : '+ Add',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: primary.withValues(alpha: isDark ? 0.2 : 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(
                  allDone ? const Color(0xFF16A34A) : btnColor,
                ),
              ),
            ),
            const SizedBox(height: 10),
            ...todayDoses.take(4).map((item) {
              final rem = item.reminder;
              return Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Material(
                  color: item.isTakenToday
                      ? const Color(0xFF16A34A)
                          .withValues(alpha: isDark ? 0.16 : 0.08)
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.white.withValues(alpha: 0.85)),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onToggleDose(item),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: item.isTakenToday
                              ? const Color(0xFF16A34A).withValues(alpha: 0.4)
                              : AppTheme.getBorder(isDark),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            item.isTakenToday
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            size: 20,
                            color: item.isTakenToday
                                ? const Color(0xFF16A34A)
                                : btnColor,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rem.medicineName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    decoration: item.isTakenToday
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: AppTheme.getTextPrimary(isDark),
                                  ),
                                ),
                                Text(
                                  '${rem.slotLabelSi} • ${rem.formattedTime}${rem.dosageNote.isNotEmpty ? " • ${rem.dosageNote}" : ""}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.sinhalaText(
                                    fontSize: 10.5,
                                    color: AppTheme.getTextSecondary(isDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (item.linkedRemainingPills != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: (item.linkedRemainingPills! <= 2
                                        ? const Color(0xFFE11D48)
                                        : primary)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${item.linkedRemainingPills} left',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: item.linkedRemainingPills! <= 2
                                      ? const Color(0xFFE11D48)
                                      : primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            if (todayDoses.length > 4)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onManageTap,
                  child: Text(
                    '+ ${todayDoses.length - 4} more doses today →',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Sleek Quick-Search Block in Light Blue + White + Purple gradient mix.
class DashboardSearchBar extends StatelessWidget {
  final bool isDark;
  final int savedCount;
  final VoidCallback onTap;

  const DashboardSearchBar({
    super.key,
    required this.isDark,
    required this.savedCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.getPrimary(isDark);

    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.getBlockGradient(isDark),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.getBorder(isDark),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFF040814) : const Color(0xFF3B82F6))
                .withValues(alpha: isDark ? 0.24 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF60A5FA)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.search_rounded,
                      size: 18, color: Colors.white),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        LanguageService.isSinhala
                            ? 'සුරැකි ඖෂධ සොයන්න...'
                            : 'Search saved medicines...',
                        style: (LanguageService.isSinhala
                                ? AppTheme.sinhalaText(
                                    fontWeight: FontWeight.w600)
                                : GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w600))
                            .copyWith(
                          fontSize: 13,
                          color: AppTheme.getTextPrimary(isDark)
                              .withValues(alpha: 0.85),
                        ),
                      ),
                      Text(
                        LanguageService.isSinhala
                            ? 'වෙළඳ හෝ ඖෂධ නාමයෙන් ක්ෂණිකව සොයන්න'
                            : 'Find by brand or generic ingredient',
                        style: (LanguageService.isSinhala
                                ? AppTheme.sinhalaText()
                                : GoogleFonts.plusJakartaSans())
                            .copyWith(
                          fontSize: 10,
                          color: AppTheme.getTextSecondary(isDark),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark
                        ? primary.withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: primary.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Text(
                    LanguageService.isSinhala
                        ? (savedCount > 0 ? 'ගබඩාව $savedCount' : 'ගබඩාව')
                        : (savedCount > 0 ? '$savedCount Vault' : 'Vault'),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Live Safety Alert Banner shown when any saved medicine is expired, expiring soon, or low on pills.
class DashboardSafetyAlertBanner extends StatelessWidget {
  final bool isDark;
  final List<MedicineAnalysisResult> alertMedicines;
  final VoidCallback onTap;

  const DashboardSafetyAlertBanner({
    super.key,
    required this.isDark,
    required this.alertMedicines,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (alertMedicines.isEmpty) return const SizedBox.shrink();

    final first = alertMedicines.first;
    final hasExpired = alertMedicines.any((m) => m.isExpired);
    final accent =
        hasExpired ? const Color(0xFFE11D48) : const Color(0xFFD97706);

    final summary = alertMedicines.length == 1
        ? '${first.english.brandName}: ${first.isExpired ? "Expired" : (first.remainingPills != null && first.remainingPills! <= 5 ? "Only ${first.remainingPills} pills left" : "Expiring soon")}'
        : '${first.english.brandName} & ${alertMedicines.length - 1} more need attention';

    return Material(
      color: isDark
          ? accent.withValues(alpha: 0.16)
          : accent.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: accent.withValues(alpha: isDark ? 0.42 : 0.3),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.25 : 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  hasExpired
                      ? Icons.gpp_maybe_rounded
                      : Icons.notifications_active_rounded,
                  color: accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasExpired
                          ? 'Expiry Safety Alert • අවධානයට'
                          : 'Refill / Expiry Reminder • මතක් කිරීම',
                      style: AppTheme.sinhalaText(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.getTextPrimary(isDark),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 14, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

/// Floating Rounded Bottom Navigation Dock (Light Blue + White + Purple glass)
/// with glowing Blue + White center Camera Scan orb.
class FloatingDashboardDock extends StatelessWidget {
  final bool isDark;
  final VoidCallback onHomeTap;
  final VoidCallback onVaultTap;
  final VoidCallback onScanTap;
  final VoidCallback onInteractionsTap;
  final VoidCallback onEmergencyTap;

  const FloatingDashboardDock({
    super.key,
    required this.isDark,
    required this.onHomeTap,
    required this.onVaultTap,
    required this.onScanTap,
    required this.onInteractionsTap,
    required this.onEmergencyTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppTheme.getPrimary(isDark);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              height: 72,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [
                          const Color(0xFF162544).withValues(alpha: 0.96),
                          const Color(0xFF1F2B4A).withValues(alpha: 0.96),
                          const Color(0xFF281E47).withValues(alpha: 0.96),
                        ]
                      : [
                          const Color(0xFFEAF5FF).withValues(alpha: 0.97),
                          const Color(0xFFFFFFFF).withValues(alpha: 0.98),
                          const Color(0xFFF1E9FF).withValues(alpha: 0.97),
                        ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: AppTheme.getBorder(isDark),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isDark
                            ? const Color(0xFF040814)
                            : const Color(0xFF3B82F6))
                        .withValues(alpha: isDark ? 0.5 : 0.14),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _DockItem(
                    icon: Icons.dashboard_rounded,
                    label: LanguageService.isSinhala ? 'මුල් පිටුව' : 'Home',
                    isActive: true,
                    activeColor: primary,
                    isDark: isDark,
                    onTap: onHomeTap,
                  ),
                  _DockItem(
                    icon: Icons.inventory_2_rounded,
                    label: LanguageService.isSinhala ? 'ගබඩාව' : 'Vault',
                    isActive: false,
                    activeColor: primary,
                    isDark: isDark,
                    onTap: onVaultTap,
                  ),
                  // Center Glowing Blue + White Scan Action Orb
                  GestureDetector(
                    onTap: onScanTap,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF1D4ED8),
                            Color(0xFF3B82F6),
                            Color(0xFFBAE6FD),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.85),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2563EB)
                                .withValues(alpha: 0.4),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: Colors.white,
                        size: 25,
                      ),
                    ),
                  ),
                  _DockItem(
                    icon: Icons.compare_arrows_rounded,
                    label: LanguageService.isSinhala ? 'ගැටුම්' : 'Interact',
                    isActive: false,
                    activeColor: primary,
                    isDark: isDark,
                    onTap: onInteractionsTap,
                  ),
                  _DockItem(
                    icon: Icons.emergency_rounded,
                    label: LanguageService.isSinhala ? 'හදිසි' : 'SOS',
                    isActive: false,
                    activeColor: primary,
                    isDark: isDark,
                    onTap: onEmergencyTap,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final bool isDark;
  final VoidCallback onTap;

  const _DockItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? activeColor : AppTheme.getTextSecondary(isDark);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LanguageService.isSinhala
                  ? AppTheme.sinhalaText(
                      fontSize: 9.5,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                      color: color,
                      height: 1.35,
                    )
                  : GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                      color: color,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
