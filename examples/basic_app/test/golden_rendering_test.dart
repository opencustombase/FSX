import 'package:basic_app/generated/app/main.g.dart';
import 'package:basic_app/generated/pages/auth/login_page.g.dart';
import 'package:basic_app/generated/pages/dashboard/dashboard_page.g.dart';
import 'package:basic_app/generated/pages/home/home_page.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _setSurfaceSize(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

void main() {
  testWidgets('golden home page', (tester) async {
    await _setSurfaceSize(tester, const Size(390, 844));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expectLater(
      find.byType(HomePage),
      matchesGoldenFile('goldens/home_page.png'),
    );
  });

  testWidgets('golden login page', (tester) async {
    await _setSurfaceSize(tester, const Size(390, 844));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();

    expectLater(
      find.byType(LoginPage),
      matchesGoldenFile('goldens/login_page.png'),
    );
  });

  testWidgets('golden dashboard page', (tester) async {
    await _setSurfaceSize(tester, const Size(390, 844));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DashboardPage()),
      ),
    );
    await tester.pumpAndSettle();

    expectLater(
      find.byType(DashboardPage),
      matchesGoldenFile('goldens/dashboard_page.png'),
    );
  });

  testWidgets('golden app root', (tester) async {
    await _setSurfaceSize(tester, const Size(390, 844));
    await tester.pumpWidget(Main());
    await tester.pumpAndSettle();

    expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/app_root.png'),
    );
  });
}
