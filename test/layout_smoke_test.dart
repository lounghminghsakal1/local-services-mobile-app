import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:local_services_customer_app/core/storage/session_storage.dart';
import 'package:local_services_customer_app/core/theme/app_theme.dart';
import 'package:local_services_customer_app/features/auth/presentation/screens/login_screen.dart';
import 'package:local_services_customer_app/features/auth/presentation/screens/signup_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Renders screens at phone size and fails on any overflow / layout error.
void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  Future<void> pump(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = AppPrefs(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStorageProvider.overrideWithValue(SessionStorage(const FlutterSecureStorage())),
          appPrefsProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: screen),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('login fits a 375 px phone', (tester) async {
    await pump(tester, const LoginScreen());
    final button = tester.getRect(find.text('Log in').first);
    expect(button.right, lessThanOrEqualTo(375));
    final form = tester.getRect(find.byType(Form));
    expect(form.width, lessThanOrEqualTo(375));
  });

  testWidgets('signup fits a 375 px phone', (tester) async {
    await pump(tester, const SignupScreen());
    expect(tester.getRect(find.byType(Form)).width, lessThanOrEqualTo(375));
  });
}
