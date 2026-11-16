import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sl_homeo_pharma/app.dart';
import 'package:sl_homeo_pharma/pages/field_shell.dart';
import 'package:sl_homeo_pharma/pages/login_page.dart';
import 'package:sl_homeo_pharma/pages/splash_page.dart';

Map<String, dynamic> _session({required DateTime expiresAt}) => {
  'token': 'test-token',
  'token_type': 'Bearer',
  'expires_at': expiresAt.toIso8601String(),
  'user': {
    'id': 1,
    'name': 'Test User',
    'email': 'test@example.com',
    'mobile': '9876543210',
    'role': 'field_sales',
    'status': 'active',
  },
  'permissions': <String>[],
};

Future<void> _launchAndWaitForSplash(WidgetTester tester) async {
  await tester.pumpWidget(const SLHomeoPharmaApp());
  expect(find.byType(SplashPage), findsOneWidget);

  // Still on splash just before the 3-second mark.
  await tester.pump(const Duration(milliseconds: 2900));
  expect(find.byType(SplashPage), findsOneWidget);

  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('no stored session navigates to login', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await _launchAndWaitForSplash(tester);

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);
  });

  testWidgets('valid stored session navigates to dashboard', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'auth_session': jsonEncode(
        _session(expiresAt: DateTime.now().add(const Duration(days: 1))),
      ),
    });
    await _launchAndWaitForSplash(tester);

    expect(find.byType(FieldShell), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);

    // Splash was replaced, so there is nothing to pop back to.
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    expect(navigator.canPop(), isFalse);
  });

  testWidgets('expired session navigates to login', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'auth_session': jsonEncode(
        _session(expiresAt: DateTime.now().subtract(const Duration(hours: 1))),
      ),
    });
    await _launchAndWaitForSplash(tester);

    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('corrupt session navigates to login', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'auth_session': 'not json'});
    await _launchAndWaitForSplash(tester);

    expect(find.byType(LoginPage), findsOneWidget);
  });
}
