# FSX

FSX is a compile-time template syntax for Flutter.
Write `.fsx` files, generate Dart widgets, and run normal Flutter code.

## Install
Use FSX as a single dev dependency plus `build_runner`.

```yaml
dev_dependencies:
  build_runner: ^2.4.13
  fsx_builder:
    git:
      url: https://github.com/rvillaver/fsx.git
      path: packages/fsx_builder
```

## Project Setup
Add `build.yaml` in your Flutter app root:

```yaml
targets:
  $default:
    builders:
      fsx_builder|fsxBuilder:
        enabled: true
        options:
          # Optional: disable strict validation checks.
          strict_mode: false
          # Optional: infer component specs from imported Dart files (default true).
          auto_component_registry_from_imports: true
          # Optional diagnostics hooks.
          trace_compile: false
          profile_compile: false
          # Optional source-map sidecar for template span tracing.
          emit_source_map: false
      fsx_builder|fsxEntrypointBuilder:
        enabled: true
        options:
          # Optional entrypoint overrides.
          # entrypoint_input: lib/src/app/main.fsx
          # entrypoint_output: lib/main.dart
          # entrypoint_import: generated/app/main.g.dart
          # entrypoint_class_name: Main
```

Create FSX source files:
- `lib/src/app/main.fsx`
- `lib/src/pages/.../*.fsx`

Run generation:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Watch mode:

```bash
dart run build_runner watch --delete-conflicting-outputs
```

## How FSX Maps to Flutter
- `lib/src/**/*.fsx` -> `lib/generated/**/*.g.dart`
- `lib/src/app/main.fsx` -> generated `lib/main.dart` bootstrap
- Generated code is plain Flutter/Dart

### Entrypoint Builder Options
- `entrypoint_input` (default `lib/src/app/main.fsx`)
- `entrypoint_output` (default `lib/main.dart`)
- `entrypoint_import` (default derived from `entrypoint_input`)
- `entrypoint_class_name` (default derived from `entrypoint_input` filename)

### Build Diagnostics Options
- `trace_compile`: emits detailed FSX builder trace logs per file.
- `profile_compile`: emits per-file compile timing logs.
- `emit_source_map`: emits `*.fsx.map.json` sidecar with FSX node spans.
  - Includes generated Dart ranges for emitted element calls
    (`generatedStartLine/Column`, `generatedEndLine/Column`).

## FSX Directives
- `@import '...'`
- `@component(stateful: true|false)`
- `@props { ... }`
- `@code { ... }`
- `@lifecycle { ... }`

### Template Control Flow
- Conditional:
  `<fsx:if condition={isVisible}><Text>Visible</Text></fsx:if>`
- Iteration:
  `<fsx:for each={items} as="item"><Text value={item.name}></Text></fsx:for>`

### Import Rules
- Local FSX import:
  `@import '../pages/home/home_page.fsx' as HomePage;`
  generates `import '../pages/home/home_page.g.dart' show HomePage;`
- Dart/package import pass-through:
  `@import 'package:flutter/material.dart';`
  `@import 'package:flutter/services.dart' as services;`

### Child Slot Configuration (Optional)
FSX is generic and does not hardcode framework-specific constructor slots.
If a component uses non-standard slots (for example `content` instead of `child`),
configure this in your app `build.yaml`:

```yaml
targets:
  $default:
    builders:
      fsx_builder|fsxBuilder:
        options:
          single_child_slots:
            NavigationView: content
            ScaffoldPage: content
          named_slots:
            CardLayout:
              Header: header
              Body: body
          multi_child_tags:
            - Column
            - Row
            - Stack
```

## Example: App Root (`main.fsx`)

```fsx
@import 'package:flutter/material.dart';
@import '../pages/home/home_page.fsx' as HomePage;
@import '../pages/auth/login_page.fsx' as LoginPage;

@code {
final routes = <String, WidgetBuilder>{
  '/home': (_) => Scaffold(body: HomePage()),
  '/login': (_) => Scaffold(body: LoginPage()),
};
}
<MaterialApp initialRoute="/home" routes={routes}></MaterialApp>
```

## Example: Stateful Component

```fsx
@import 'package:flutter/material.dart';
@component(stateful: true)
@props {
  final String title;
}
@code {
void onSave() {}
}
@lifecycle {
@override
void initState() {
  super.initState();
}
@override
void dispose() {
  super.dispose();
}
}
<Column>
  <Text>{title}</Text>
  <ElevatedButton onPressed={onSave}><Text>Save</Text></ElevatedButton>
</Column>
```

## Generic Tag Support
FSX supports generic tag names and emits matching Dart constructor invocations:

```fsx
<ComboBox<String> selectedItem={selected}></ComboBox>
```

## Runtime Model
- FSX does not hardcode widget/event mappings; props are passed through as written
- State is normal Flutter state (`setState`, Riverpod, Bloc, etc.)
- Lifecycle methods are normal Flutter lifecycle methods in `@lifecycle`

## Validation
- FSX validates template syntax.
- Builder defaults to strict checks.
- If no component registry metadata is available, tag/prop existence checks are
  skipped (symbol/lifecycle checks still apply).
- Import crawling is enabled by default and can infer component props from Dart
  imports (`auto_component_registry_from_imports: true`).
  - Current scope: relative imports, same-package imports, and external
    `package:` imports resolvable via `.dart_tool/package_config.json`.
- In strict mode, once import crawling resolves component specs, unknown tags
  are reported as analysis errors.
- Final type/constructor validation comes from Dart/Flutter compiler.

## Typical Workflow
1. Start watcher: `dart run build_runner watch --delete-conflicting-outputs`
2. Run app: `flutter run`
3. Edit `.fsx` files
4. Let build_runner regenerate Dart

## Documentation
- [Getting Started](docs/getting-started.md)
- [Migration Guide](docs/migration-guide.md)
- [Troubleshooting](docs/troubleshooting.md)
- [FSX Language Spec v1](docs/fsx-language-spec-v1.md)
- [Compatibility Matrix](docs/compatibility-matrix.md)
- [Reference Examples](docs/reference-examples.md)
- [Advanced Examples](docs/advanced-examples.md)
- [Plugin API v1](docs/plugin-api.md)
- [Publishing and Versioning](docs/publishing-and-versioning.md)

## Migration Tooling
Apply build config codemod:

```bash
dart run melos run migrate:build-yaml
```

Check-only mode:

```bash
dart run melos exec --scope=fsx_builder -- dart run bin/fsx_migrate.dart --check
```

## CLI Diagnostics
FSX ships a basic diagnostics CLI that can be consumed by editor tooling:

```bash
dart run melos exec --scope=fsx -- dart run bin/fsx.dart analyze lib/src/app/main.fsx --json
```

- Exit code `0`: no diagnostics
- Exit code `1`: parse/analysis diagnostics found
- Exit code `66`: input file not found
- `--lsp` emits LSP `publishDiagnostics`-shaped payload (`uri`, `diagnostics`)
  for direct editor adapter integration.
- By default, CLI attempts to load source-map sidecar
  (`lib/generated/...fsx.map.json`) and attaches closest mapped node context
  per diagnostic.
- Disable map lookup with `--no-source-map` or override path with
  `--source-map <path>`.
- Map generated Dart positions back to FSX:
  `dart run melos exec --scope=fsx -- dart run bin/fsx.dart map lib/generated/page.fsx.map.json --line 42 --column 17 --json`

## Experimental LSP
Run minimal FSX language server shell (stdio):

```bash
dart run melos run lsp:serve
```

Current support:
- `initialize`
- `textDocument/didOpen`
- `textDocument/didChange` (full sync)
- `textDocument/didClose`
- `textDocument/hover`
- `textDocument/definition` for local FSX alias imports
- `textDocument/documentSymbol` (directives + template tree)
- `textDocument/completion` with context-aware suggestions:
  directives/snippets, tags/aliases, and expression symbols
- `textDocument/references` for local FSX import aliases
- `textDocument/prepareRename` and `textDocument/rename` for local FSX import aliases
- `shutdown` / `exit`

## Troubleshooting
- `Target of URI doesn't exist`: run build_runner first.
- Missing generated class: check filename-to-class mapping and import alias.
- Lifecycle errors: ensure `@component(stateful: true)` is set.

## License
BSD 3-Clause (`LICENSE`).
