import 'package:flutter_test/flutter_test.dart';
import 'package:mediscanner/main.dart';
import 'package:mediscanner/screens/home_screen.dart';
import 'package:mediscanner/screens/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Medi Scan Splash transitions to Login screen when signed out',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      const MedScanApp(
        homeOverride: SplashScreen(
          splashDuration: Duration(milliseconds: 120),
        ),
      ),
    );

    // Animated Splash shows "Medi Scan" letters & subtitle
    expect(find.text('Smart Bilingual Medicine & Health Companion'), findsOneWidget);

    // Advance past splash timer + transition
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 600));

    // Lands on Login / Register screen
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
  });

  testWidgets('MedScan Dashboard smoke test renders all core controls',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MedScanApp(homeOverride: HomeScreen()));

    expect(find.text('MedScan AI'), findsOneWidget);
    expect(find.text('Camera Scan'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.text('Loose Pill ID'), findsOneWidget);
    expect(find.text('Illness Guide & Sinhala Remedies'), findsOneWidget);
  });
}
