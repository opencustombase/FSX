import 'package:basic_app/generated/app/main.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _verifyAtSize(
  WidgetTester tester,
  Size size, {
  required String label,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(Main());
  await tester.pumpAndSettle();

  expect(find.text('FSX Demo App'), findsOneWidget, reason: label);
  expect(find.text('Continue to Login'), findsOneWidget, reason: label);
  expect(tester.takeException(), isNull, reason: 'No render exceptions for $label');
}

void main() {
  testWidgets('renders on compact phone viewport', (tester) async {
    await _verifyAtSize(
      tester,
      const Size(360, 640),
      label: 'phone',
    );
  });

  testWidgets('renders on large phone viewport', (tester) async {
    await _verifyAtSize(
      tester,
      const Size(428, 926),
      label: 'large phone',
    );
  });

  testWidgets('renders on tablet viewport', (tester) async {
    await _verifyAtSize(
      tester,
      const Size(1024, 1366),
      label: 'tablet',
    );
  });
}
