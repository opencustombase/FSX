# FSX Plugin API (v1)

Date: 2026-02-26
Status: Stable for `fsx_codegen` element emission hooks.

## Scope

FSX exposes a codegen plugin contract that allows custom emission for template
elements without forking the framework.

## Public API

- `FsxCodegenPlugin`:
  - `String? emitElement(FsxElement element, FsxCodegenPluginContext context)`
  - Return `null` to use built-in generation.
- `FsxCodegenPluginContext`:
  - `emitElement(FsxElement element)`
  - `emitChildren(List<FsxNode> children)`
  - `emitValue(FsxValue value)`
  - `singleChildSlotFor(String tagName)`

Plugins are configured through `GenerationOptions.plugins`.

## Compatibility Contract

- The plugin interface above is versioned as v1.
- Additive methods are allowed in minor releases.
- Breaking signature/behavior changes require:
  - migration notes
  - compatibility tests
  - major-version release communication

## Reference Test Coverage

`packages/fsx_codegen/test/fsx_code_generator_test.dart` contains compatibility
tests validating:

- plugin override emission for handled tags
- fallback to built-in generation for unhandled tags
