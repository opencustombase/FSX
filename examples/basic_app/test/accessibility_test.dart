import 'package:basic_app/generated/pages/auth/login_page.g.dart';
import 'package:basic_app/generated/pages/dashboard/dashboard_page.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('LoginPage exposes tappable sign-in semantics', (tester) async {
    final semanticsHandle = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Sign in'), findsOneWidget);
    semanticsHandle.dispose();
  });

  testWidgets('DashboardPage exposes submit and logout semantics', (tester) async {
    final semanticsHandle = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DashboardPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Submit Profile'), findsOneWidget);
    expect(find.bySemanticsLabel('Log out'), findsOneWidget);
    semanticsHandle.dispose();
  });
}
