# FSX Language Spec v1 (Draft)

Status: Draft  
Last updated: 2026-02-26

## 1. File Shape

An FSX file consists of zero or more directives followed by exactly one root element.

Directives (optional):
- `@import '...';`
- `@component(stateful: true|false)`
- `@props { ... }`
- `@code { ... }`
- `@lifecycle { ... }`

Root:
- Exactly one XML-like element, e.g. `<Column>...</Column>`.

## 2. Imports

Syntax:
- `@import 'package:flutter/material.dart';`
- `@import '../path/widget.fsx' as WidgetName;`
- `@import 'package:foo/bar.dart' as alias;`
- `@import 'package:foo/bar.dart' show A, B;`

Semantics:
- `.fsx` imports are rewritten to `.g.dart`.
- Alias on `.fsx` imports maps to `show <AliasClass>`.
- Alias on Dart imports maps to `as <alias>`.

## 3. Components

Syntax:
- `@component(stateful: true)`
- `@component(stateful: false)`

Semantics:
- If absent, component defaults to stateless generation.
- `@lifecycle` is valid only when `stateful: true`.

## 4. Props

Syntax:
- Dart field declarations inside `@props { ... }`.

Examples:
- `final String title;`
- `final int? count;`
- `final ValueChanged<String>? onChanged;`

Semantics:
- Props become fields on generated widget class.
- Non-nullable props without initializers become `required` constructor args.
- Props with initializers become optional constructor args with defaults.
- `late` props without initializers are constructor-injected (required if non-nullable).
- `late` props with declaration initializers stay declaration-initialized (no ctor arg).

## 5. Code and Lifecycle Blocks

- `@code` content is copied into generated class body.
- `@lifecycle` content is copied into generated `State` class body.

## 6. Elements, Attributes, and Children

### Elements

Syntax:
- `<Tag></Tag>`
- `<Tag />`
- Generic tags supported: `<Tag<T>>...</Tag>`

### Attributes

Syntax:
- String literal: `title="Hello"` or `title='Hello'`
- Expression: `value={someExpression}`

### Children

Supported child node kinds:
- Element child: `<Text>...</Text>`
- Text node
- Interpolation: `{expression}`

### Control-Flow Elements

FSX reserves two element tags for template control flow:

- Conditional:
  - `<fsx:if condition={expression}> ... </fsx:if>`
  - `condition` is required and must be an expression.
- Iteration:
  - `<fsx:for each={expression} as="item"> ... </fsx:for>`
  - `each` is required and must be an expression.
  - `as` is required and must be a valid Dart identifier.
  - The alias introduced by `as` is available inside the loop body.

Explicit spread form (recommended):
- `{...items.map((x) => ItemTile(item: x))}`

Backward compatibility:
- Plain `.map(...)` expressions are still auto-spread by heuristic.

## 7. Validation Model

- Parser validates syntax and emits span-based errors.
- Analyzer validates:
  - symbol references in expressions
  - lifecycle/stateful consistency
  - tag/prop constraints when registry metadata is available
- If no component registry metadata is configured, unknown tag/prop checks are skipped.

## 7.1 Slot Mapping Configuration (Builder)

Builder-level options may map child nodes into named constructor slots:

- `single_child_slots`: map parent tag -> single-child slot (default `child`)
- `named_slots`: map parent tag -> child tag -> slot name
  - Example: `CardLayout` + `Header` child emits `header: Header(...)`.

## 8. Generation Model

- Output is standard Dart/Flutter source.
- No runtime FSX VM exists; FSX is compile-time only.

## 9. Compatibility Policy (v1 Draft)

- Additive syntax/features should be backward compatible.
- Breaking syntax changes require:
  - migration guide
  - codemod (when possible)
  - minor/major version communication in release notes
