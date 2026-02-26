# FSX Troubleshooting

## `Target of URI doesn't exist` for generated files
Cause:
- Build step has not generated `.g.dart` output yet.

Fix:
```bash
dart run build_runner build --delete-conflicting-outputs
```

## Unknown tag errors in strict mode
Cause:
- Tag not resolvable from imported components.

Fix:
- Add explicit `@import` for the Dart file/package exporting the component.
- Confirm the component has a discoverable constructor.

## Unknown prop errors
Cause:
- Attribute name does not match any named constructor parameter.

Fix:
- Rename FSX attribute to the matching Dart named parameter.
- Check default/requiredness expectations in the component constructor.

## `children.disallowed` errors
Cause:
- Component constructor has no `child`, `children`, or `content` slot inferred.

Fix:
- Remove nested nodes.
- Or update component constructor to accept a child slot.

## Lifecycle block error: `lifecycle.requires_stateful`
Cause:
- `@lifecycle` used without `@component(stateful: true)`.

Fix:
```fsx
@component(stateful: true)
```

## Build diagnostics
Enable builder diagnostics in `build.yaml`:

```yaml
trace_compile: true
profile_compile: true
```

- `trace_compile` prints per-file compile traces.
- `profile_compile` prints compile timing per file.
