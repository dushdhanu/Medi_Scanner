import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/family_profile.dart';
import '../models/medicine_analysis_result.dart';
import '../theme/app_theme.dart';

/// Top curved hero header with dynamic bilingual greeting, ambient glowing orbs,
/// MedScan AI brand mark, and frosted glass quick utility buttons.
class DashboardHeaderBanner extends StatelessWidget {
  final bool isDark;
  final bool hasApiKey;
  final ThemeMode currentThemeMode;
  final VoidCallback onApiKeyTap;
  final VoidCallback onThemeTap;
  final VoidCallback onGuideTap;
  final VoidCallback onEmergencyTap;

  const DashboardHeaderBanner({
    super.key,
    required this.isDark,
    required this.hasApiKey,
    required this.currentThemeMode,
    required this.onApiKeyTap,
    required this.onThemeTap,
    required this.onGuideTap,
    required this.onEmergencyTap,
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

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topPadding + 14, 20, 54),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [
                  Color(0xFF062C30),
                  Color(0xFF0B464B),
                  Color(0xFF0A3248),
                ]
              : const [
                  Color(0xFF005B5E),
                  Color(0xFF00797C),
                  Color(0xFF0284C7),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(34),
          bottomRight: Radius.circular(34),
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFF000000) : const Color(0xFF00696B))
                .withValues(alpha: isDark ? 0.45 : 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Soft ambient glowing decorative circles
          Positioned(
            right: -36,
            top: -32,
            child: IgnorePointer(
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: isDark ? 0.05 : 0.09),
                ),
              ),
            ),
          ),
          Positioned(
            left: -28,
            bottom: -44,
            child: IgnorePointer(
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2DD4BF).withValues(alpha: isDark ? 0.08 : 0.14),
                ),
              ),
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Brand + Utility Icon Row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                        width: 1,
                      ),
                    ),
                    child: const Icon(
                      Icons.document_scanner_rounded,
                      color: Colors.white,
                      size: 20,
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
                            color: Colors.white,
                            letterSpacing: -0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'ඖෂධ හඳුනාගැනීමේ සහායක',
                          style: GoogleFonts.notoSansSinhala(
                            fontSize: 10.5,
                            color: const Color(0xFFCCFBF1),
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Frosted Glass Action Icons
                  _GlassActionButton(
                    tooltip: hasApiKey ? 'Gemini API Key Active' : 'Set Gemini API Key',
                    icon: Icons.vpn_key_rounded,
                    badgeColor: hasApiKey ? const Color(0xFF4ADE80) : const Color(0xFFFBBF24),
                    onTap: onApiKeyTap,
                  ),
                  const SizedBox(width: 6),
                  _GlassActionButton(
                    tooltip: 'Scanning Tips',
                    icon: Icons.lightbulb_outline_rounded,
                    onTap: onGuideTap,
                  ),
                  const SizedBox(width: 6),
                  _GlassActionButton(
                    tooltip: 'Theme Mode',
                    icon: currentThemeMode == ThemeMode.dark
                        ? Icons.dark_mode_rounded
                        : (currentThemeMode == ThemeMode.light
                            ? Icons.light_mode_rounded
                            : Icons.brightness_auto_rounded),
                    onTap: onThemeTap,
                  ),
                  const SizedBox(width: 6),
                  _GlassActionButton(
                    tooltip: 'Emergency Hotlines (1990)',
                    icon: Icons.emergency_rounded,
                    iconColor: const Color(0xFFFECDD3),
                    fillColor: const Color(0xFFE11D48).withValues(alpha: 0.35),
                    onTap: onEmergencyTap,
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Charming Greeting Chip + Bilingual Headline
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(greetIcon, size: 14, color: const Color(0xFFFDE68A)),
                    const SizedBox(width: 6),
                    Text(
                      '$greetEn • $greetSi',
                      style: GoogleFonts.notoSansSinhala(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your Smart Bilingual Medicine Companion',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.2,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'පෙති, බිබිලි තීරු, සිරප් හෝ වෛද්‍ය බෙහෙත් තිණ්ඩු සිංහලෙන් සහ ඉංග්‍රීසියෙන් ක්ෂණිකව හඳුනාගන්න.',
                style: GoogleFonts.notoSansSinhala(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.88),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassActionButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color? iconColor;
  final Color? fillColor;
  final Color? badgeColor;
  final VoidCallback onTap;

  const _GlassActionButton({
    required this.tooltip,
    required this.icon,
    this.iconColor,
    this.fillColor,
    this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: fillColor ?? Colors.white.withValues(alpha: 0.15),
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
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.22),
              ),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, color: iconColor ?? Colors.white, size: 19),
                if (badgeColor != null)
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF005B5E), width: 1.2),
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

/// Floating 3-metric Health Vault KPI Strip overlapping the header bottom.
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
    final cardColor = isDark ? const Color(0xFF132226) : Colors.white;
    final borderColor = isDark ? const Color(0xFF21383D) : const Color(0xFFE0F2F1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF00696B))
                .withValues(alpha: isDark ? 0.35 : 0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatPill(
              icon: Icons.medication_rounded,
              accent: const Color(0xFF0D9488),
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
              accent: const Color(0xFF0284C7),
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
                  ? const Color(0xFFD97706)
                  : const Color(0xFF16A34A),
              value: alertCount > 0 ? '$alertCount' : 'Safe',
              labelEn: alertCount > 0 ? 'Alerts' : 'Vault Status',
              labelSi: alertCount > 0 ? 'අවධානයට' : 'ආරක්ෂිතයි',
              isDark: isDark,
              onTap: onVaultTap,
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider(bool isDark) {
    return Container(
      height: 36,
      width: 1,
      color: isDark ? const Color(0xFF21383D) : const Color(0xFFE2E8F0),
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
              labelEn,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.getTextSecondary(isDark),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              labelSi,
              style: GoogleFonts.notoSansSinhala(
                fontSize: 9.5,
                color: accent,
                fontWeight: FontWeight.w600,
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

/// Centerpiece Interactive AI Scanner Studio Card with animated laser scan line,
/// glowing breathing brackets, and direct Camera Scan & Gallery CTAs.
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
    final primary = AppTheme.getPrimary(isDark);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF111E22) : Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: primary.withValues(alpha: isDark ? 0.35 : 0.2),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: isDark ? 0.14 : 0.09),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top AI Vision Status Bar
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF0D9488), const Color(0xFF0284C7)]
                        : [const Color(0xFF00696B), const Color(0xFF0284C7)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 12),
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A).withValues(alpha: isDark ? 0.2 : 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFF16A34A),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'SI • EN',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF16A34A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Interactive Viewfinder Preview Box
          GestureDetector(
            onTap: onCameraScan,
            child: Container(
              height: 162,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF0B191D), Color(0xFF0E262B)]
                      : const [Color(0xFFF0FDFA), Color(0xFFE0F2FE)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: primary.withValues(alpha: isDark ? 0.28 : 0.22),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Animated laser scan sweep
                  AnimatedBuilder(
                    animation: scanLineAnimation,
                    builder: (context, _) {
                      return Positioned(
                        top: 14 + (scanLineAnimation.value * 126),
                        left: 20,
                        right: 20,
                        child: Container(
                          height: 2.5,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                primary.withValues(alpha: 0.0),
                                primary.withValues(alpha: 0.85),
                                primary.withValues(alpha: 0.0),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: primary.withValues(alpha: 0.45),
                                blurRadius: 10,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // 4 Viewfinder Corner Brackets
                  Positioned(
                    top: 12,
                    left: 12,
                    child: _ViewfinderCorner(isTop: true, isLeft: true, color: primary),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: _ViewfinderCorner(isTop: true, isLeft: false, color: primary),
                  ),
                  Positioned(
                    bottom: 12,
                    left: 12,
                    child: _ViewfinderCorner(isTop: false, isLeft: true, color: primary),
                  ),
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: _ViewfinderCorner(isTop: false, isLeft: false, color: primary),
                  ),

                  // Breathing Center Icon & Label
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ScaleTransition(
                        scale: pulseAnimation,
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isDark
                                  ? const [Color(0xFF0D9488), Color(0xFF0284C7)]
                                  : const [Color(0xFF00696B), Color(0xFF0D9488)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: primary.withValues(alpha: 0.35),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 32,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 11),
                      Text(
                        'Tap to Scan Medicine Package',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.getTextPrimary(isDark),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'පැහැදිලි ආලෝකය යටතේ ඖෂධය ඡායාරූපගත කරන්න',
                        style: GoogleFonts.notoSansSinhala(
                          fontSize: 11,
                          color: AppTheme.getTextSecondary(isDark),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Primary Capture Buttons (Camera Scan + Gallery)
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0xFF0D9488), Color(0xFF0284C7)]
                          : const [Color(0xFF00696B), Color(0xFF00838F)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00696B).withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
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
                      'Camera Scan',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primary,
                    backgroundColor: primary.withValues(alpha: isDark ? 0.1 : 0.06),
                    side: BorderSide(color: primary.withValues(alpha: 0.55), width: 1.4),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: onGalleryScan,
                  icon: const Icon(Icons.photo_library_rounded, size: 19),
                  label: Text(
                    'Gallery',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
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
          bottomRight: !isTop && !isLeft ? const Radius.circular(6) : Radius.zero,
        ),
        border: Border(
          top: isTop ? BorderSide(color: color, width: thickness) : BorderSide.none,
          bottom: !isTop ? BorderSide(color: color, width: thickness) : BorderSide.none,
          left: isLeft ? BorderSide(color: color, width: thickness) : BorderSide.none,
          right: !isLeft ? BorderSide(color: color, width: thickness) : BorderSide.none,
        ),
      ),
    );
  }
}

/// Charming color-coded Bento Tool Tile for the 2x2 Smart Clinical Tools Grid.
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
        color: isDark ? tintDark : tintLight,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.3 : 0.2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.12 : 0.07),
            blurRadius: 14,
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
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.22 : 0.13),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badgeText,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white.withValues(alpha: 0.92) : accent,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titleEn,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.getTextPrimary(isDark),
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      titleSi,
                      style: GoogleFonts.notoSansSinhala(
                        fontSize: 11,
                        color: AppTheme.getTextSecondary(isDark),
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Recent Scan Medicine Card for the Horizontal Dashboard Showcase.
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
    final isLowPills = medicine.remainingPills != null && medicine.remainingPills! <= 5;

    return Container(
      width: 224,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: AppTheme.getCard(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isExpired
              ? const Color(0xFFDC2626).withValues(alpha: 0.45)
              : AppTheme.getBorder(isDark),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF0F172A))
                .withValues(alpha: isDark ? 0.25 : 0.05),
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
                    // Medicine Thumbnail or Package Icon
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: hasImage
                          ? Image.file(
                              File(medicine.imagePath!),
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _fallbackThumb(primary),
                            )
                          : _fallbackThumb(primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            medicine.english.brandName,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.getTextPrimary(isDark),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            medicine.sinhala.brandName,
                            style: GoogleFonts.notoSansSinhala(
                              fontSize: 11,
                              color: primary,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    // 1-Tap PDF Icon
                    Tooltip(
                      message: 'View PDF Report',
                      child: InkWell(
                        onTap: onPdfTap,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: isDark ? 0.16 : 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.picture_as_pdf_rounded,
                            size: 16,
                            color: primary,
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
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1A2D31)
                              : const Color(0xFFF1F5F9),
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
                      _miniBadge('${medicine.remainingPills} left', const Color(0xFFD97706))
                    else
                      _miniBadge(medicine.packageType, const Color(0xFF0D9488)),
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
        color: primary.withValues(alpha: isDark ? 0.18 : 0.1),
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

/// Charming Family Member Profile Chip for Quick Vault Filtering.
class FamilyProfileChip extends StatelessWidget {
  final bool isDark;
  final FamilyProfile profile;
  final int medicineCount;
  final VoidCallback onTap;

  const FamilyProfileChip({
    super.key,
    required this.isDark,
    required this.profile,
    required this.medicineCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = profile.color;

    return Container(
      margin: const EdgeInsets.only(right: 10),
      decoration: BoxDecoration(
        color: AppTheme.getCard(isDark),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.35 : 0.22),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.12 : 0.06),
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                    Text(
                      profile.nameEn,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.getTextPrimary(isDark),
                      ),
                    ),
                    Text(
                      '${profile.nameSi} • $medicineCount',
                      style: GoogleFonts.notoSansSinhala(
                        fontSize: 10,
                        color: AppTheme.getTextSecondary(isDark),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating Rounded Bottom Navigation Dock with glowing center Camera Scan action.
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
        child: Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF101F23).withValues(alpha: 0.96)
                : Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isDark ? const Color(0xFF21383D) : const Color(0xFFE0F2F1),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: (isDark ? Colors.black : const Color(0xFF00696B))
                    .withValues(alpha: isDark ? 0.45 : 0.15),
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
                label: 'Home',
                isActive: true,
                activeColor: primary,
                isDark: isDark,
                onTap: onHomeTap,
              ),
              _DockItem(
                icon: Icons.inventory_2_rounded,
                label: 'Vault',
                isActive: false,
                activeColor: primary,
                isDark: isDark,
                onTap: onVaultTap,
              ),
              // Center Glowing Scan Action Orb
              GestureDetector(
                onTap: onScanTap,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0xFF2DD4BF), Color(0xFF0284C7)]
                          : const [Color(0xFF00696B), Color(0xFF0284C7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: primary.withValues(alpha: 0.42),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.qr_code_scanner_rounded,
                    color: isDark ? const Color(0xFF042F2E) : Colors.white,
                    size: 25,
                  ),
                ),
              ),
              _DockItem(
                icon: Icons.compare_arrows_rounded,
                label: 'Interact',
                isActive: false,
                activeColor: primary,
                isDark: isDark,
                onTap: onInteractionsTap,
              ),
              _DockItem(
                icon: Icons.emergency_rounded,
                label: 'SOS',
                isActive: false,
                activeColor: const Color(0xFFE11D48),
                iconOverrideColor: const Color(0xFFE11D48),
                isDark: isDark,
                onTap: onEmergencyTap,
              ),
            ],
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
  final Color? iconOverrideColor;
  final bool isDark;
  final VoidCallback onTap;

  const _DockItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    this.iconOverrideColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? activeColor
        : (iconOverrideColor ?? AppTheme.getTextSecondary(isDark));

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
              style: GoogleFonts.plusJakartaSans(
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
