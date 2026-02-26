# FSX Getting Started

## Prerequisites
- Flutter SDK installed and on `PATH`
- Dart SDK matching your Flutter channel
- Existing Flutter app or `flutter create` project

## 1. Add dependencies
In your app `pubspec.yaml`:

```yaml
dev_dependencies:
  build_runner: ^2.4.13
  fsx_builder:
    git:
      url: https://github.com/rvillaver/fsx.git
      path: packages/fsx_builder
```

Then run:

```bash
flutter pub get
```

## 2. Configure builders
Create `build.yaml` in your app root:

```yaml
targets:
  $default:
    builders:
      fsx_builder|fsxBuilder:
        enabled: true
        options:
          strict_mode: true
          auto_component_registry_from_imports: true
      fsx_builder|fsxEntrypointBuilder:
        enabled: true
```

## 3. Add FSX files
Create:
- `lib/src/app/main.fsx`
- any page/component `.fsx` files in `lib/src/**`

Example `lib/src/app/main.fsx`:

```fsx
@import 'package:flutter/material.dart';

<MaterialApp
  home={Scaffold(
    body: Center(child: Text('Hello FSX')),
  )}
></MaterialApp>
```

## 4. Generate Dart
Run one-time build:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Or watch mode:

```bash
dart run build_runner watch --delete-conflicting-outputs
```

## 5. Run app
Start Flutter normally:

```bash
flutter run
```

Generated output is under `lib/generated/**` and `lib/main.dart` (entrypoint builder).
