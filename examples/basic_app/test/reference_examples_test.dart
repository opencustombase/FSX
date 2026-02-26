import 'package:basic_app/generated/examples/control_flow.g.dart';
import 'package:basic_app/generated/examples/generics_and_spread.g.dart';
import 'package:basic_app/generated/examples/imports_and_aliases.g.dart';
import 'package:basic_app/generated/examples/stateful_props_lifecycle.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('control_flow renders fsx:for entries', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ControlFlow()),
      ),
    );

    expect(find.text('Control Flow'), findsOneWidget);
    expect(find.text('Write tests'), findsOneWidget);
    expect(find.text('Review PR'), findsOneWidget);
    expect(find.text('Ship release'), findsOneWidget);
    expect(find.text('No tasks found.'), findsNothing);
    expect(find.text('Completed tasks visible.'), findsNothing);
  });

  testWidgets('stateful_props_lifecycle increments notifier value',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: StatefulPropsLifecycle()),
      ),
    );

    expect(find.text('Title:Counter Demo'), findsOneWidget);
    expect(find.text('Value: 0'), findsOneWidget);

    await tester.tap(find.text('Increment'));
    await tester.pump();

    expect(find.text('Value: 1'), findsOneWidget);
  });

  testWidgets('stateful_props_lifecycle supports prop override',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: StatefulPropsLifecycle(title: 'Custom Title')),
      ),
    );

    expect(find.text('Title:Custom Title'), findsOneWidget);
  });

  testWidgets('generics_and_spread renders mapped chip labels', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GenericsAndSpread()),
      ),
    );

    expect(find.text('alpha'), findsOneWidget);
    expect(find.text('beta'), findsOneWidget);
    expect(find.text('gamma'), findsOneWidget);
  });

  testWidgets('imports_and_aliases mounts routed home content', (tester) async {
    await tester.pumpWidget(ImportsAndAliases());
    await tester.pumpAndSettle();

    expect(find.text('FSX Demo App'), findsOneWidget);
    expect(find.text('Continue to Login'), findsOneWidget);

    await tester.tap(find.text('Continue to Login'));
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsWidgets);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
