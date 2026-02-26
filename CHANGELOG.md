# Changelog

## 0.1.0 - 2026-02-26

Initial public framework baseline, including:

- strict-by-default template validation
- import-driven component/tag/prop resolution
- AST-backed `@props` parsing and symbol validation
- control-flow directives (`fsx:if`, `fsx:for`)
- optional source-map sidecars and generated-position mapping CLI
- experimental LSP server with diagnostics, hover, definition, completion,
  document symbols, references, and rename for import aliases
- plugin API v1 for custom codegen element emission hooks
