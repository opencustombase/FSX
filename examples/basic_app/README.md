# basic_app

Reference Flutter app demonstrating FSX builder integration.

## Run
```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

## Development loop
```bash
dart run build_runner watch --delete-conflicting-outputs
```

Edit `.fsx` files under `lib/src/**` and let generated Dart refresh under
`lib/generated/**`.

## Builder config
See [`build.yaml`](build.yaml) for:
- strict template validation
- auto component registry inference from imports
- entrypoint generation

## Extended references
For production patterns beyond this minimal app, see:
- `docs/reference-examples.md` (routing, forms, state management, theming, slots)

## Local example templates
Additional runnable FSX samples live under:
- `lib/src/examples/control_flow.fsx`
- `lib/src/examples/imports_and_aliases.fsx`
- `lib/src/examples/stateful_props_lifecycle.fsx`
- `lib/src/examples/generics_and_spread.fsx`
