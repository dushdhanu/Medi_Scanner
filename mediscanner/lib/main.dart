import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'services/language_service.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeService.init();
  await LanguageService.init();
  await AuthService.init();

  // Configure modern edge-to-edge system overlays
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const MedScanApp());
}

class MedScanApp extends StatelessWidget {
  final Widget? homeOverride;

  const MedScanApp({
    super.key,
    this.homeOverride,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.themeModeNotifier,
      builder: (context, currentMode, _) {
        return ValueListenableBuilder<AppLanguage>(
          valueListenable: LanguageService.languageNotifier,
          builder: (context, currentLang, _) {
            final isSi = currentLang == AppLanguage.sinhala;
            return MaterialApp(
              title: 'Medi Scan',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme(isSinhala: isSi),
              darkTheme: AppTheme.darkTheme(isSinhala: isSi),
              themeMode: currentMode,
              home: homeOverride ?? const SplashScreen(),
            );
          },
        );
      },
    );
  }
}
