import 'dart:convert';
import 'dart:io';

import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_parser/fsx_parser.dart';

Future<int> runFsxCli(
  List<String> args, {
  StringSink? out,
  StringSink? err,
  Future<String> Function(String path)? readFile,
  Future<bool> Function(String path)? fileExists,
}) async {
  final stdoutSink = out ?? stdout;
  final stderrSink = err ?? stderr;
  final read = readFile ?? (path) => File(path).readAsString();
  final exists = fileExists ?? (path) => File(path).exists();

  if (args.isEmpty || args.first == '--help' || args.first == '-h') {
    stdoutSink.writeln(_usage);
    return 0;
  }

  if (args.first == 'map') {
    return _runMapCommand(
      args.skip(1).toList(),
      out: stdoutSink,
      err: stderrSink,
      readFile: read,
      fileExists: exists,
    );
  }

  if (args.first != 'analyze') {
    stderrSink.writeln('Unknown command: ${args.first}');
    stderrSink.writeln(_usage);
    return 64;
  }

  final commandArgs = args.skip(1).toList();
  if (commandArgs.isEmpty) {
    stderrSink.writeln('Missing required file path for analyze command.');
    stderrSink.writeln(_usage);
    return 64;
  }

  var jsonOutput = false;
  var lspOutput = false;
  var strict = true;
  var useSourceMap = true;
  String? explicitSourceMapPath;
  String? path;

  for (var i = 0; i < commandArgs.length; i++) {
    final arg = commandArgs[i];
    if (arg == '--json') {
      jsonOutput = true;
      continue;
    }
    if (arg == '--lsp') {
      lspOutput = true;
      continue;
    }
    if (arg == '--strict') {
      strict = true;
      continue;
    }
    if (arg == '--no-strict') {
      strict = false;
      continue;
    }
    if (arg.startsWith('--strict=')) {
      final raw = arg.substring('--strict='.length).trim();
      strict = raw.toLowerCase() == 'true';
      continue;
    }
    if (arg == '--no-source-map') {
      useSourceMap = false;
      continue;
    }
    if (arg == '--source-map') {
      if (i + 1 >= commandArgs.length) {
        stderrSink.writeln('Missing value for --source-map.');
        return 64;
      }
      explicitSourceMapPath = commandArgs[++i];
      continue;
    }
    if (arg.startsWith('--source-map=')) {
      explicitSourceMapPath = arg.substring('--source-map='.length).trim();
      continue;
    }
    if (arg.startsWith('-')) {
      stderrSink.writeln('Unknown option: $arg');
      return 64;
    }
    path ??= arg;
  }

  if (path == null || path.isEmpty) {
    stderrSink.writeln('Missing required file path for analyze command.');
    return 64;
  }

  if (!await exists(path)) {
    stderrSink.writeln('File not found: $path');
    return 66;
  }

  final source = await read(path);
  final parser = FsxParser();
  final parsed = parser.parseFile(source, path: path);
  final sourceMapPath = useSourceMap
      ? (explicitSourceMapPath ?? _defaultSourceMapPath(path))
      : null;
  final sourceMap = await _readSourceMapIfPresent(
    sourceMapPath: sourceMapPath,
    exists: exists,
    read: read,
  );

  final diagnostics = <Map<String, Object?>>[];
  for (final parseError in parsed.errors) {
    diagnostics.add(
      _diagnostic(
        phase: 'parse',
        code: parseError.code,
        message: parseError.message,
        span: parseError.span,
        sourceMapPath: sourceMapPath,
        sourceMapNode: _resolveSourceMapNode(sourceMap, parseError.span),
      ),
    );
  }

  if (parsed.ast != null) {
    final analysis = FsxAnalyzer(
      registry: ComponentRegistry(),
      allowUnknownTags: true,
      allowUnknownProps: !strict,
      allowUnknownExpressionSymbols: !strict,
    ).analyze(parsed.ast!);
    for (final analysisError in analysis.errors) {
      diagnostics.add(
        _diagnostic(
          phase: 'analysis',
          code: analysisError.code,
          message: analysisError.message,
          span: analysisError.span,
          sourceMapPath: sourceMapPath,
          sourceMapNode: _resolveSourceMapNode(sourceMap, analysisError.span),
        ),
      );
    }
  }

  final success = diagnostics.isEmpty;
  if (lspOutput) {
    final payload = <String, Object?>{
      'uri': _toFileUri(path),
      'diagnostics': diagnostics.map(_toLspDiagnostic).toList(),
    };
    stdoutSink.writeln(jsonEncode(payload));
  } else if (jsonOutput) {
    final payload = <String, Object?>{
      'command': 'analyze',
      'path': path,
      'strict': strict,
      'success': success,
      'sourceMapPath': sourceMapPath,
      'diagnostics': diagnostics,
    };
    stdoutSink.writeln(jsonEncode(payload));
  } else {
    if (success) {
      stdoutSink.writeln('OK: $path');
    } else {
      for (final d in diagnostics) {
        stdoutSink.writeln(
          '${d['phase']}[${d['code']}] ${d['line']}:${d['column']} ${d['message']}',
        );
      }
      stdoutSink.writeln('Found ${diagnostics.length} diagnostic(s).');
    }
  }

  return success ? 0 : 1;
}

Future<int> _runMapCommand(
  List<String> commandArgs, {
  required StringSink out,
  required StringSink err,
  required Future<String> Function(String path) readFile,
  required Future<bool> Function(String path) fileExists,
}) async {
  if (commandArgs.isEmpty) {
    err.writeln('Missing required source map path.');
    return 64;
  }

  var jsonOutput = false;
  String? mapPath;
  int? line;
  int? column;

  for (var i = 0; i < commandArgs.length; i++) {
    final arg = commandArgs[i];
    if (arg == '--json') {
      jsonOutput = true;
      continue;
    }
    if (arg == '--line') {
      if (i + 1 >= commandArgs.length) {
        err.writeln('Missing value for --line.');
        return 64;
      }
      line = int.tryParse(commandArgs[++i]);
      continue;
    }
    if (arg.startsWith('--line=')) {
      line = int.tryParse(arg.substring('--line='.length));
      continue;
    }
    if (arg == '--column') {
      if (i + 1 >= commandArgs.length) {
        err.writeln('Missing value for --column.');
        return 64;
      }
      column = int.tryParse(commandArgs[++i]);
      continue;
    }
    if (arg.startsWith('--column=')) {
      column = int.tryParse(arg.substring('--column='.length));
      continue;
    }
    if (arg.startsWith('-')) {
      err.writeln('Unknown option: $arg');
      return 64;
    }
    mapPath ??= arg;
  }

  if (mapPath == null || mapPath.isEmpty) {
    err.writeln('Missing required source map path.');
    return 64;
  }
  if (line == null || column == null || line < 1 || column < 1) {
    err.writeln('Both --line and --column must be positive integers.');
    return 64;
  }
  if (!await fileExists(mapPath)) {
    err.writeln('Source map not found: $mapPath');
    return 66;
  }

  final map = await _readSourceMapIfPresent(
    sourceMapPath: mapPath,
    exists: fileExists,
    read: readFile,
  );
  if (map == null) {
    err.writeln('Invalid source map: $mapPath');
    return 64;
  }

  final node = _resolveSourceMapNodeFromGeneratedPosition(
    map,
    line: line,
    column: column,
  );
  if (jsonOutput) {
    out.writeln(jsonEncode(<String, Object?>{
      'sourceMapPath': mapPath,
      'generatedLine': line,
      'generatedColumn': column,
      'match': node,
    }));
  } else if (node == null) {
    out.writeln('No FSX mapping found for generated position $line:$column.');
  } else {
    out.writeln(
      'FSX ${node['line']}:${node['column']} ${node['kind']}'
      '${node['tagName'] != null ? ' (${node['tagName']})' : ''}',
    );
  }
  return node == null ? 1 : 0;
}

Map<String, Object?> _toLspDiagnostic(Map<String, Object?> d) {
  final line = (d['line'] as int?) ?? 1;
  final column = (d['column'] as int?) ?? 1;
  return <String, Object?>{
    'range': <String, Object?>{
      'start': <String, Object?>{
        'line': line > 0 ? line - 1 : 0,
        'character': column > 0 ? column - 1 : 0,
      },
      'end': <String, Object?>{
        'line': line > 0 ? line - 1 : 0,
        'character': column > 0 ? column : 1,
      },
    },
    'severity': 1,
    'code': d['code'],
    'source': 'fsx',
    'message': d['message'],
    'data': <String, Object?>{
      'phase': d['phase'],
      'startOffset': d['startOffset'],
      'endOffset': d['endOffset'],
      'sourceMapPath': d['sourceMapPath'],
      'sourceMapNode': d['sourceMapNode'],
    },
  };
}

String _toFileUri(String path) {
  final file = File(path);
  final absolute =
      file.isAbsolute ? file.path : '${Directory.current.path}/$path';
  return Uri.file(absolute).toString();
}

Map<String, Object?> _diagnostic({
  required String phase,
  required String code,
  required String message,
  required SourceSpan span,
  required String? sourceMapPath,
  required Map<String, Object?>? sourceMapNode,
}) {
  return <String, Object?>{
    'phase': phase,
    'code': code,
    'message': message,
    'line': span.line,
    'column': span.column,
    'startOffset': span.startOffset,
    'endOffset': span.endOffset,
    'sourceMapPath': sourceMapPath,
    'sourceMapNode': sourceMapNode,
  };
}

String? _defaultSourceMapPath(String sourcePath) {
  if (!sourcePath.startsWith('lib/src/') || !sourcePath.endsWith('.fsx')) {
    return null;
  }
  return sourcePath
      .replaceFirst(RegExp(r'^lib/src/'), 'lib/generated/')
      .replaceFirst(RegExp(r'\.fsx$'), '.fsx.map.json');
}

Future<Map<String, Object?>?> _readSourceMapIfPresent({
  required String? sourceMapPath,
  required Future<bool> Function(String path) exists,
  required Future<String> Function(String path) read,
}) async {
  if (sourceMapPath == null || sourceMapPath.isEmpty) {
    return null;
  }
  if (!await exists(sourceMapPath)) {
    return null;
  }
  try {
    final raw = jsonDecode(await read(sourceMapPath));
    if (raw is Map<String, dynamic>) {
      return raw.cast<String, Object?>();
    }
  } catch (_) {
    return null;
  }
  return null;
}

Map<String, Object?>? _resolveSourceMapNode(
  Map<String, Object?>? sourceMap,
  SourceSpan span,
) {
  if (sourceMap == null) {
    return null;
  }
  final mappings = sourceMap['mappings'];
  if (mappings is! List) {
    return null;
  }

  Map<String, Object?>? best;
  var bestDistance = 1 << 30;

  for (final item in mappings) {
    if (item is! Map) {
      continue;
    }
    final row = item.cast<Object?, Object?>();
    final start = row['startOffset'];
    final end = row['endOffset'];
    if (start is! int || end is! int) {
      continue;
    }

    final contains = span.startOffset >= start && span.startOffset <= end;
    final distance = contains ? 0 : (span.startOffset - start).abs();
    if (distance < bestDistance) {
      bestDistance = distance;
      best = row.cast<String, Object?>();
    }
  }
  return best;
}

Map<String, Object?>? _resolveSourceMapNodeFromGeneratedPosition(
  Map<String, Object?> sourceMap, {
  required int line,
  required int column,
}) {
  final mappings = sourceMap['mappings'];
  if (mappings is! List) {
    return null;
  }

  Map<String, Object?>? best;
  var bestScore = 1 << 30;
  for (final item in mappings) {
    if (item is! Map) {
      continue;
    }
    final row = item.cast<Object?, Object?>();
    final startLine = row['generatedStartLine'];
    final startColumn = row['generatedStartColumn'];
    final endLine = row['generatedEndLine'];
    final endColumn = row['generatedEndColumn'];
    if (startLine is! int ||
        startColumn is! int ||
        endLine is! int ||
        endColumn is! int) {
      continue;
    }
    final contains = _containsGeneratedPosition(
      startLine: startLine,
      startColumn: startColumn,
      endLine: endLine,
      endColumn: endColumn,
      line: line,
      column: column,
    );
    final score = contains
        ? (endLine - startLine) * 10000 + (endColumn - startColumn).abs()
        : ((line - startLine).abs() * 1000 + (column - startColumn).abs());
    if (score < bestScore) {
      bestScore = score;
      best = row.cast<String, Object?>();
    }
  }
  return best;
}

bool _containsGeneratedPosition({
  required int startLine,
  required int startColumn,
  required int endLine,
  required int endColumn,
  required int line,
  required int column,
}) {
  if (line < startLine || line > endLine) {
    return false;
  }
  if (line == startLine && column < startColumn) {
    return false;
  }
  if (line == endLine && column > endColumn) {
    return false;
  }
  return true;
}

const _usage = '''
FSX CLI

Usage:
  fsx analyze <file.fsx> [--json] [--strict|--no-strict|--strict=true|--strict=false]
                          [--lsp]
                          [--source-map <path>|--source-map=<path>|--no-source-map]
  fsx map <file.fsx.map.json> --line <n> --column <n> [--json]
''';
