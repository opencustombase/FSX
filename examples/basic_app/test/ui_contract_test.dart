import 'package:basic_app/generated/app/main.g.dart';
import 'package:basic_app/generated/pages/auth/login_page.g.dart';
import 'package:basic_app/generated/pages/home/home_page.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Main configures expected MaterialApp contract', (tester) async {
    await tester.pumpWidget(Main());
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.debugShowCheckedModeBanner, isFalse);
    expect(app.initialRoute, '/home');
    expect(app.routes, isNotNull);
    expect(app.routes!.keys, containsAll(<String>['/home', '/login', '/main']));
    expect(app.theme, isNotNull);
    expect(app.theme!.useMaterial3, isTrue);
  });

  testWidgets('LoginPage keeps password field obscured', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: LoginPage()),
      ),
    );

    final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(textFields, hasLength(2));
    expect(textFields[0].obscureText, isFalse);
    expect(textFields[1].obscureText, isTrue);
  });

  testWidgets('HomePage remains stable under larger text scale', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: MaterialApp(
          home: Scaffold(body: HomePage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('FSX Demo App'), findsOneWidget);
    expect(find.text('Continue to Login'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
