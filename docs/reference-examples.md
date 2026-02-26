# FSX Reference Examples

Date: 2026-02-26

This page provides practical FSX examples for common app concerns.

## Coverage Status

Broad enough for core workflows, plus runnable templates under
`examples/basic_app/lib/src/examples`:

- Routing and alias imports
- Stateful components with `@props`, `@code`, and `@lifecycle`
- Control-flow directives (`fsx:if`, `fsx:for`)
- Generic tags
- Spread/list rendering
- Theming
- Named slot configuration

For architecture/state-framework/testing patterns, see `docs/advanced-examples.md`.

## Runnable Example Files

From `examples/basic_app/lib/src/examples`:

- `control_flow.fsx`
- `imports_and_aliases.fsx`
- `stateful_props_lifecycle.fsx`
- `generics_and_spread.fsx`

## Routing

```fsx
@import 'package:flutter/material.dart';
@import '../pages/home_page.fsx' as HomePage;
@import '../pages/settings_page.fsx' as SettingsPage;

@code {
final routes = <String, WidgetBuilder>{
  '/': (_) => HomePage(),
  '/settings': (_) => SettingsPage(),
};
}

<MaterialApp initialRoute="/" routes={routes}></MaterialApp>
```

## Form Handling

```fsx
@import 'package:flutter/material.dart';
@component(stateful: true)
@code {
final emailController = TextEditingController();
String? errorText;

void submit() {
  final email = emailController.text.trim();
  setState(() {
    errorText = email.contains('@') ? null : 'Enter a valid email.';
  });
}
}
@lifecycle {
@override
void dispose() {
  emailController.dispose();
  super.dispose();
}
}

<Column>
  <TextField controller={emailController} />
  <ElevatedButton onPressed={submit}>
    <Text>Submit</Text>
  </ElevatedButton>
  <fsx:if condition={errorText != null}>
    <Text value={errorText!}></Text>
  </fsx:if>
</Column>
```

## State Management

```fsx
@import 'package:flutter/material.dart';
@component(stateful: true)
@code {
int count = 0;
void increment() => setState(() => count++);
}

<Column>
  <Text>{'Count: $count'}</Text>
  <FilledButton onPressed={increment}>
    <Text>Increment</Text>
  </FilledButton>
</Column>
```

## Theming

```fsx
@import 'package:flutter/material.dart';
@import '../pages/home_page.fsx' as HomePage;

@code {
final theme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
  useMaterial3: true,
);
}

<MaterialApp theme={theme} home={HomePage()}></MaterialApp>
```

## Named Slot Composition

```fsx
@import 'package:flutter/material.dart';
@import '../components/card_layout.dart';

<CardLayout>
  <Header><Text>Account</Text></Header>
  <Body><Text>Premium Plan</Text></Body>
</CardLayout>
```

With builder config:

```yaml
named_slots:
  CardLayout:
    Header: header
    Body: body
```

## Diagnostics and Mapping Workflow

Build with source maps enabled in `build.yaml`:

```yaml
targets:
  $default:
    builders:
      fsx_builder|fsxBuilder:
        options:
          emit_source_map: true
```

Run diagnostics:

```bash
dart run melos exec --scope=fsx -- dart run bin/fsx.dart analyze lib/src/examples/control_flow.fsx --json
```

Map generated line/column back to FSX:

```bash
dart run melos exec --scope=fsx -- dart run bin/fsx.dart map lib/generated/examples/control_flow.fsx.map.json --line 12 --column 5 --json
```
