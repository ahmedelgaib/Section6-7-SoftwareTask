import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:myanime_1/main.dart';
import 'package:myanime_1/services/auth_service.dart';

void main() {
  testWidgets('Shows LoginPage when no user is logged in', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await AuthService.init();

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome to MyAnime'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Log in'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Sign up'), findsOneWidget);
  });
}
