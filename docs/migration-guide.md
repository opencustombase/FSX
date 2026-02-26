# FSX Migration Guide

## From permissive validation to strict mode
Recent FSX defaults enforce stricter checks.

Default behavior:
- `strict_mode: true`
- `auto_component_registry_from_imports: true`

If your templates previously relied on permissive behavior, use this migration flow.

## 1. Temporarily disable strict mode
In `build.yaml`:

```yaml
targets:
  $default:
    builders:
      fsx_builder|fsxBuilder:
        options:
          strict_mode: false
```

## 2. Fix templates incrementally
- Add missing `@import` lines for Dart/Flutter components used as tags.
- Rename invalid props to match constructor named parameters.
- Fix missing required props reported by analyzer.
- Remove children from components that do not accept child/children/content.

## 3. Re-enable strict mode
Set:

```yaml
strict_mode: true
```

Run:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## 4. Validate in CI
Add gates:
- `dart run melos run analyze`
- `dart run melos run test:all`

## Notes
- Unknown tag checks become meaningful once import crawling resolves component metadata.
- Final constructor/type validation still comes from Dart/Flutter compile checks.
