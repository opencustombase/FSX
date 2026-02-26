import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:fsx_parser/fsx_parser.dart';

import 'analysis_error.dart';
import 'analysis_result.dart';
import 'component_registry.dart';
import 'component_spec.dart';
import 'symbol.dart';
import 'symbol_kind.dart';
import 'symbol_table.dart';

class FsxAnalyzer {
  final ComponentRegistry registry;
  final Set<String> knownSymbols;
  final bool allowUnknownTags;
  final bool allowUnknownProps;
  final bool allowUnknownExpressionSymbols;

  FsxAnalyzer({
    required this.registry,
    Set<String>? knownSymbols,
    this.allowUnknownTags = false,
    this.allowUnknownProps = false,
    this.allowUnknownExpressionSymbols = false,
  }) : knownSymbols = knownSymbols ?? <String>{};

  AnalysisResult analyze(FsxFile ast) {
    final symbols = SymbolTable();
    for (final symbol in knownSymbols) {
      symbols.define(
        Symbol(name: symbol, kind: SymbolKind.variable, dartType: null),
      );
    }

    for (final import in ast.imports) {
      if (import.alias != null && import.alias!.isNotEmpty) {
        symbols.define(
          Symbol(
            name: import.alias!,
            kind: SymbolKind.importAlias,
            dartType: null,
          ),
        );
      }
    }

    if (ast.codeBlock != null) {
      for (final symbol in _extractDeclaredSymbolsFromCode(
        ast.codeBlock!.dartCode,
      )) {
        symbols.define(
          Symbol(name: symbol, kind: SymbolKind.variable, dartType: null),
        );
      }
    }
    if (ast.propsBlock != null) {
      for (final symbol in _extractDeclaredSymbolsFromProps(
        ast.propsBlock!.dartCode,
      )) {
        symbols.define(
          Symbol(name: symbol, kind: SymbolKind.variable, dartType: null),
        );
      }
    }

    final errors = <AnalysisError>[];
    if (ast.lifecycleBlock != null &&
        (ast.component == null || !ast.component!.stateful)) {
      errors.add(
        AnalysisError(
          code: 'lifecycle.requires_stateful',
          message:
              'Lifecycle block requires @component(stateful: true) declaration.',
          span: ast.lifecycleBlock!.span,
        ),
      );
    }
    _validateElement(ast.root, symbols, errors);

    return AnalysisResult(ast: ast, symbols: symbols, errors: errors);
  }

  void _validateElement(
    FsxElement element,
    SymbolTable symbols,
    List<AnalysisError> errors,
  ) {
    if (_isControlFlowDirective(element.tagName)) {
      _validateControlFlowDirective(element, symbols, errors);
      return;
    }

    if (registry.isEmpty) {
      for (final attr in element.attributes) {
        final value = attr.value;
        if (value is FsxExpressionValue) {
          _validateExpression(value.expression, attr.span, symbols, errors);
        }
      }
      for (final child in element.children) {
        if (child is FsxElement) {
          _validateElement(child, symbols, errors);
        } else if (child is FsxInterpolation) {
          _validateExpression(child.expression, child.span, symbols, errors);
        } else if (child is FsxExpressionNode) {
          _validateExpression(child.expression, child.span, symbols, errors);
        }
      }
      return;
    }

    final spec = registry.resolveTag(element.tagName);
    if (spec == null) {
      if (allowUnknownTags) {
        for (final attr in element.attributes) {
          final value = attr.value;
          if (value is FsxExpressionValue) {
            _validateExpression(value.expression, attr.span, symbols, errors);
          }
        }
        for (final child in element.children) {
          if (child is FsxElement) {
            _validateElement(child, symbols, errors);
          } else if (child is FsxInterpolation) {
            _validateExpression(child.expression, child.span, symbols, errors);
          } else if (child is FsxExpressionNode) {
            _validateExpression(child.expression, child.span, symbols, errors);
          }
        }
        return;
      }
      errors.add(
        AnalysisError(
          code: 'tag.unknown',
          message: _unknownTagMessage(element.tagName),
          span: element.span,
        ),
      );
      return;
    }

    _validateProps(element, spec, symbols, errors);

    if (!spec.allowsChildren && element.children.isNotEmpty) {
      errors.add(
        AnalysisError(
          code: 'children.disallowed',
          message: 'Component ${spec.name} does not allow children.',
          span: element.span,
        ),
      );
    }

    for (final child in element.children) {
      if (child is FsxElement) {
        _validateElement(child, symbols, errors);
      } else if (child is FsxInterpolation) {
        _validateExpression(child.expression, child.span, symbols, errors);
      } else if (child is FsxExpressionNode) {
        _validateExpression(child.expression, child.span, symbols, errors);
      }
    }
  }

  void _validateProps(
    FsxElement element,
    ComponentSpec spec,
    SymbolTable symbols,
    List<AnalysisError> errors,
  ) {
    final provided = <String>{};

    for (final attr in element.attributes) {
      provided.add(attr.name);

      final prop = spec.props[attr.name];
      if (prop == null) {
        if (allowUnknownProps) {
          final value = attr.value;
          if (value is FsxExpressionValue) {
            _validateExpression(value.expression, attr.span, symbols, errors);
          }
          continue;
        }
        errors.add(
          AnalysisError(
            code: 'prop.unknown',
            message: 'Unknown prop "${attr.name}" for ${spec.name}.',
            span: attr.span,
          ),
        );
        continue;
      }

      final value = attr.value;
      if (value is FsxLiteralValue) {
        if (prop.type != 'String' && prop.type != 'dynamic') {
          errors.add(
            AnalysisError(
              code: 'prop.type.mismatch',
              message:
                  'Literal value for "${attr.name}" is String but expected ${prop.type}.',
              span: attr.span,
            ),
          );
        }
      } else if (value is FsxExpressionValue) {
        _validateExpression(value.expression, attr.span, symbols, errors);
      }
    }

    for (final prop in spec.props.values) {
      if (prop.required && !provided.contains(prop.name)) {
        errors.add(
          AnalysisError(
            code: 'prop.required.missing',
            message: 'Missing required prop "${prop.name}" for ${spec.name}.',
            span: element.span,
          ),
        );
      }
    }
  }

  void _validateExpression(
    String expression,
    SourceSpan span,
    SymbolTable symbols,
    List<AnalysisError> errors,
  ) {
    if (allowUnknownExpressionSymbols) {
      return;
    }
    final token = _extractRootIdentifier(expression);
    if (token == null) {
      return;
    }

    if (_isLanguageLiteral(token)) {
      return;
    }

    if (symbols.lookup(token) == null) {
      errors.add(
        AnalysisError(
          code: 'expression.symbol.unknown',
          message: 'Unknown symbol "$token" in expression.',
          span: span,
        ),
      );
    }
  }

  bool _isControlFlowDirective(String tagName) {
    return tagName == 'fsx:if' || tagName == 'fsx:for';
  }

  void _validateControlFlowDirective(
    FsxElement element,
    SymbolTable symbols,
    List<AnalysisError> errors,
  ) {
    if (element.tagName == 'fsx:if') {
      final condition = _findAttr(element, 'condition');
      if (condition == null) {
        errors.add(
          AnalysisError(
            code: 'directive.if.condition.missing',
            message: '<fsx:if> requires condition={...}.',
            span: element.span,
          ),
        );
      } else if (condition.value is! FsxExpressionValue) {
        errors.add(
          AnalysisError(
            code: 'directive.if.condition.invalid',
            message: '<fsx:if> condition must be an expression value.',
            span: condition.span,
          ),
        );
      } else {
        _validateExpression(
          (condition.value as FsxExpressionValue).expression,
          condition.span,
          symbols,
          errors,
        );
      }
      for (final child in element.children) {
        if (child is FsxElement) {
          _validateElement(child, symbols, errors);
        } else if (child is FsxInterpolation) {
          _validateExpression(child.expression, child.span, symbols, errors);
        } else if (child is FsxExpressionNode) {
          _validateExpression(child.expression, child.span, symbols, errors);
        }
      }
      return;
    }

    if (element.tagName == 'fsx:for') {
      final eachAttr = _findAttr(element, 'each');
      if (eachAttr == null) {
        errors.add(
          AnalysisError(
            code: 'directive.for.each.missing',
            message: '<fsx:for> requires each={...}.',
            span: element.span,
          ),
        );
      } else if (eachAttr.value is! FsxExpressionValue) {
        errors.add(
          AnalysisError(
            code: 'directive.for.each.invalid',
            message: '<fsx:for> each must be an expression value.',
            span: eachAttr.span,
          ),
        );
      } else {
        _validateExpression(
          (eachAttr.value as FsxExpressionValue).expression,
          eachAttr.span,
          symbols,
          errors,
        );
      }

      final asAttr = _findAttr(element, 'as');
      String? alias;
      if (asAttr == null) {
        errors.add(
          AnalysisError(
            code: 'directive.for.as.missing',
            message: '<fsx:for> requires as="item".',
            span: element.span,
          ),
        );
      } else {
        alias = _aliasValue(asAttr.value);
        final validAlias = alias != null &&
            RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(alias);
        if (!validAlias) {
          errors.add(
            AnalysisError(
              code: 'directive.for.as.invalid',
              message: '<fsx:for> as must be a valid Dart identifier.',
              span: asAttr.span,
            ),
          );
          alias = null;
        }
      }

      final scoped = SymbolTable(localSymbols: {...symbols.localSymbols});
      if (alias != null) {
        scoped.define(
          Symbol(name: alias, kind: SymbolKind.variable, dartType: null),
        );
      }

      for (final child in element.children) {
        if (child is FsxElement) {
          _validateElement(child, scoped, errors);
        } else if (child is FsxInterpolation) {
          _validateExpression(child.expression, child.span, scoped, errors);
        } else if (child is FsxExpressionNode) {
          _validateExpression(child.expression, child.span, scoped, errors);
        }
      }
    }
  }

  FsxAttribute? _findAttr(FsxElement element, String name) {
    for (final attr in element.attributes) {
      if (attr.name == name) {
        return attr;
      }
    }
    return null;
  }

  String? _aliasValue(FsxValue value) {
    if (value is FsxLiteralValue) {
      return value.value.trim();
    }
    if (value is FsxExpressionValue) {
      return value.expression.trim();
    }
    return null;
  }

  String _unknownTagMessage(String tagName) {
    final all = <String>{...registry.builtIns.keys, ...registry.imported.keys};
    final suggestion = _closest(tagName, all.toList());
    if (suggestion == null) {
      return 'Unknown tag "$tagName".';
    }
    return 'Unknown tag "$tagName". Did you mean "$suggestion"?';
  }

  String? _closest(String target, List<String> candidates) {
    if (candidates.isEmpty) {
      return null;
    }
    var bestDistance = 1 << 30;
    String? best;
    for (final candidate in candidates) {
      final dist = _levenshtein(target, candidate);
      if (dist < bestDistance) {
        bestDistance = dist;
        best = candidate;
      }
    }
    if (bestDistance > 3) {
      return null;
    }
    return best;
  }

  int _levenshtein(String a, String b) {
    final m = a.length;
    final n = b.length;
    final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));

    for (var i = 0; i <= m; i++) {
      dp[i][0] = i;
    }
    for (var j = 0; j <= n; j++) {
      dp[0][j] = j;
    }

    for (var i = 1; i <= m; i++) {
      for (var j = 1; j <= n; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        final del = dp[i - 1][j] + 1;
        final ins = dp[i][j - 1] + 1;
        final sub = dp[i - 1][j - 1] + cost;
        var best = del;
        if (ins < best) {
          best = ins;
        }
        if (sub < best) {
          best = sub;
        }
        dp[i][j] = best;
      }
    }

    return dp[m][n];
  }

  String? _extractRootIdentifier(String expression) {
    final match = RegExp(
      r'\b([A-Za-z_][A-Za-z0-9_]*)\b',
    ).firstMatch(expression);
    if (match == null) {
      return null;
    }
    return match.group(1);
  }

  bool _isLanguageLiteral(String token) {
    if (token.isNotEmpty && token[0].toUpperCase() == token[0]) {
      return true;
    }
    return token == 'true' ||
        token == 'false' ||
        token == 'null' ||
        token == 'const';
  }

  Set<String> _extractDeclaredSymbolsFromCode(String dartCode) {
    final unit = parseString(
      content: '''
class _FsxCodeScope {
  void _scope() {
    $dartCode
  }
}
''',
      throwIfDiagnostics: false,
    ).unit;
    final found = <String>{};

    for (final cls in unit.declarations.whereType<ClassDeclaration>()) {
      for (final member in cls.members) {
        if (member is MethodDeclaration) {
          found.add(member.name.lexeme);
          final body = member.body;
          body.visitChildren(_SymbolCollectingVisitor(found));
        }
      }
    }
    return found;
  }

  Set<String> _extractDeclaredSymbolsFromProps(String dartCode) {
    final unit = parseString(
      content: 'class _FsxPropsScope { $dartCode }',
      throwIfDiagnostics: false,
    ).unit;
    final found = <String>{};
    for (final cls in unit.declarations.whereType<ClassDeclaration>()) {
      for (final member in cls.members.whereType<FieldDeclaration>()) {
        for (final variable in member.fields.variables) {
          found.add(variable.name.lexeme);
        }
      }
    }
    return found;
  }
}

class _SymbolCollectingVisitor extends RecursiveAstVisitor<void> {
  final Set<String> sink;

  _SymbolCollectingVisitor(this.sink);

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    sink.add(node.name.lexeme);
    super.visitVariableDeclaration(node);
  }

  @override
  void visitFunctionDeclarationStatement(FunctionDeclarationStatement node) {
    sink.add(node.functionDeclaration.name.lexeme);
    super.visitFunctionDeclarationStatement(node);
  }
}
