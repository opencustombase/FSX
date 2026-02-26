# FSX Advanced Examples

Date: 2026-02-26

This page covers higher-level patterns beyond the baseline reference examples.

## Multi-Module App Structure

Suggested layout:

```text
lib/
  src/
    app/
      main.fsx
    features/
      auth/
        login_page.fsx
        login_form.fsx
      dashboard/
        dashboard_page.fsx
      settings/
        settings_page.fsx
    shared/
      shell/
        app_shell.fsx
      components/
        section_card.fsx
```

Pattern:

- Keep route composition in `app/main.fsx`.
- Keep feature-local templates inside feature folders.
- Use alias imports for page-level components to avoid symbol collisions.

## Riverpod Integration Pattern

FSX delegates state management to normal Dart/Flutter code.

```fsx
@import 'package:flutter/material.dart';
@import 'package:flutter_riverpod/flutter_riverpod.dart';

@code {
final counterProvider = StateProvider<int>((_) => 0);
}

<Consumer builder={(context, ref, _) {
  final count = ref.watch(counterProvider);
  return Column(
    children: [
      Text('Count: $count'),
      FilledButton(
        onPressed: () => ref.read(counterProvider.notifier).state++,
        child: const Text('Increment'),
      ),
    ],
  );
}}></Consumer>
```

## Bloc Integration Pattern

```fsx
@import 'package:flutter/material.dart';
@import 'package:flutter_bloc/flutter_bloc.dart';

<BlocBuilder<CounterCubit, int> builder={(context, count) {
  return Column(
    children: [
      Text('Count: $count'),
      FilledButton(
        onPressed: () => context.read<CounterCubit>().increment(),
        child: const Text('Increment'),
      ),
    ],
  );
}}></BlocBuilder>
```

## FSX Widget Test Pattern

Use generated classes directly in tests:

```dart
import 'package:your_app/generated/examples/control_flow.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('control flow renders list items', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ControlFlow())),
    );
    expect(find.text('Write tests'), findsOneWidget);
  });
}
```

See working tests in:

- `examples/basic_app/test/app_smoke_test.dart`
- `examples/basic_app/test/reference_examples_test.dart`

## Golden Test Pattern

```dart
testWidgets('dashboard screen golden', (tester) async {
  await tester.pumpWidget(const MaterialApp(home: DashboardPage()));
  await expectLater(
    find.byType(DashboardPage),
    matchesGoldenFile('goldens/dashboard_page.png'),
  );
});
```

Recommendation:

- Run with fixed surface size and fonts.
- Keep goldens tied to generated widget behavior, not transient animations.
