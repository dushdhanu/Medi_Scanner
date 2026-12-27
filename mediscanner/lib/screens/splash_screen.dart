import '../theme/app_theme.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import 'auth_screen.dart';
import 'home_screen.dart';

/// Animated launch intro screen showcasing "Medi Scan" with staggered drop-in
/// typography, breathing scanner emblem, and smooth transition to Login or Dashboard.
class SplashScreen extends StatefulWidget {
  final Duration splashDuration;

  const SplashScreen({
    super.key,
    this.splashDuration = const Duration(milliseconds: 2600),
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const String _brandTitle = 'Medi Scan';

  late AnimationController _introController;
  late AnimationController _loopController;
  late Animation<double> _logoScale;
  late Animation<double> _logoFade;
  late Animation<double> _subtitleFade;
  late Animation<Offset> _subtitleSlide;
  late Animation<double> _progressAnim;

  Timer? _navTimer;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );

    _loopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _logoScale = Tween<double>(begin: 0.55, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.42, curve: Curves.easeOutBack),
      ),
    );
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
      ),
    );

    _subtitleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.58, 0.88, curve: Curves.easeOut),
      ),
    );
    _subtitleSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.58, 0.88, curve: Curves.easeOutCubic),
      ),
    );

    _progressAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.1, 1.0, curve: Curves.easeInOutCubic),
      ),
    );

    _introController.forward();

    _navTimer = Timer(widget.splashDuration, _navigateNext);
  }

  void _navigateNext() {
    if (!mounted) return;
    final Widget nextScreen =
        AuthService.isLoggedIn ? const HomeScreen() : const AuthScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (_, _, _) => nextScreen,
        transitionsBuilder: (_, animation, _, child) {
          final fade = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(opacity: fade, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _introController.dispose();
    _loopController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, _, _) => _buildSplashScaffold(context),
    );
  }

  Widget _buildSplashScaffold(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? const Color(0xFFF3F6FF) : const Color(0xFF16233B);
    final subColor = isDark ? const Color(0xFFA5B4FC) : const Color(0xFF2563EB);
    final mutedColor =
        isDark ? const Color(0xFFC2CEE6) : const Color(0xFF556580);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? const [
                    Color(0xFF0C1426),
                    Color(0xFF162544),
                    Color(0xFF251A48),
                  ]
                : const [
                    Color(0xFFD6EEFF), // Soft Light Blue
                    Color(0xFFFFFFFF), // Cloud White
                    Color(0xFFECE2FF), // Soft Pastel Purple
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Ambient floating glow orbs
            AnimatedBuilder(
              animation: _loopController,
              builder: (_, _) {
                final shift = (_loopController.value - 0.5) * 20;
                return Stack(
                  children: [
                    Positioned(
                      top: 60 + shift,
                      left: -50,
                      child: Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF60A5FA)
                              .withValues(alpha: isDark ? 0.12 : 0.22),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 70 - shift,
                      right: -45,
                      child: Container(
                        width: 240,
                        height: 240,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFA78BFA)
                              .withValues(alpha: isDark ? 0.14 : 0.22),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            // Center Brand Choreography
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 3),

                    // Animated Breathing Scanner Logo Orb with Laser Sweep
                    FadeTransition(
                      opacity: _logoFade,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: AnimatedBuilder(
                          animation: _loopController,
                          builder: (_, _) {
                            final haloScale =
                                1.0 + (_loopController.value * 0.11);
                            return Stack(
                              alignment: Alignment.center,
                              children: [
                                Transform.scale(
                                  scale: haloScale,
                                  child: Container(
                                    width: 118,
                                    height: 118,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFF3B82F6).withValues(
                                        alpha: isDark ? 0.18 : 0.14,
                                      ),
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 102,
                                  height: 102,
                                  clipBehavior: Clip.antiAlias,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                      width: 2.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF2563EB)
                                            .withValues(alpha: 0.36),
                                        blurRadius: 24,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(
                                        'assets/icon/app_icon.png',
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Container(
                                          decoration: const BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Color(0xFF1D4ED8),
                                                Color(0xFF3B82F6),
                                                Color(0xFF93C5FD),
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.document_scanner_rounded,
                                            color: Colors.white,
                                            size: 46,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 14 + (_loopController.value * 68),
                                        left: 10,
                                        right: 10,
                                        child: Container(
                                          height: 3,
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(4),
                                            gradient: const LinearGradient(
                                              colors: [
                                                Colors.transparent,
                                                Colors.white,
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Kinetic Staggered Drop-In "Medi Scan" Title Animation
                    AnimatedBuilder(
                      animation: _introController,
                      builder: (_, _) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(_brandTitle.length, (index) {
                            final ch = _brandTitle[index];
                            final start = 0.22 + (index * 0.042);
                            final end = (start + 0.28).clamp(0.0, 1.0);
                            final t = CurvedAnimation(
                              parent: _introController,
                              curve: Interval(
                                start,
                                end,
                                curve: Curves.easeOutBack,
                              ),
                            ).value;
                            final opacity = CurvedAnimation(
                              parent: _introController,
                              curve: Interval(
                                start,
                                (start + 0.18).clamp(0.0, 1.0),
                                curve: Curves.easeOut,
                              ),
                            ).value;

                            final isScanWord = index >= 5;
                            return Opacity(
                              opacity: opacity.clamp(0.0, 1.0),
                              child: Transform.translate(
                                offset: Offset(0, -28 * (1 - t)),
                                child: Text(
                                  ch,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 38,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                    color: isScanWord
                                        ? const Color(0xFF2563EB)
                                        : titleColor,
                                  ),
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    ),

                    const SizedBox(height: 10),

                    // Tagline Fade + Slide Up (Active Medium Only)
                    FadeTransition(
                      opacity: _subtitleFade,
                      child: SlideTransition(
                        position: _subtitleSlide,
                        child: Text(
                          LanguageService.isSinhala
                              ? 'ඔබේ ස්මාර්ට් ඖෂධ සහ සෞඛ්‍ය සහායක'
                              : 'Smart Medicine & Health Companion',
                          textAlign: TextAlign.center,
                          style: (LanguageService.isSinhala
                                  ? AppTheme.sinhalaText(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    )
                                  : GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ))
                              .copyWith(color: subColor),
                        ),
                      ),
                    ),

                    const Spacer(flex: 3),

                    // Sleek Animated Loading Progress Bar
                    SizedBox(
                      width: 190,
                      child: AnimatedBuilder(
                        animation: _progressAnim,
                        builder: (_, _) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: _progressAnim.value,
                              minHeight: 5,
                              backgroundColor: const Color(0xFF2563EB)
                                  .withValues(alpha: isDark ? 0.2 : 0.14),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFF2563EB),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Powered by Gemini AI • Sri Lanka',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: mutedColor.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
