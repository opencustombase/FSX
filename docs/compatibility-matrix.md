# FSX Compatibility Matrix (Draft)

Last updated: 2026-02-26

| FSX | Dart SDK | Flutter | Status |
| --- | --- | --- | --- |
| 0.1.x | >=3.3.0 <4.0.0 | stable channel (current) | Supported |

## Notes

- FSX generates plain Dart code and relies on Flutter/Dart toolchains for final type and constructor checks.
- Compatibility is validated by CI analyze/test workflows in this repository.
- Any breaking toolchain change should be documented in release notes with migration guidance.
