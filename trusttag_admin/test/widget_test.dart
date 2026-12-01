import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trusttag_admin/resource/resource.dart';
import 'package:trusttag_admin/screens/login/login_screen.dart';

void main() {
  testWidgets('TrustTag Admin LoginScreen smoke test',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppThemes.lightTheme,
        home: LoginScreen(
          onNavigateToSignUp: () {},
          onNavigateToForgotPassword: () {},
        ),
      ),
    );
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
  });
}
