import 'package:basic_app/generated/app/main.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('flow starts at home and navigates to login', (tester) async {
    await tester.pumpWidget(Main());

    expect(find.text('FSX Demo App'), findsOneWidget);
    expect(find.text('Continue to Login'), findsOneWidget);

    await tester.tap(find.text('Continue to Login'));
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsWidgets);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('login submits to main, profile submit shows snackbar, logout returns home',
      (tester) async {
    await tester.pumpWidget(Main());

    await tester.tap(find.text('Continue to Login'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'you@company.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Main Screen'), findsOneWidget);
    expect(find.text('Submit Profile'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Ada');
    await tester.enterText(find.byType(TextField).at(1), 'Lovelace');
    await tester.enterText(find.byType(TextField).at(2), 'Analytical Engines');
    await tester.tap(find.text('Submit Profile'));
    await tester.pump();

    expect(find.text('Profile submitted from FSX'), findsOneWidget);

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    expect(find.text('FSX Demo App'), findsOneWidget);
    expect(find.text('Continue to Login'), findsOneWidget);
  });
}
