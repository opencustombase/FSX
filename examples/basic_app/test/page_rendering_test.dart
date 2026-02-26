import 'package:basic_app/generated/pages/auth/login_page.g.dart';
import 'package:basic_app/generated/pages/dashboard/dashboard_page.g.dart';
import 'package:basic_app/generated/pages/home/home_page.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('HomePage renders hero content and navigates to /login',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        routes: <String, WidgetBuilder>{
          '/login': (_) => const Scaffold(body: Text('LOGIN_ROUTE')),
        },
        home: Scaffold(body: HomePage()),
      ),
    );

    expect(find.text('FSX Demo App'), findsOneWidget);
    expect(find.text('Continue to Login'), findsOneWidget);

    await tester.tap(find.text('Continue to Login'));
    await tester.pumpAndSettle();

    expect(find.text('LOGIN_ROUTE'), findsOneWidget);
  });

  testWidgets('LoginPage renders expected fields and routes to /main',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        routes: <String, WidgetBuilder>{
          '/main': (_) => const Scaffold(body: Text('MAIN_ROUTE')),
        },
        home: Scaffold(body: LoginPage()),
      ),
    );

    expect(find.text('Login'), findsWidgets);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));

    await tester.enterText(find.byType(TextField).at(0), 'you@company.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('MAIN_ROUTE'), findsOneWidget);
  });

  testWidgets('DashboardPage submit shows snackbar and logout routes to /home',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        routes: <String, WidgetBuilder>{
          '/home': (_) => const Scaffold(body: Text('HOME_ROUTE')),
        },
        home: Scaffold(body: DashboardPage()),
      ),
    );

    expect(find.text('Main Screen'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('Submit Profile'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Ada');
    await tester.enterText(find.byType(TextField).at(1), 'Lovelace');
    await tester.enterText(find.byType(TextField).at(2), 'Analytical Engines');

    await tester.tap(find.text('Submit Profile'));
    await tester.pump();
    expect(find.text('Profile submitted from FSX'), findsOneWidget);

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('HOME_ROUTE'), findsOneWidget);
  });
}
