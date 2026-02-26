# Publishing and Versioning Policy

Date: 2026-02-26

## Versioning

FSX uses semantic versioning per package:

- MAJOR: breaking API/language/config changes
- MINOR: backward-compatible features
- PATCH: backward-compatible fixes

Multi-package releases should keep coherent versions where practical.

## Release Artifacts

Each release must include:

- updated package `version` fields
- changelog entries
- migration notes for breaking changes
- CI passing (`format`, `analyze`, `test`)

## Publish Checklist

1. Remove `publish_to: none` in packages intended for pub release.
2. Validate package metadata (`description`, `homepage`, `repository`, `license`).
3. Run:
   - `dart run melos run analyze`
   - `dart run melos run test:all`
4. Dry-run publish per package:
   - `dart pub publish --dry-run`
5. Publish packages in dependency-safe order.
6. Tag release and attach notes/changelog summary.

## Deprecation Policy

- Mark deprecated APIs/features with migration path in docs.
- Maintain deprecated behavior for at least one minor release when possible.
- Remove deprecated behavior only in major releases.
