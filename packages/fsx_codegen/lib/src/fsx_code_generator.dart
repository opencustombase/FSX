import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_parser/fsx_parser.dart';

import 'codegen_error.dart';
import 'dart_emitter.dart';
import 'generation_options.dart';
import 'generation_result.dart';
import 'plugin.dart';

class FsxCodeGenerator {
  final GenerationOptions options;

  const FsxCodeGenerator({required this.options});

  GenerationResult generate(AnalysisResult analysis) {
    if (analysis.hasErrors) {
      return const GenerationResult(
        outputDart: null,
        errors: [
          CodegenError(
            code: 'analysis.failed',
            message: 'Cannot generate code while analysis has errors.',
            span: null,
          ),
        ],
      );
    }

    try {
      final emitter = DartEmitter();
      _emitHeader(emitter, analysis.ast);
      _emitClass(emitter, analysis.ast);
      return GenerationResult(outputDart: emitter.build(), errors: const []);
    } catch (e) {
      return GenerationResult(
        outputDart: null,
        errors: [
          CodegenError(
            code: 'generation.failed',
            message: e.toString(),
            span: null,
          ),
        ],
      );
    }
  }

  void _emitHeader(DartEmitter emitter, FsxFile file) {
    emitter.writeln('// GENERATED CODE - DO NOT MODIFY BY HAND');
    emitter.writeln(
      '// ignore_for_file: prefer_const_constructors_in_immutables, unused_element',
    );
    emitter.writeln();
    for (final directive in file.imports) {
      emitter.writeln(_emitImportDirective(directive));
    }
    emitter.writeln();
  }

  String _emitImportDirective(FsxImportDirective directive) {
    final isFsxImport = directive.packageUri.endsWith('.fsx');
    final uri = isFsxImport
        ? directive.packageUri.replaceFirst(RegExp(r'\.fsx$'), '.g.dart')
        : directive.packageUri;
    final parts = <String>["import '$uri'"];
    final symbolAlias = directive.alias != null && directive.alias!.isNotEmpty
        ? directive.alias!
        : null;
    if (directive.showSymbols.isNotEmpty) {
      parts.add('show ${directive.showSymbols.join(', ')}');
    } else if (symbolAlias != null) {
      if (isFsxImport) {
        // FSX local imports use shorthand: @import './x.fsx' as MyWidget;
        parts.add('show $symbolAlias');
      } else {
        // External imports keep normal Dart aliasing.
        parts.add('as $symbolAlias');
      }
    }
    return '${parts.join(' ')};';
  }

  void _emitClass(DartEmitter emitter, FsxFile file) {
    final root = file.root;
    final className = options.className;
    final isStateful = file.component?.stateful ?? options.stateful;
    final props = _parseProps(file.propsBlock?.dartCode ?? '');

    emitter.writeln(
      'class $className extends ${isStateful ? 'StatefulWidget' : 'StatelessWidget'} {',
    );
    emitter.indentLevel++;
    for (final prop in props) {
      emitter.writeln(prop.declaration);
    }
    if (props.isNotEmpty) {
      emitter.writeln();
    }

    final ctorParams = <String>['super.key'];
    for (final prop in props) {
      if (prop.isLate && prop.hasDeclarationInitializer) {
        continue;
      }
      if (prop.constructorDefault != null) {
        ctorParams.add('this.${prop.name} = ${prop.constructorDefault}');
        continue;
      }
      ctorParams.add(
        prop.required ? 'required this.${prop.name}' : 'this.${prop.name}',
      );
    }
    emitter.writeln('$className({${ctorParams.join(', ')}});');
    emitter.writeln();

    if (isStateful) {
      emitter.writeln('@override');
      emitter.writeln(
        'State<$className> createState() => _${className}State();',
      );
      emitter.indentLevel--;
      emitter.writeln('}');
      emitter.writeln();
      emitter.writeln('class _${className}State extends State<$className> {');
      emitter.indentLevel++;

      for (final prop in props) {
        emitter.writeln(
          '${prop.type} get ${prop.name} => widget.${prop.name};',
        );
      }
      if (props.isNotEmpty) {
        emitter.writeln();
      }
    }

    if (file.codeBlock != null && file.codeBlock!.dartCode.isNotEmpty) {
      for (final line in file.codeBlock!.dartCode.split('\n')) {
        emitter.writeln(line);
      }
      emitter.writeln();
    }

    if (isStateful &&
        file.lifecycleBlock != null &&
        file.lifecycleBlock!.dartCode.isNotEmpty) {
      for (final line in file.lifecycleBlock!.dartCode.split('\n')) {
        emitter.writeln(line);
      }
      emitter.writeln();
    }

    emitter.writeln('@override');
    emitter.writeln('Widget build(BuildContext context) {');
    emitter.indentLevel++;
    emitter.writeln('return ${_emitElement(root)};');
    emitter.indentLevel--;
    emitter.writeln('}');

    emitter.indentLevel--;
    emitter.writeln('}');
  }

  String _emitElement(FsxElement element) {
    final pluginResult = _emitPluginElement(element);
    if (pluginResult != null) {
      return pluginResult;
    }

    if (_isControlFlowDirective(element.tagName)) {
      return _emitControlFlowAsStandaloneElement(element);
    }

    final resolvedSingleChildSlot = _resolveSingleChildSlot(element.tagName);
    final positionalArgs = <String>[];
    final namedArgs = <String>[];
    final hasExplicitChildAttr = element.attributes.any(
      (a) =>
          a.name == 'child' ||
          a.name == 'children' ||
          a.name == resolvedSingleChildSlot,
    );

    for (final attr in element.attributes) {
      namedArgs.add('${attr.name}: ${_emitValue(attr.value)}');
    }

    if (!hasExplicitChildAttr && element.children.isNotEmpty) {
      final meaningful = _meaningfulChildren(element.children);
      if (_emitNamedSlotsIfApplicable(element, meaningful, namedArgs)) {
        // handled by named slot mapping
      } else if (meaningful.isEmpty) {
        // ignore whitespace-only children
      } else if (_canCollapseInlineChildrenToSingleExpression(meaningful)) {
        positionalArgs.add(_emitCollapsedInlineExpression(meaningful));
      } else if (meaningful.length == 1) {
        final only = meaningful.first;
        if (_isCollectionExpressionNode(only) ||
            (only is FsxElement && _isControlFlowDirective(only.tagName)) ||
            _looksLikeMultiChildContainer(element.tagName)) {
          namedArgs.add('children: [${_emitChildren(meaningful)}]');
        } else {
          _emitSingleChildArgument(
            only,
            positionalArgs,
            namedArgs,
            singleChildSlot: resolvedSingleChildSlot,
          );
        }
      } else {
        namedArgs.add('children: [${_emitChildren(meaningful)}]');
      }
    }

    final argText = [...positionalArgs, ...namedArgs].join(', ');
    final tag = '${element.tagName}${element.typeArguments ?? ''}';
    return '$tag($argText)';
  }

  String? _emitPluginElement(FsxElement element) {
    if (options.plugins.isEmpty) {
      return null;
    }
    final context = _PluginContext(this);
    for (final plugin in options.plugins) {
      final out = plugin.emitElement(element, context);
      if (out != null && out.trim().isNotEmpty) {
        return out;
      }
    }
    return null;
  }

  bool _emitNamedSlotsIfApplicable(
    FsxElement parent,
    List<FsxNode> children,
    List<String> namedArgs,
  ) {
    if (children.isEmpty) {
      return false;
    }
    final slotMap = options.namedSlots[parent.tagName];
    if (slotMap == null || slotMap.isEmpty) {
      return false;
    }

    final usedSlots = <String>{};
    final pending = <String>[];
    for (final child in children) {
      if (child is! FsxElement) {
        return false;
      }
      final slotName = slotMap[child.tagName];
      if (slotName == null || slotName.isEmpty) {
        return false;
      }
      if (!usedSlots.add(slotName)) {
        return false;
      }
      pending.add('$slotName: ${_emitElement(child)}');
    }
    namedArgs.addAll(pending);
    return true;
  }

  void _emitSingleChildArgument(
    FsxNode child,
    List<String> positionalArgs,
    List<String> namedArgs, {
    required String singleChildSlot,
  }) {
    if (child is FsxElement) {
      namedArgs.add('$singleChildSlot: ${_emitElement(child)}');
      return;
    }
    if (child is FsxText) {
      final text = _normalizeInlineText(child.text);
      if (text.isNotEmpty) {
        positionalArgs.add("'${_escapeString(text)}'");
      }
      return;
    }
    if (child is FsxInterpolation) {
      namedArgs.add('$singleChildSlot: ${child.expression.trim()}');
      return;
    }
    if (child is FsxExpressionNode) {
      namedArgs.add('$singleChildSlot: ${child.expression.trim()}');
      return;
    }
    throw StateError('Unsupported AST child node: ${child.runtimeType}');
  }

  bool _isCollectionExpressionNode(FsxNode node) {
    if (node is FsxInterpolation) {
      return _looksLikeSpreadExpression(node.expression.trim());
    }
    if (node is FsxExpressionNode) {
      return _looksLikeSpreadExpression(node.expression.trim());
    }
    return false;
  }

  bool _canCollapseInlineChildrenToSingleExpression(List<FsxNode> children) {
    if (children.isEmpty) {
      return false;
    }
    var hasText = false;
    for (final child in children) {
      if (child is FsxText) {
        hasText = true;
      }
      if (child is FsxElement) {
        return false;
      }
      if (_isCollectionExpressionNode(child)) {
        return false;
      }
    }
    return hasText;
  }

  String _emitCollapsedInlineExpression(List<FsxNode> children) {
    final chunks = <String>[];
    for (final child in children) {
      if (child is FsxText) {
        chunks.add(_escapeString(_normalizeInlineText(child.text)));
      } else if (child is FsxInterpolation) {
        chunks.add('\${${child.expression.trim()}}');
      } else if (child is FsxExpressionNode) {
        chunks.add('\${${child.expression.trim()}}');
      } else {
        throw StateError('Unsupported AST child node: ${child.runtimeType}');
      }
    }
    return "'${chunks.join()}'";
  }

  String _emitChildren(List<FsxNode> children) {
    final chunks = <String>[];

    for (final child in children) {
      if (child is FsxElement) {
        if (_isControlFlowDirective(child.tagName)) {
          chunks.add(_emitControlFlowCollectionEntry(child));
        } else {
          chunks.add(_emitElement(child));
        }
      } else if (child is FsxText) {
        final text = _escapeString(_normalizeInlineText(child.text));
        if (text.isNotEmpty) {
          chunks.add("Text('$text')");
        }
      } else if (child is FsxInterpolation) {
        final expr = child.expression.trim();
        if (_looksLikeSpreadExpression(expr)) {
          chunks.add('...(${_spreadTarget(expr)}).toList()');
        } else {
          chunks.add(expr);
        }
      } else if (child is FsxExpressionNode) {
        final expr = child.expression.trim();
        if (_looksLikeSpreadExpression(expr)) {
          chunks.add('...(${_spreadTarget(expr)}).toList()');
        } else {
          chunks.add(expr);
        }
      } else {
        throw StateError('Unsupported AST child node: ${child.runtimeType}');
      }
    }

    return chunks.join(', ');
  }

  String _emitValue(FsxValue value) {
    if (value is FsxLiteralValue) {
      return "'${_escapeString(value.value)}'";
    }
    if (value is FsxExpressionValue) {
      return value.expression.trim();
    }
    throw StateError('Unsupported attribute value: ${value.runtimeType}');
  }

  String _escapeString(String input) {
    return input.replaceAll('\\', '\\\\').replaceAll("'", "\\'");
  }

  String _normalizeInlineText(String input) {
    return input.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  List<FsxNode> _meaningfulChildren(List<FsxNode> children) {
    return children.where((c) {
      if (c is! FsxText) {
        return true;
      }
      return _normalizeInlineText(c.text).isNotEmpty;
    }).toList();
  }

  bool _looksLikeSpreadExpression(String expr) {
    if (expr.startsWith('...')) {
      return true;
    }
    // Backward-compatible fallback for existing FSX templates.
    return expr.contains('.map(');
  }

  String _spreadTarget(String expr) {
    if (expr.startsWith('...')) {
      return expr.substring(3).trim();
    }
    return expr;
  }

  String _resolveSingleChildSlot(String tagName) {
    return options.singleChildSlots[tagName] ?? 'child';
  }

  bool _looksLikeMultiChildContainer(String tagName) {
    return options.multiChildTags.contains(tagName);
  }

  bool _isControlFlowDirective(String tagName) {
    return tagName == 'fsx:if' || tagName == 'fsx:for';
  }

  String _emitControlFlowAsStandaloneElement(FsxElement element) {
    if (element.tagName == 'fsx:if') {
      final condition = _requiredExpressionAttr(
        element,
        name: 'condition',
        directive: 'fsx:if',
      );
      final meaningful = _meaningfulChildren(element.children);
      final whenTrue = _emitStandaloneDirectiveBody(meaningful);
      return 'Builder(builder: (context) { if ($condition) return $whenTrue; return const SizedBox.shrink(); })';
    }
    if (element.tagName == 'fsx:for') {
      final each = _requiredExpressionAttr(
        element,
        name: 'each',
        directive: 'fsx:for',
      );
      final alias = _requiredIdentifierAttr(
        element,
        name: 'as',
        directive: 'fsx:for',
      );
      final meaningful = _meaningfulChildren(element.children);
      final body = _emitChildren(meaningful);
      return 'Column(children: [for (final $alias in $each) ...[$body]])';
    }
    throw StateError('Unsupported control-flow directive: ${element.tagName}');
  }

  String _emitStandaloneDirectiveBody(List<FsxNode> children) {
    if (children.isEmpty) {
      return 'const SizedBox.shrink()';
    }
    if (children.length == 1) {
      final only = children.first;
      if (only is FsxElement) {
        return _emitElement(only);
      }
      if (only is FsxText) {
        final text = _normalizeInlineText(only.text);
        if (text.isEmpty) {
          return 'const SizedBox.shrink()';
        }
        return "Text('${_escapeString(text)}')";
      }
      if (only is FsxInterpolation) {
        return only.expression.trim();
      }
      if (only is FsxExpressionNode) {
        return only.expression.trim();
      }
    }
    return 'Column(children: [${_emitChildren(children)}])';
  }

  String _emitControlFlowCollectionEntry(FsxElement element) {
    if (element.tagName == 'fsx:if') {
      final condition = _requiredExpressionAttr(
        element,
        name: 'condition',
        directive: 'fsx:if',
      );
      final meaningful = _meaningfulChildren(element.children);
      if (meaningful.isEmpty) {
        return 'if ($condition) const SizedBox.shrink()';
      }
      if (meaningful.length == 1) {
        return 'if ($condition) ${_emitCollectionNode(meaningful.first)}';
      }
      return 'if ($condition) ...[${_emitChildren(meaningful)}]';
    }
    if (element.tagName == 'fsx:for') {
      final each = _requiredExpressionAttr(
        element,
        name: 'each',
        directive: 'fsx:for',
      );
      final alias = _requiredIdentifierAttr(
        element,
        name: 'as',
        directive: 'fsx:for',
      );
      final meaningful = _meaningfulChildren(element.children);
      if (meaningful.isEmpty) {
        return 'for (final $alias in $each) const SizedBox.shrink()';
      }
      if (meaningful.length == 1) {
        return 'for (final $alias in $each) ${_emitCollectionNode(meaningful.first)}';
      }
      return 'for (final $alias in $each) ...[${_emitChildren(meaningful)}]';
    }
    throw StateError('Unsupported control-flow directive: ${element.tagName}');
  }

  String _emitCollectionNode(FsxNode node) {
    if (node is FsxElement) {
      return _emitElement(node);
    }
    if (node is FsxText) {
      final text = _escapeString(_normalizeInlineText(node.text));
      if (text.isEmpty) {
        return "Text('')";
      }
      return "Text('$text')";
    }
    if (node is FsxInterpolation) {
      final expr = node.expression.trim();
      if (_looksLikeSpreadExpression(expr)) {
        return '...(${_spreadTarget(expr)}).toList()';
      }
      return expr;
    }
    if (node is FsxExpressionNode) {
      final expr = node.expression.trim();
      if (_looksLikeSpreadExpression(expr)) {
        return '...(${_spreadTarget(expr)}).toList()';
      }
      return expr;
    }
    throw StateError('Unsupported collection node: ${node.runtimeType}');
  }

  String _requiredExpressionAttr(
    FsxElement element, {
    required String name,
    required String directive,
  }) {
    final attr = _findAttr(element, name);
    if (attr == null) {
      throw StateError('Missing "$name" for <$directive>.');
    }
    if (attr.value is! FsxExpressionValue) {
      throw StateError(
          'Attribute "$name" for <$directive> must be an expression.');
    }
    return (attr.value as FsxExpressionValue).expression.trim();
  }

  String _requiredIdentifierAttr(
    FsxElement element, {
    required String name,
    required String directive,
  }) {
    final attr = _findAttr(element, name);
    if (attr == null) {
      throw StateError('Missing "$name" for <$directive>.');
    }
    if (attr.value is FsxLiteralValue) {
      final value = (attr.value as FsxLiteralValue).value.trim();
      final ok = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(value);
      if (!ok) {
        throw StateError(
          'Attribute "$name" for <$directive> must be a Dart identifier.',
        );
      }
      return value;
    }
    if (attr.value is FsxExpressionValue) {
      final value = (attr.value as FsxExpressionValue).expression.trim();
      final ok = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(value);
      if (!ok) {
        throw StateError(
          'Attribute "$name" for <$directive> must be a Dart identifier.',
        );
      }
      return value;
    }
    throw StateError('Unsupported "$name" attribute for <$directive>.');
  }

  FsxAttribute? _findAttr(FsxElement element, String name) {
    for (final attr in element.attributes) {
      if (attr.name == name) {
        return attr;
      }
    }
    return null;
  }

  List<_PropField> _parseProps(String block) {
    if (block.trim().isEmpty) {
      return const [];
    }
    final parseResult = parseString(
      content: 'class _FsxPropsHost { $block }',
      throwIfDiagnostics: false,
    );
    final unit = parseResult.unit;
    ClassDeclaration? host;
    for (final declaration in unit.declarations) {
      if (declaration is ClassDeclaration) {
        host = declaration;
        break;
      }
    }
    if (host == null) {
      throw StateError('Invalid @props declaration block.');
    }

    final fields = <_PropField>[];
    for (final member in host.members) {
      if (member is! FieldDeclaration) {
        throw StateError(
          'Invalid @props declaration: only field declarations are allowed.',
        );
      }
      final vars = member.fields.variables;
      if (vars.isEmpty) {
        continue;
      }

      final typeText = member.fields.type?.toSource() ?? 'dynamic';
      final isLate = member.fields.lateKeyword != null;
      final keyword = member.fields.keyword?.lexeme;

      for (final variable in vars) {
        final name = variable.name.lexeme;
        final initializer = variable.initializer?.toSource();
        final hasInitializer = initializer != null && initializer.isNotEmpty;
        final required = !hasInitializer && !typeText.contains('?');

        final useConstructorDefault = hasInitializer && !isLate;
        final declaration = _buildPropDeclaration(
          typeText: typeText,
          name: name,
          keyword: keyword,
          isLate: isLate,
          initializer: useConstructorDefault ? null : initializer,
        );

        fields.add(
          _PropField(
            declaration: declaration,
            type: typeText,
            name: name,
            required: required,
            constructorDefault: useConstructorDefault ? initializer : null,
            isLate: isLate,
            hasDeclarationInitializer: !useConstructorDefault && hasInitializer,
          ),
        );
      }
    }
    return fields;
  }

  String _buildPropDeclaration({
    required String typeText,
    required String name,
    required String? keyword,
    required bool isLate,
    required String? initializer,
  }) {
    final prefix = <String>[];
    if (isLate) {
      prefix.add('late');
    }
    if (keyword != null && keyword.isNotEmpty) {
      prefix.add(keyword);
    }
    final typedPrefix =
        '${prefix.join(' ')}${prefix.isEmpty ? '' : ' '}$typeText'.trim();
    final base = '$typedPrefix $name';
    if (initializer != null && initializer.isNotEmpty) {
      return '$base = $initializer;';
    }
    return '$base;';
  }
}

class _PluginContext extends FsxCodegenPluginContext {
  final FsxCodeGenerator _generator;

  const _PluginContext(this._generator);

  @override
  String emitChildren(List<FsxNode> children) =>
      _generator._emitChildren(children);

  @override
  String emitElement(FsxElement element) => _generator._emitElement(element);

  @override
  String emitValue(FsxValue value) => _generator._emitValue(value);

  @override
  String singleChildSlotFor(String tagName) =>
      _generator._resolveSingleChildSlot(tagName);
}

class _PropField {
  final String declaration;
  final String type;
  final String name;
  final bool required;
  final String? constructorDefault;
  final bool isLate;
  final bool hasDeclarationInitializer;

  const _PropField({
    required this.declaration,
    required this.type,
    required this.name,
    required this.required,
    required this.constructorDefault,
    required this.isLate,
    required this.hasDeclarationInitializer,
  });
}
