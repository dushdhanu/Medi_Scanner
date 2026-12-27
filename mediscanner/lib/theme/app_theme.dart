import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Eye-Comfortable Palette:
  // Buttons & Animations: Unified Blue + White (නිල් + සුදු) across the entire app
  // Blocks & Surfaces: Light Blue + White + Purple mix (ලා නිල් + සුදු + දම්)
  static const Color primaryColor = Color(0xFF2563EB); // Unified Royal Blue (Light)
  static const Color primaryLight = Color(0xFF60A5FA); // Luminous Sky Blue (Dark)
  static const Color primaryDark = Color(0xFF1D4ED8);

  // Unified App-Wide Button Colors (Consistent across every screen)
  static const Color buttonColor = Color(0xFF2563EB); // Crisp Royal Blue (Light)
  static const Color buttonColorDark = Color(0xFF3B82F6); // Smooth Luminous Blue (Dark)
  static Color getButtonColor(bool isDark) => isDark ? buttonColorDark : buttonColor;

  static const Color secondaryColor = Color(0xFF7C3AED); // Soft Royal Purple (Light)
  static const Color secondaryDark = Color(0xFFA78BFA); // Pastel Lavender Purple (Dark)
  static const Color accentColor = Color(0xFF16A34A); // Safe Green
  static const Color warningColor = Color(0xFFD97706); // Warm Amber
  static const Color dangerColor = Color(0xFFE11D48); // Clinical Rose

  // Surfaces & Backgrounds
  static const Color surfaceLight = Color(0xFFF4F8FF); // Light Blue-White Mist
  static const Color surfaceDark = Color(0xFF0E1629); // Deep Midnight Blue-Purple

  static const Color cardLight = Color(0xFFFFFFFF); // Cloud White Base
  static const Color cardDark = Color(0xFF1A2540); // Elevated Blue-Purple Slate

  static const Color recessedLight = Color(0xFFEEF5FF); // Soft Ice-Blue Recessed
  static const Color recessedDark = Color(0xFF141E36); // Deep Indigo Recessed

  static const Color borderLight = Color(0xFFDADFF7); // Light Blue-Purple Hairline
  static const Color borderDark = Color(0xFF334066); // Soft Twilight Border

  // Helper methods for dynamic widget styling
  static Color getPrimary(bool isDark) => isDark ? primaryLight : primaryColor;
  static Color getSecondary(bool isDark) => isDark ? secondaryDark : secondaryColor;
  static Color getBackground(bool isDark) => isDark ? surfaceDark : surfaceLight;
  static Color getCard(bool isDark) => isDark ? cardDark : cardLight;
  static Color getRecessed(bool isDark) => isDark ? recessedDark : recessedLight;
  static Color getBorder(bool isDark) => isDark ? borderDark : borderLight;
  static Color getTextPrimary(bool isDark) =>
      isDark ? const Color(0xFFF3F6FF) : const Color(0xFF16233B);
  static Color getTextSecondary(bool isDark) =>
      isDark ? const Color(0xFFA6B4D0) : const Color(0xFF556580);

  /// Signature Block Gradient: Light Blue + White + Purple mix (ලා නිල් + සුදු + දම්)
  static LinearGradient getBlockGradient(bool isDark) {
    return LinearGradient(
      colors: isDark
          ? const [
              Color(0xFF162544), // Midnight Light-Blue Tint
              Color(0xFF202C4A), // Frosted White-Mist Slate
              Color(0xFF291E48), // Soft Velvet Purple
            ]
          : const [
              Color(0xFFE6F3FF), // Soft Light Blue (ලා නිල්)
              Color(0xFFFFFFFF), // Pure Cloud White (සුදු)
              Color(0xFFF0E7FF), // Soft Pastel Purple (දම්)
            ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  /// Signature Button & Animation Gradient: Blue + White mix (නිල් + සුදු)
  static LinearGradient getBlueWhiteButtonGradient(bool isDark) {
    return LinearGradient(
      colors: isDark
          ? const [
              Color(0xFF2563EB),
              Color(0xFF38BDF8),
              Color(0xFFBAE6FD),
            ]
          : const [
              Color(0xFF1D4ED8),
              Color(0xFF2563EB),
              Color(0xFF60A5FA),
            ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  /// Clean, non-overlapping Sinhala typography using bundled NotoSansSinhala
  /// (letterSpacing: 0.0 and generous line height prevent Sinhala pillam/kombuwa overlap).
  static TextStyle sinhalaText({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
    FontStyle? fontStyle,
  }) {
    // Clamp w600/w800/w900 to w700 to match bundled NotoSansSinhala-Bold.ttf cleanly
    // and prevent Skia synthetic bold distortion on complex Sinhala conjuncts.
    final safeWeight =
        (fontWeight != null && fontWeight.value >= FontWeight.w600.value)
            ? FontWeight.w700
            : FontWeight.w400;
    return TextStyle(
      fontFamily: 'NotoSansSinhala',
      fontSize: fontSize,
      fontWeight: safeWeight,
      color: color,
      height: (height == null || height < 1.38) ? 1.46 : height,
      letterSpacing: 0.0,
      decoration: decoration,
      fontStyle: fontStyle,
    );
  }

  static ThemeData lightTheme({bool isSinhala = false}) {
    final baseTextTheme = isSinhala
        ? ThemeData.light().textTheme.apply(fontFamily: 'NotoSansSinhala')
        : GoogleFonts.plusJakartaSansTextTheme();
    TextStyle titleFont(FontWeight weight, Color color) => isSinhala
        ? sinhalaText(fontWeight: weight, color: color, height: 1.45)
        : GoogleFonts.plusJakartaSans(fontWeight: weight, color: color);
    TextStyle bodyFont(FontWeight weight, Color color) => isSinhala
        ? sinhalaText(fontWeight: weight, color: color, height: 1.5)
        : GoogleFonts.plusJakartaSans(fontWeight: weight, color: color);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: isSinhala ? 'NotoSansSinhala' : null,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.light,
        primary: primaryColor,
        secondary: secondaryColor,
        surface: surfaceLight,
        error: dangerColor,
      ),
      scaffoldBackgroundColor: surfaceLight,
      textTheme: baseTextTheme.copyWith(
        displaySmall: titleFont(FontWeight.w700, const Color(0xFF16233B)),
        headlineMedium: titleFont(FontWeight.w700, const Color(0xFF16233B)),
        titleLarge: titleFont(FontWeight.w700, const Color(0xFF16233B)),
        titleMedium: titleFont(FontWeight.w600, const Color(0xFF16233B)),
        bodyLarge: bodyFont(FontWeight.w400, const Color(0xFF1E293B)),
        bodyMedium: bodyFont(FontWeight.w400, const Color(0xFF475569)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF16233B),
        ),
        iconTheme: IconThemeData(color: Color(0xFF16233B)),
      ),
      cardTheme: CardThemeData(
        color: cardLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderLight, width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: buttonColor,
          backgroundColor: const Color(0xFFF0F7FF),
          side: const BorderSide(color: buttonColor, width: 1.4),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: primaryColor,
        unselectedLabelColor: Color(0xFF64748B),
        indicatorColor: primaryColor,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: borderLight,
        labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
      ),
    );
  }

  static ThemeData darkTheme({bool isSinhala = false}) {
    final baseTextTheme = isSinhala
        ? ThemeData.dark().textTheme.apply(fontFamily: 'NotoSansSinhala')
        : GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme);
    TextStyle titleFont(FontWeight weight, Color color) => isSinhala
        ? sinhalaText(fontWeight: weight, color: color, height: 1.45)
        : GoogleFonts.plusJakartaSans(fontWeight: weight, color: color);
    TextStyle bodyFont(FontWeight weight, Color color) => isSinhala
        ? sinhalaText(fontWeight: weight, color: color, height: 1.5)
        : GoogleFonts.plusJakartaSans(fontWeight: weight, color: color);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: isSinhala ? 'NotoSansSinhala' : null,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryLight,
        brightness: Brightness.dark,
        primary: primaryLight,
        secondary: secondaryDark,
        surface: surfaceDark,
        error: dangerColor,
      ),
      scaffoldBackgroundColor: surfaceDark,
      textTheme: baseTextTheme.copyWith(
        displaySmall: titleFont(FontWeight.w700, const Color(0xFFF3F6FF)),
        headlineMedium: titleFont(FontWeight.w700, const Color(0xFFF3F6FF)),
        titleLarge: titleFont(FontWeight.w700, const Color(0xFFF3F6FF)),
        titleMedium: titleFont(FontWeight.w600, const Color(0xFFF3F6FF)),
        bodyLarge: bodyFont(FontWeight.w400, const Color(0xFFE6ECF8)),
        bodyMedium: bodyFont(FontWeight.w400, const Color(0xFFC2CEE6)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFFF3F6FF),
        ),
        iconTheme: IconThemeData(color: Color(0xFFF3F6FF)),
      ),
      cardTheme: CardThemeData(
        color: cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderDark, width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonColorDark,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFDBEAFE),
          backgroundColor: const Color(0xFF1B2E54),
          side: const BorderSide(color: primaryLight, width: 1.4),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: primaryLight,
        unselectedLabelColor: Color(0xFFA6B4D0),
        indicatorColor: primaryLight,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: borderDark,
        labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
      ),
    );
  }
}
