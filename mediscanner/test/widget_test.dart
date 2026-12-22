import 'package:flutter_test/flutter_test.dart';
import 'package:mediscanner/main.dart';
import 'package:mediscanner/screens/home_screen.dart';
import 'package:mediscanner/screens/splash_screen.dart';
import 'package:mediscanner/services/language_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LanguageService.setLanguage(AppLanguage.english);
  });

  testWidgets('Medi Scan Splash transitions to Login screen when signed out',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MedScanApp(
        homeOverride: SplashScreen(
          splashDuration: Duration(milliseconds: 120),
        ),
      ),
    );

    // Animated Splash shows English medium tagline
    expect(find.text('Smart Medicine & Health Companion'), findsOneWidget);

    // Advance past splash timer + transition
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 600));

    // Lands on Login / Register screen in pure English
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);
    expect(find.text('Register'), findsOneWidget);

    // Switch live to Sinhala Medium via LanguageService
    await LanguageService.setLanguage(AppLanguage.sinhala);
    await tester.pump();

    expect(find.text('සාදරයෙන් පිළිගනිමු'), findsOneWidget);
    expect(find.text('පිවිසෙන්න'), findsWidgets);
    expect(find.text('ලියාපදිංචි වන්න'), findsOneWidget);
  });

  testWidgets('MedScan Dashboard cleanly switches between English & Sinhala mediums',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MedScanApp(homeOverride: HomeScreen()));

    // English medium labels
    expect(find.text('MedScan AI'), findsOneWidget);
    expect(find.text('Camera Scan'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.text('Loose Pill ID'), findsOneWidget);
    expect(find.text('Illness Guide & Sinhala Remedies'), findsOneWidget);

    // Switch to Sinhala medium
    await LanguageService.setLanguage(AppLanguage.sinhala);
    await tester.pump();

    expect(find.text('කැමරා ස්කෑන්'), findsOneWidget);
    expect(find.text('ගැලරිය'), findsOneWidget);
    expect(find.text('තනි පෙති හඳුනාගැනීම'), findsOneWidget);
    expect(find.text('රෝග විස්තර සහ සිංහල වෙදකම්'), findsOneWidget);
  });
}
