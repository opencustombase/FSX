import 'dart:convert';
import 'dart:io';

import 'package:build/build.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:fsx/fsx.dart';
import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_codegen/fsx_codegen.dart';
import 'package:fsx_parser/fsx_parser.dart';

class FsxBuilder implements Builder {
  final BuilderOptions options;
  final FsxCompiler compiler;
  final Map<String, String> singleChildSlots;
  final Set<String> multiChildTags;
  final Map<String, Map<String, String>> namedSlots;
  final bool strictMode;
  final bool autoComponentRegistryFromImports;
  final bool traceCompile;
  final bool profileCompile;
  final bool emitSourceMap;

  FsxBuilder({required this.options, FsxCompiler? compiler})
      : strictMode = _parseBool(options.config['strict_mode'], true),
        autoComponentRegistryFromImports = _parseBool(
          options.config['auto_component_registry_from_imports'],
          true,
        ),
        traceCompile = _parseBool(options.config['trace_compile'], false),
        profileCompile = _parseBool(options.config['profile_compile'], false),
        emitSourceMap = _parseBool(options.config['emit_source_map'], false),
        compiler = compiler ??
            _defaultCompiler(_parseBool(options.config['strict_mode'], true)),
        singleChildSlots = _parseStringMap(
          options.config['single_child_slots'],
        ),
        multiChildTags = _parseStringSet(options.config['multi_child_tags']),
        namedSlots = _parseNestedStringMap(options.config['named_slots']);

  @override
  Map<String, List<String>> get buildExtensions => const {
        'lib/src/{{path}}.fsx': [
          'lib/generated/{{path}}.g.dart',
          'lib/generated/{{path}}.fsx.map.json',
        ],
      };

  @override
  Future<void> build(BuildStep step) async {
    final totalWatch = Stopwatch()..start();
    final inputId = step.inputId;
    final source = await step.readAsString(inputId);
    final className = _classNameFromPath(inputId.path);
    final dynamicRegistry = await _buildDynamicRegistry(
      step: step,
      inputPath: inputId.path,
      source: source,
    );
    final registry = dynamicRegistry ?? compiler.analyzer.registry;
    final allowUnknownTags = !strictMode ||
        (dynamicRegistry != null ? dynamicRegistry.isEmpty : registry.isEmpty);

    final scopedCompiler = FsxCompiler(
      parser: compiler.parser,
      analyzer: FsxAnalyzer(
        registry: registry,
        knownSymbols: compiler.analyzer.knownSymbols,
        allowUnknownTags: allowUnknownTags,
        allowUnknownProps: !strictMode,
        allowUnknownExpressionSymbols: !strictMode,
      ),
      generator: FsxCodeGenerator(
        options: GenerationOptions(
          className: className,
          stateful: false,
          singleChildSlots: singleChildSlots,
          multiChildTags: multiChildTags,
          namedSlots: namedSlots,
        ),
      ),
    );

    if (traceCompile) {
      log.info(
        'FSX trace: input=${inputId.path}, class=$className, strict=$strictMode, '
        'auto_registry=$autoComponentRegistryFromImports, registry_tags='
        '${registry.builtIns.length + registry.imported.length}',
      );
    }

    final result = scopedCompiler.compile(source, path: inputId.path);
    if (!result.success || result.outputDart == null) {
      log.severe('FSX compile failed for ${inputId.path}: ${result.message}');
      for (final e in result.parseErrors) {
        log.severe(_formatErrorWithContext(
          source: source,
          phase: 'parse',
          code: e.code,
          message: e.message,
          line: e.span.line,
          column: e.span.column,
        ));
      }
      for (final e in result.analysisErrors) {
        log.severe(_formatErrorWithContext(
          source: source,
          phase: 'analysis',
          code: e.code,
          message: e.message,
          line: e.span.line,
          column: e.span.column,
        ));
      }
      for (final e in result.codegenErrors) {
        log.severe('codegen[${e.code}] ${e.message}');
      }
      throw Exception(
        'FSX compile failed for ${inputId.path}: ${result.message}',
      );
    }

    final outPath = inputId.path
        .replaceFirst(RegExp(r'^lib/src/'), 'lib/generated/')
        .replaceFirst(RegExp(r'\.fsx$'), '.g.dart');
    final outId = AssetId(inputId.package, outPath);
    await step.writeAsString(outId, result.outputDart!);
    if (emitSourceMap) {
      final mapPath =
          outPath.replaceFirst(RegExp(r'\.g\.dart$'), '.fsx.map.json');
      final mapId = AssetId(inputId.package, mapPath);
      await step.writeAsString(
        mapId,
        _buildSourceMapJson(
          source: source,
          generated: result.outputDart!,
          sourcePath: inputId.path,
          generatedPath: outPath,
          className: className,
        ),
      );
    }
    totalWatch.stop();

    if (profileCompile) {
      log.info(
        'FSX profile: ${inputId.path} -> $outPath in '
        '${totalWatch.elapsedMilliseconds}ms',
      );
    }
    if (traceCompile) {
      log.info('FSX trace: wrote $outPath');
    }
  }

  Future<ComponentRegistry?> _buildDynamicRegistry({
    required BuildStep step,
    required String inputPath,
    required String source,
  }) async {
    if (!autoComponentRegistryFromImports) {
      return null;
    }

    final parsed = compiler.parser.parseFile(source, path: inputPath);
    final ast = parsed.ast;
    if (ast == null) {
      return null;
    }

    final imported = <String, ComponentSpec>{};
    for (final directive in ast.imports) {
      final uri = directive.packageUri;
      if (uri.endsWith('.fsx') && directive.alias != null) {
        imported[directive.alias!] = ComponentSpec(
          name: directive.alias!,
          props: const {},
          allowsChildren: true,
        );
        continue;
      }
      if (!uri.endsWith('.dart')) {
        continue;
      }
      final resolved = _resolveImportPath(
        inputPath: inputPath,
        importUri: uri,
        packageName: step.inputId.package,
      );
      if (resolved == null) {
        continue;
      }
      final dartSource = await _readResolvedImportSource(step, resolved);
      if (dartSource == null) {
        continue;
      }
      imported.addAll(await _extractComponentSpecsFromDartSource(
        dartSource: dartSource,
        step: step,
        resolvedImport: resolved,
        alias: directive.alias,
        visitedSources: <String>{},
      ));
    }

    return ComponentRegistry(imported: imported);
  }

  static _ResolvedImport? _resolveImportPath({
    required String inputPath,
    required String importUri,
    required String packageName,
  }) {
    if (importUri.startsWith('package:')) {
      final prefix = 'package:$packageName/';
      if (importUri.startsWith(prefix)) {
        return _ResolvedImport.assetPath(
          'lib/${importUri.substring(prefix.length)}',
        );
      }
      final external = _resolveExternalPackageUri(importUri);
      if (external == null) {
        return null;
      }
      return _ResolvedImport.filePath(external);
    }
    if (!(importUri.startsWith('./') || importUri.startsWith('../'))) {
      return null;
    }

    final segments = inputPath.split('/')..removeLast();
    for (final segment in importUri.split('/')) {
      if (segment.isEmpty || segment == '.') {
        continue;
      }
      if (segment == '..') {
        if (segments.isNotEmpty) {
          segments.removeLast();
        }
        continue;
      }
      segments.add(segment);
    }
    return _ResolvedImport.assetPath(segments.join('/'));
  }

  static Future<Map<String, ComponentSpec>>
      _extractComponentSpecsFromDartSource({
    required String dartSource,
    required BuildStep step,
    required _ResolvedImport resolvedImport,
    String? alias,
    required Set<String> visitedSources,
  }) async {
    final out = <String, ComponentSpec>{};
    final sourceKey =
        resolvedImport.assetPath ?? resolvedImport.filePath ?? '<unknown>';
    if (!visitedSources.add(sourceKey)) {
      return out;
    }

    final unit =
        parseString(content: dartSource, throwIfDiagnostics: false).unit;

    for (final export in unit.directives.whereType<ExportDirective>()) {
      final exportUri = export.uri.stringValue;
      if (exportUri == null) {
        continue;
      }
      final resolvedExport = _resolveExportUri(
        exportUri: exportUri,
        baseImport: resolvedImport,
        packageName: step.inputId.package,
      );
      if (resolvedExport == null) {
        continue;
      }
      final exportSource =
          await _readResolvedImportSource(step, resolvedExport);
      if (exportSource == null) {
        continue;
      }
      out.addAll(await _extractComponentSpecsFromDartSource(
        dartSource: exportSource,
        step: step,
        resolvedImport: resolvedExport,
        alias: alias,
        visitedSources: visitedSources,
      ));
    }

    for (final declaration in unit.declarations.whereType<ClassDeclaration>()) {
      final className = declaration.name.lexeme;
      final constructors =
          declaration.members.whereType<ConstructorDeclaration>();
      final target = _pickBestConstructor(constructors.toList());

      final props = <String, PropSpec>{};
      var allowsChildren = target == null;
      if (target != null) {
        for (final raw in target.parameters.parameters) {
          if (!raw.isNamed) {
            continue;
          }

          FormalParameter param = raw;
          var required = false;
          if (raw is DefaultFormalParameter) {
            param = raw.parameter;
            required = raw.requiredKeyword != null;
          }

          final name = _parameterName(param);
          if (name == null || name == 'key') {
            continue;
          }
          if (name == 'child' || name == 'children' || name == 'content') {
            allowsChildren = true;
          }
          props[name] = PropSpec(
            name: name,
            type: _parameterType(param),
            required: required,
          );
        }
      }

      final spec = ComponentSpec(
        name: className,
        props: props,
        allowsChildren: allowsChildren,
      );
      out[className] = spec;
      if (alias != null && alias.isNotEmpty) {
        out['$alias:$className'] = spec;
      }
    }
    return out;
  }

  static Future<String?> _readResolvedImportSource(
    BuildStep step,
    _ResolvedImport resolved,
  ) async {
    if (resolved.assetPath != null) {
      final assetId = AssetId(step.inputId.package, resolved.assetPath!);
      if (!await step.canRead(assetId)) {
        return null;
      }
      return step.readAsString(assetId);
    }
    if (resolved.filePath != null) {
      final file = File(resolved.filePath!);
      if (!await file.exists()) {
        return null;
      }
      return file.readAsString();
    }
    return null;
  }

  static _ResolvedImport? _resolveExportUri({
    required String exportUri,
    required _ResolvedImport baseImport,
    required String packageName,
  }) {
    if (exportUri.startsWith('package:')) {
      return _resolveImportPath(
        inputPath: 'lib/src/_placeholder.fsx',
        importUri: exportUri,
        packageName: packageName,
      );
    }
    if (!(exportUri.startsWith('./') || exportUri.startsWith('../'))) {
      return null;
    }
    if (baseImport.filePath != null) {
      return _ResolvedImport.filePath(
        _joinAndNormalize(File(baseImport.filePath!).parent.path, exportUri),
      );
    }
    if (baseImport.assetPath != null) {
      final segments = baseImport.assetPath!.split('/')..removeLast();
      for (final segment in exportUri.split('/')) {
        if (segment.isEmpty || segment == '.') {
          continue;
        }
        if (segment == '..') {
          if (segments.isNotEmpty) {
            segments.removeLast();
          }
          continue;
        }
        segments.add(segment);
      }
      return _ResolvedImport.assetPath(segments.join('/'));
    }
    return null;
  }

  static String _joinAndNormalize(String baseDir, String relativePath) {
    final segments = baseDir.split(Platform.pathSeparator).toList();
    for (final segment in relativePath.split('/')) {
      if (segment.isEmpty || segment == '.') {
        continue;
      }
      if (segment == '..') {
        if (segments.isNotEmpty) {
          segments.removeLast();
        }
        continue;
      }
      segments.add(segment);
    }
    return segments.join(Platform.pathSeparator);
  }

  static String? _resolveExternalPackageUri(String importUri) {
    final body = importUri.substring('package:'.length);
    final slash = body.indexOf('/');
    if (slash <= 0 || slash == body.length - 1) {
      return null;
    }
    final packageName = body.substring(0, slash);
    final subPath = body.substring(slash + 1);
    final config = _readPackageConfig();
    if (config == null) {
      return null;
    }
    final packageEntry = config[packageName];
    if (packageEntry == null) {
      return null;
    }
    final base = _joinAndNormalize(packageEntry.$1, packageEntry.$2);
    return _joinAndNormalize(base, subPath);
  }

  static Map<String, (String, String)>? _readPackageConfig() {
    final file = File('.dart_tool/package_config.json');
    if (!file.existsSync()) {
      return null;
    }
    try {
      final json = jsonDecode(file.readAsStringSync());
      if (json is! Map<String, dynamic>) {
        return null;
      }
      final packages = json['packages'];
      if (packages is! List) {
        return null;
      }
      final out = <String, (String, String)>{};
      final configDir = file.parent.path;
      for (final raw in packages) {
        if (raw is! Map<String, dynamic>) {
          continue;
        }
        final name = raw['name'];
        final rootUri = raw['rootUri'];
        final packageUri = raw['packageUri'] ?? '';
        if (name is! String || rootUri is! String || packageUri is! String) {
          continue;
        }
        out[name] = (
          _normalizeConfigPath(rootUri, configDir: configDir),
          _normalizeConfigPath(packageUri, configDir: configDir),
        );
      }
      return out;
    } catch (_) {
      return null;
    }
  }

  static String _normalizeConfigPath(
    String value, {
    required String configDir,
  }) {
    if (value.startsWith('file://')) {
      return Uri.parse(value).toFilePath();
    }
    final normalized = value.replaceAll('/', Platform.pathSeparator);
    if (normalized.startsWith(Platform.pathSeparator)) {
      return normalized;
    }
    return _joinAndNormalize(configDir, normalized);
  }

  static String? _parameterName(FormalParameter parameter) {
    if (parameter is SimpleFormalParameter) {
      return parameter.name?.lexeme;
    }
    if (parameter is FieldFormalParameter) {
      return parameter.name.lexeme;
    }
    if (parameter is SuperFormalParameter) {
      return parameter.name.lexeme;
    }
    if (parameter is FunctionTypedFormalParameter) {
      return parameter.name.lexeme;
    }
    return null;
  }

  static String _parameterType(FormalParameter parameter) {
    if (parameter is SimpleFormalParameter) {
      return parameter.type?.toSource() ?? 'dynamic';
    }
    if (parameter is FieldFormalParameter) {
      return parameter.type?.toSource() ?? 'dynamic';
    }
    if (parameter is SuperFormalParameter) {
      return parameter.type?.toSource() ?? 'dynamic';
    }
    if (parameter is FunctionTypedFormalParameter) {
      return parameter.returnType?.toSource() ?? 'dynamic';
    }
    return 'dynamic';
  }

  static ConstructorDeclaration? _pickBestConstructor(
    List<ConstructorDeclaration> constructors,
  ) {
    if (constructors.isEmpty) {
      return null;
    }
    ConstructorDeclaration? best;
    var bestScore = -1;
    for (final ctor in constructors) {
      final score = _namedParameterScore(ctor);
      final isUnnamed = ctor.name == null;
      if (best == null ||
          score > bestScore ||
          (score == bestScore && isUnnamed)) {
        best = ctor;
        bestScore = score;
      }
    }
    return best;
  }

  static int _namedParameterScore(ConstructorDeclaration ctor) {
    var count = 0;
    for (final param in ctor.parameters.parameters) {
      if (param.isNamed) {
        count++;
      }
    }
    return count;
  }

  static String _formatErrorWithContext({
    required String source,
    required String phase,
    required String code,
    required String message,
    required int line,
    required int column,
  }) {
    final lines = source.split('\n');
    final lineIndex = line - 1;
    final contextLine =
        lineIndex >= 0 && lineIndex < lines.length ? lines[lineIndex] : null;
    if (contextLine == null) {
      return '$phase[$code] $message @ $line:$column';
    }
    final safeColumn = column < 1 ? 1 : column;
    final pointer = '${' ' * (safeColumn - 1)}^';
    return '$phase[$code] $message @ $line:$column\n'
        '$contextLine\n'
        '$pointer';
  }

  static FsxCompiler _defaultCompiler(bool strictMode) {
    final registry = ComponentRegistry();

    return FsxCompiler(
      parser: FsxParser(),
      analyzer: FsxAnalyzer(
        registry: registry,
        allowUnknownTags: !strictMode,
        allowUnknownProps: !strictMode,
        allowUnknownExpressionSymbols: !strictMode,
      ),
      generator: const FsxCodeGenerator(
        options: GenerationOptions(className: 'Generated', stateful: false),
      ),
    );
  }

  static String _classNameFromPath(String path) {
    final file = path.split('/').last;
    final stem =
        file.endsWith('.fsx') ? file.substring(0, file.length - 4) : file;
    final parts =
        stem.split(RegExp(r'[^A-Za-z0-9]+')).where((p) => p.isNotEmpty);
    final pascal = parts.map((p) {
      final lower = p.toLowerCase();
      return '${lower[0].toUpperCase()}${lower.substring(1)}';
    }).join();
    if (pascal.isEmpty) {
      return 'Generated';
    }
    return pascal;
  }

  static Map<String, String> _parseStringMap(Object? raw) {
    if (raw is! Map) {
      return const <String, String>{};
    }
    final out = <String, String>{};
    for (final entry in raw.entries) {
      if (entry.key is String && entry.value is String) {
        out[entry.key as String] = entry.value as String;
      }
    }
    return out;
  }

  static Set<String> _parseStringSet(Object? raw) {
    if (raw is List) {
      return raw.whereType<String>().toSet();
    }
    return const <String>{};
  }

  static Map<String, Map<String, String>> _parseNestedStringMap(Object? raw) {
    if (raw is! Map) {
      return const <String, Map<String, String>>{};
    }
    final out = <String, Map<String, String>>{};
    for (final entry in raw.entries) {
      if (entry.key is! String || entry.value is! Map) {
        continue;
      }
      final nested = <String, String>{};
      for (final nestedEntry in (entry.value as Map).entries) {
        if (nestedEntry.key is String && nestedEntry.value is String) {
          nested[nestedEntry.key as String] = nestedEntry.value as String;
        }
      }
      out[entry.key as String] = nested;
    }
    return out;
  }

  static bool _parseBool(Object? raw, bool fallback) {
    if (raw is bool) {
      return raw;
    }
    return fallback;
  }

  String _buildSourceMapJson({
    required String source,
    required String generated,
    required String sourcePath,
    required String generatedPath,
    required String className,
  }) {
    final parsed = compiler.parser.parseFile(source, path: sourcePath);
    final ast = parsed.ast;
    final mappings = <Map<String, Object?>>[];
    if (ast != null) {
      _collectNodeMappings(ast.root, mappings, path: 'root');
      _attachGeneratedRanges(ast.root, mappings, generated);
    }
    final payload = <String, Object?>{
      'version': 1,
      'sourcePath': sourcePath,
      'generatedPath': generatedPath,
      'className': className,
      'mappings': mappings,
    };
    return jsonEncode(payload);
  }

  static void _collectNodeMappings(
    FsxNode node,
    List<Map<String, Object?>> out, {
    required String path,
  }) {
    final span = node.span;
    final row = <String, Object?>{
      'path': path,
      'kind': node.runtimeType.toString(),
      'line': span.line,
      'column': span.column,
      'startOffset': span.startOffset,
      'endOffset': span.endOffset,
    };
    if (node is FsxElement) {
      row['tagName'] = node.tagName;
      row['typeArguments'] = node.typeArguments;
    } else if (node is FsxInterpolation) {
      row['expression'] = node.expression;
    } else if (node is FsxExpressionNode) {
      row['expression'] = node.expression;
    } else if (node is FsxText) {
      row['text'] = node.text;
    }
    out.add(row);

    if (node is FsxElement) {
      for (var i = 0; i < node.children.length; i++) {
        _collectNodeMappings(
          node.children[i],
          out,
          path: '$path.children[$i]',
        );
      }
    }
  }

  static void _attachGeneratedRanges(
    FsxElement root,
    List<Map<String, Object?>> mappings,
    String generated,
  ) {
    final pathToRow = <String, Map<String, Object?>>{};
    for (final row in mappings) {
      final path = row['path'];
      if (path is String) {
        pathToRow[path] = row;
      }
    }

    var cursor = 0;
    void visit(FsxElement element, String path) {
      final signature = '${element.tagName}${element.typeArguments ?? ''}(';
      final start = generated.indexOf(signature, cursor);
      if (start >= 0) {
        final end = _findCallEndOffset(generated, start + signature.length - 1);
        final row = pathToRow[path];
        if (row != null && end >= start) {
          row['generatedStartOffset'] = start;
          row['generatedEndOffset'] = end + 1;
          final startPos = _lineColumnFromOffset(generated, start);
          final endPos = _lineColumnFromOffset(generated, end + 1);
          row['generatedStartLine'] = startPos.$1;
          row['generatedStartColumn'] = startPos.$2;
          row['generatedEndLine'] = endPos.$1;
          row['generatedEndColumn'] = endPos.$2;
        }
        cursor = start + signature.length;
      }

      for (var i = 0; i < element.children.length; i++) {
        final child = element.children[i];
        if (child is FsxElement) {
          visit(child, '$path.children[$i]');
        }
      }
    }

    visit(root, 'root');
  }

  static int _findCallEndOffset(String source, int openParenOffset) {
    var depth = 0;
    var inSingleQuote = false;
    var inDoubleQuote = false;
    var escaping = false;
    for (var i = openParenOffset; i < source.length; i++) {
      final c = source.codeUnitAt(i);
      if (escaping) {
        escaping = false;
        continue;
      }
      if (c == 92) {
        escaping = true;
        continue;
      }

      if (inSingleQuote) {
        if (c == 39) {
          inSingleQuote = false;
        }
        continue;
      }
      if (inDoubleQuote) {
        if (c == 34) {
          inDoubleQuote = false;
        }
        continue;
      }

      if (c == 39) {
        inSingleQuote = true;
        continue;
      }
      if (c == 34) {
        inDoubleQuote = true;
        continue;
      }

      if (c == 40) {
        depth++;
        continue;
      }
      if (c == 41) {
        depth--;
        if (depth == 0) {
          return i;
        }
      }
    }
    return source.length - 1;
  }

  static (int, int) _lineColumnFromOffset(String source, int offset) {
    var line = 1;
    var column = 1;
    final safe = offset.clamp(0, source.length);
    for (var i = 0; i < safe; i++) {
      if (source.codeUnitAt(i) == 10) {
        line++;
        column = 1;
      } else {
        column++;
      }
    }
    return (line, column);
  }
}

Builder fsxBuilder(BuilderOptions options) {
  return FsxBuilder(options: options);
}

class _ResolvedImport {
  final String? assetPath;
  final String? filePath;

  const _ResolvedImport.assetPath(this.assetPath) : filePath = null;
  const _ResolvedImport.filePath(this.filePath) : assetPath = null;
}

class FsxEntrypointBuilder implements Builder {
  final BuilderOptions options;
  final String entrypointInput;
  final String entrypointOutput;
  final String? entrypointImport;
  final String? entrypointClassName;

  FsxEntrypointBuilder({required this.options})
      : entrypointInput = _parseStringOption(
          options.config['entrypoint_input'],
          'lib/src/app/main.fsx',
        ),
        entrypointOutput = _parseStringOption(
          options.config['entrypoint_output'],
          'lib/main.dart',
        ),
        entrypointImport = _parseNullableStringOption(
          options.config['entrypoint_import'],
        ),
        entrypointClassName = _parseNullableStringOption(
          options.config['entrypoint_class_name'],
        );

  @override
  Map<String, List<String>> get buildExtensions => {
        entrypointInput: [entrypointOutput],
      };

  @override
  Future<void> build(BuildStep step) async {
    final inputId = step.inputId;
    final className =
        entrypointClassName ?? FsxBuilder._classNameFromPath(entrypointInput);
    final outId = AssetId(inputId.package, entrypointOutput);
    final importPath =
        entrypointImport ?? _defaultEntrypointImport(entrypointInput);
    final output = '''
// GENERATED CODE - DO NOT MODIFY BY HAND
import 'package:flutter/widgets.dart';
import '$importPath';

void main() {
  runApp($className());
}
''';
    await step.writeAsString(outId, output);
  }

  static String _defaultEntrypointImport(String inputPath) {
    return inputPath
        .replaceFirst(RegExp(r'^lib/src/'), 'generated/')
        .replaceFirst(RegExp(r'\.fsx$'), '.g.dart');
  }

  static String _parseStringOption(Object? raw, String fallback) {
    if (raw is String && raw.trim().isNotEmpty) {
      return raw;
    }
    return fallback;
  }

  static String? _parseNullableStringOption(Object? raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return raw;
    }
    return null;
  }
}

Builder fsxEntrypointBuilder(BuilderOptions options) {
  return FsxEntrypointBuilder(options: options);
}
