# FSX Framework Parity Task List

Date: 2026-02-26
Scope: Bring FSX from compile-time Flutter DSL to production-grade framework tooling comparable in engineering rigor to mature frameworks.

## Priority Legend
- P0: Blocking correctness/reliability gaps
- P1: Core framework capability gaps
- P2: Developer experience and ecosystem expansion

## P0 - Correctness and Compiler Reliability

- [x] Add strict mode as default for template validation in `fsx_builder`.
  - Deliverables:
    - Flip default analyzer behavior to disallow unknown tags/props/symbols.
    - Add opt-out config flag for permissive mode.
    - Improve error messages with actionable fixes.
  - Acceptance criteria:
    - Invalid tags/props/symbols fail generation by default.
    - Migration path documented for projects relying on permissive behavior.

- [x] Remove static "known tags" dependency by resolving tags from Dart types/imports.
  - Deliverables:
    - Resolve `<Tag>` against in-scope Dart symbols using analyzer APIs (SDK, package imports, local imports).
    - Validate constructor existence and named parameters directly from resolved class/constructor metadata.
    - Keep an optional override registry only for non-Dart/custom transform tags.
  - Progress:
    - Added opt-in import crawling for local/self-package Dart imports in builder to infer component props without manual FSX lists.
    - Made import crawling default in builder and tightened strict unknown-tag enforcement when a resolved registry is available.
  - Acceptance criteria:
    - Flutter widgets/components do not require manual registration in FSX.
    - Tag/prop validation works from actual project imports, not curated lists.

- [x] Replace regex-based symbol extraction with Dart AST-backed analysis.
  - Deliverables:
    - Parse `@code` and `@props` using analyzer APIs.
    - Resolve identifiers used inside expressions against a real symbol table.
    - Remove capitalized-token heuristic.
    - Reuse the same analyzer session for symbol + tag + prop resolution.
  - Acceptance criteria:
    - Complex Dart declarations are recognized correctly.
    - False positives/false negatives for symbol errors are reduced and covered by tests.

- [x] Harden parser string/expression handling.
  - Deliverables:
    - Support escaped quotes and explicit unclosed-string parse errors.
    - Improve recovery behavior after malformed attributes/directives.
    - Add spans for all parser failure paths.
  - Acceptance criteria:
    - Malformed string cases produce deterministic parse errors with correct spans.
    - New tests cover escaping, nesting, and broken syntax recovery.

- [x] Replace brittle codegen heuristics for list expansion and props parsing.
  - Deliverables:
    - Stop using string contains checks like `.map(` for spread logic.
    - Parse `@props` declarations structurally instead of `split(';')`.
  - Acceptance criteria:
    - Generator output remains stable for existing fixtures.
    - Complex expressions and prop declarations compile correctly.

- [x] Fix analyzer warning failures and enforce clean static analysis.
  - Deliverables:
    - Resolve current `unnecessary_cast` warning.
    - Add CI gate requiring zero warnings for all packages.
  - Acceptance criteria:
    - `dart run melos run analyze` passes cleanly.
    - CI blocks merges on warnings/errors.

## P1 - Framework Language and Runtime Model

- [x] Define FSX language spec v1.
  - Deliverables:
    - Grammar doc for directives, expressions, tags, and imports.
    - Behavior spec for child/slot semantics and whitespace rules.
    - Backward-compatibility policy.
  - Acceptance criteria:
    - Spec examples match parser/generator behavior.
    - Versioned changes documented with migration notes.

- [x] Add first-class control flow constructs.
  - Deliverables:
    - Syntax for conditionals and iteration (instead of expression hacks).
    - Keying semantics for list rendering.
  - Acceptance criteria:
    - No need for fragile expression-node workarounds for common UI flow.
    - Tests validate generated Dart for nested and keyed branches/lists.

- [x] Expand component model capabilities.
  - Deliverables:
    - Better typed props handling (defaults, requiredness, nullable behavior).
    - Slot model improvements (named slots, multiple slots).
    - Stateful lifecycle validation coverage.
  - Progress:
    - Switched codegen `@props` parsing from regex to analyzer AST.
    - Added builder/codegen named slot mapping by child tag (`named_slots`).
    - Added constructor default propagation for `@props` initializers (`this.prop = default`) while preserving required/nullable behavior for non-initialized fields.
    - Fixed `late` prop constructor behavior (inject non-initialized `late` fields via ctor, preserve declaration-initialized `late` fields).
  - Acceptance criteria:
    - Generated constructor signatures are deterministic and type-safe.
    - Slot behavior is explicit and documented.

- [x] Make entrypoint generation configurable.
  - Deliverables:
    - Configurable source entry path and output target(s).
    - Support multiple app entrypoints/flavors.
  - Acceptance criteria:
    - Teams can generate different app bootstrap files without code forks.

## P1 - Toolchain and IDE Integration

- [x] Build an LSP/analysis plugin for `.fsx`.
  - Deliverables:
    - Inline diagnostics, hover info, autocomplete for tags/props/symbols.
    - Go-to-definition and rename for FSX symbols/imports.
  - Acceptance criteria:
    - Common edit workflows work without switching to generated Dart.
  - Progress:
    - Added FSX diagnostics CLI foundation: `packages/fsx/bin/fsx.dart analyze <file> --json`.
    - Emits machine-readable parse/analysis diagnostics and stable exit codes for editor integration.
    - Added optional source-map correlation in CLI diagnostics (`sourceMapPath`, `sourceMapNode`) with auto sidecar discovery and opt-out flag.
    - Added `--lsp` output mode emitting `publishDiagnostics`-shaped JSON for editor adapters.
    - Scaffolded `packages/fsx_lsp` minimal stdio server handling `initialize`, document sync notifications, diagnostics publishing, and graceful shutdown/exit flow.
    - Added `textDocument/hover` support with AST span lookup over open FSX documents.
    - Added `textDocument/definition` support for local FSX alias imports (`@import './x.fsx' as Alias;`).
    - Added `textDocument/documentSymbol` support for FSX directives and hierarchical template element outline.
    - Added `textDocument/completion` support for directives, common tag names, control-flow tags, current-file tags, and import aliases.
    - Added context-aware completion filtering (directive vs tag vs expression contexts) and snippet `insertText` for directives.
    - Added `textDocument/rename` support for local FSX import aliases (renames alias declaration and tag usages in-file).
    - Added `textDocument/prepareRename` and `textDocument/references` for local FSX import aliases.

- [x] Improve error UX and diagnostics.
  - Deliverables:
    - Structured errors with codes, context snippets, and fix hints.
    - Consistent parse/analyze/codegen error formatting.
  - Acceptance criteria:
    - Developers can resolve errors from a single message without debugging generated files.

- [x] Add snapshot/golden tests for generated output at scale.
  - Deliverables:
    - Fixture matrix for parser+analyzer+codegen end-to-end.
    - Stability checks across Dart/Flutter versions.
  - Acceptance criteria:
    - Regressions in output shape are caught before merge.

- [x] Add framework devtools integration.
  - Deliverables:
    - Source mapping from generated Dart back to `.fsx` spans.
    - Inspector/debug support that points to FSX template origins.
  - Acceptance criteria:
    - Runtime/build errors can be traced to `.fsx` lines directly in tooling.
  - Progress:
    - Added optional builder `emit_source_map` output producing `*.fsx.map.json` sidecars with node-level FSX spans.
    - Sidecar includes source path, generated path, component class name, and structured node mappings.
    - CLI now consumes sidecars to attach nearest mapped FSX node context to diagnostics.
    - Sidecars now include generated Dart ranges for emitted element constructor calls.
    - Added CLI `fsx map <source-map> --line --column` to resolve generated positions back to FSX nodes/spans.

- [x] Define and stabilize extension/plugin API.
  - Deliverables:
    - Public API for custom directives, transforms, and codegen hooks.
    - Versioned contract and compatibility tests for plugin behavior.
  - Acceptance criteria:
    - Third-party extensions can be authored without forking FSX.
  - Progress:
    - Added `fsx_codegen` plugin hooks via `FsxCodegenPlugin` + `FsxCodegenPluginContext`.
    - Exposed plugin registration through `GenerationOptions.plugins`.
    - Added compatibility tests for plugin override and fallback behavior.
    - Added versioned plugin API contract doc (`docs/plugin-api.md`).

## P2 - Ecosystem and Distribution

- [ ] Publish packages and establish semantic versioning.
  - Deliverables:
    - Move from `publish_to: none` to published artifacts.
    - Changelog, release notes, and deprecation policy.
  - Acceptance criteria:
    - Consumers can depend on versioned releases from pub.
  - Progress:
    - Added root `CHANGELOG.md` baseline.
    - Added `docs/publishing-and-versioning.md` with semver, publish checklist, and deprecation policy.

- [x] Set up CI/CD and release automation.
  - Deliverables:
    - GitHub Actions for format/analyze/test on PRs.
    - Tag-based release pipeline for multi-package publishing.
  - Acceptance criteria:
    - No manual release-critical steps.
    - Main branch always green.

- [x] Add supply-chain and security release checks.
  - Deliverables:
    - Dependency scanning and license checks in CI.
    - Provenance/SBOM generation for published artifacts.
  - Acceptance criteria:
    - Releases include automated security and compliance signals.

- [x] Expand docs and reference implementations.
  - Deliverables:
    - “Getting started”, migration guides, and troubleshooting matrix.
    - Multiple real-world examples (routing, forms, state management, theming).
  - Acceptance criteria:
    - New users can ship an app without source diving.
  - Progress:
    - Added `docs/getting-started.md`, `docs/migration-guide.md`, and `docs/troubleshooting.md`.
    - Updated root README docs index and refreshed `examples/basic_app/README.md` with FSX workflow.
    - Added `docs/reference-examples.md` covering routing, forms, state management, theming, and slot composition patterns.

- [x] Add codemods and migration tooling.
  - Deliverables:
    - CLI codemods for breaking syntax/config updates.
    - Upgrade guide per release with automated checks.
  - Acceptance criteria:
    - Major upgrades are scriptable and low-risk for adopters.
  - Progress:
    - Added `packages/fsx_builder/bin/fsx_migrate.dart` codemod for `build.yaml` strict/default migration.
    - Added `--check` mode for CI automation and tests for migration scenarios.

- [x] Define framework compatibility strategy.
  - Deliverables:
    - Compatibility matrix for Flutter/Dart versions and major libraries.
    - Policy for breakages and support windows.
  - Acceptance criteria:
    - Upgrade expectations are explicit and predictable.

## P2 - Performance and Production Readiness

- [x] Add performance benchmarks.
  - Deliverables:
    - Parse/analyze/codegen throughput benchmarks with baselines.
    - Large-template stress tests.
  - Acceptance criteria:
    - Performance regressions are detected automatically.

- [x] Add production diagnostics and observability hooks.
  - Deliverables:
    - Build-time profiling output and optional verbose trace mode.
    - Better integration with Flutter dev tooling for source mapping.
  - Progress:
    - Added builder options `profile_compile` and `trace_compile` with timing and trace logs.
  - Acceptance criteria:
    - Teams can diagnose compile bottlenecks and template-origin issues quickly.

- [x] Introduce governance and RFC process for language changes.
  - Deliverables:
    - RFC template, review workflow, and decision records.
    - Criteria for experimental vs stable features.
  - Acceptance criteria:
    - Language/toolchain evolution is predictable and externally reviewable.

## Multi-Pass Completeness Checklist

- [x] Pass 1: map direct issues from current codebase review to explicit tasks.
- [x] Pass 2: add missing categories for language spec, IDE, CI/CD, packaging, and compatibility policy.
- [x] Pass 3: add acceptance criteria for each major task and prioritize by delivery risk.

## Suggested Delivery Order

1. P0 correctness and strict validation defaults.
2. Parser/analyzer/codegen structural hardening.
3. Language spec + control flow + component model formalization.
4. IDE plugin + diagnostics UX.
5. CI/CD, publishing, security checks, docs, compatibility matrix, and performance benchmarking.
