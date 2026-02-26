import 'dart:io';

import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_parser/fsx_parser.dart';

class FsxLspSession {
  bool _shutdownRequested = false;
  final Map<String, String> _openDocuments = <String, String>{};

  bool get shutdownRequested => _shutdownRequested;

  List<Map<String, Object?>> handleIncoming(Map<String, Object?> message) {
    final out = <Map<String, Object?>>[];

    final method = message['method'];
    final hasId = message.containsKey('id');
    final id = message['id'];
    if (method is! String) {
      if (hasId) {
        out.add(_errorResponse(id, -32600, 'Invalid Request: missing method.'));
      }
      return out;
    }

    if (hasId) {
      out.addAll(_handleRequest(id, method, message['params']));
      return out;
    }

    out.addAll(_handleNotification(method, message['params']));
    return out;
  }

  List<Map<String, Object?>> _handleRequest(
    Object? id,
    String method,
    Object? params,
  ) {
    switch (method) {
      case 'initialize':
        return <Map<String, Object?>>[
          <String, Object?>{
            'jsonrpc': '2.0',
            'id': id,
            'result': <String, Object?>{
              'capabilities': <String, Object?>{
                'textDocumentSync': 1,
                'positionEncoding': 'utf-16',
                'hoverProvider': true,
                'definitionProvider': true,
                'documentSymbolProvider': true,
                'referencesProvider': true,
                'renameProvider': <String, Object?>{
                  'prepareProvider': true,
                },
                'completionProvider': <String, Object?>{
                  'triggerCharacters': <String>['<', '@'],
                },
              },
              'serverInfo': <String, Object?>{
                'name': 'fsx_lsp',
                'version': '0.1.0',
              },
            },
          },
        ];
      case 'shutdown':
        _shutdownRequested = true;
        return <Map<String, Object?>>[
          <String, Object?>{
            'jsonrpc': '2.0',
            'id': id,
            'result': null,
          },
        ];
      case 'textDocument/hover':
        return <Map<String, Object?>>[
          <String, Object?>{
            'jsonrpc': '2.0',
            'id': id,
            'result': _handleHover(params),
          },
        ];
      case 'textDocument/definition':
        return <Map<String, Object?>>[
          <String, Object?>{
            'jsonrpc': '2.0',
            'id': id,
            'result': _handleDefinition(params),
          },
        ];
      case 'textDocument/documentSymbol':
        return <Map<String, Object?>>[
          <String, Object?>{
            'jsonrpc': '2.0',
            'id': id,
            'result': _handleDocumentSymbol(params),
          },
        ];
      case 'textDocument/completion':
        return <Map<String, Object?>>[
          <String, Object?>{
            'jsonrpc': '2.0',
            'id': id,
            'result': _handleCompletion(params),
          },
        ];
      case 'textDocument/rename':
        return <Map<String, Object?>>[
          <String, Object?>{
            'jsonrpc': '2.0',
            'id': id,
            'result': _handleRename(params),
          },
        ];
      case 'textDocument/references':
        return <Map<String, Object?>>[
          <String, Object?>{
            'jsonrpc': '2.0',
            'id': id,
            'result': _handleReferences(params),
          },
        ];
      case 'textDocument/prepareRename':
        return <Map<String, Object?>>[
          <String, Object?>{
            'jsonrpc': '2.0',
            'id': id,
            'result': _handlePrepareRename(params),
          },
        ];
      default:
        return <Map<String, Object?>>[
          _errorResponse(id, -32601, 'Method not found: $method'),
        ];
    }
  }

  List<Map<String, Object?>> _handleNotification(
      String method, Object? params) {
    switch (method) {
      case 'textDocument/didOpen':
        return _handleDidOpen(params);
      case 'textDocument/didChange':
        return _handleDidChange(params);
      case 'textDocument/didClose':
        return _handleDidClose(params);
      case 'exit':
        // Entry point manages process exit behavior.
        return const <Map<String, Object?>>[];
      default:
        return const <Map<String, Object?>>[];
    }
  }

  List<Map<String, Object?>> _handleDidOpen(Object? params) {
    if (params is! Map) {
      return const <Map<String, Object?>>[];
    }
    final textDocument = params['textDocument'];
    if (textDocument is! Map) {
      return const <Map<String, Object?>>[];
    }
    final uri = textDocument['uri'];
    final text = textDocument['text'];
    if (uri is! String || text is! String) {
      return const <Map<String, Object?>>[];
    }
    _openDocuments[uri] = text;
    return <Map<String, Object?>>[_publishDiagnostics(uri, text)];
  }

  List<Map<String, Object?>> _handleDidChange(Object? params) {
    if (params is! Map) {
      return const <Map<String, Object?>>[];
    }
    final textDocument = params['textDocument'];
    final contentChanges = params['contentChanges'];
    if (textDocument is! Map ||
        contentChanges is! List ||
        contentChanges.isEmpty) {
      return const <Map<String, Object?>>[];
    }
    final uri = textDocument['uri'];
    if (uri is! String) {
      return const <Map<String, Object?>>[];
    }

    final first = contentChanges.first;
    if (first is! Map || first['text'] is! String) {
      return const <Map<String, Object?>>[];
    }
    final text = first['text'] as String;
    _openDocuments[uri] = text;
    return <Map<String, Object?>>[_publishDiagnostics(uri, text)];
  }

  List<Map<String, Object?>> _handleDidClose(Object? params) {
    if (params is! Map) {
      return const <Map<String, Object?>>[];
    }
    final textDocument = params['textDocument'];
    if (textDocument is! Map) {
      return const <Map<String, Object?>>[];
    }
    final uri = textDocument['uri'];
    if (uri is! String) {
      return const <Map<String, Object?>>[];
    }
    _openDocuments.remove(uri);
    return <Map<String, Object?>>[
      <String, Object?>{
        'jsonrpc': '2.0',
        'method': 'textDocument/publishDiagnostics',
        'params': <String, Object?>{
          'uri': uri,
          'diagnostics': <Object?>[],
        },
      },
    ];
  }

  Map<String, Object?> _publishDiagnostics(String uri, String text) {
    final parser = FsxParser();
    final parsed = parser.parseFile(text, path: uri);

    final diagnostics = <Map<String, Object?>>[];
    for (final parseError in parsed.errors) {
      diagnostics.add(
        _toLspDiagnostic(
          code: parseError.code,
          message: parseError.message,
          span: parseError.span,
          phase: 'parse',
        ),
      );
    }

    if (parsed.ast != null) {
      final analysis = FsxAnalyzer(
        registry: ComponentRegistry(),
        allowUnknownTags: true,
      ).analyze(parsed.ast!);
      for (final analysisError in analysis.errors) {
        diagnostics.add(
          _toLspDiagnostic(
            code: analysisError.code,
            message: analysisError.message,
            span: analysisError.span,
            phase: 'analysis',
          ),
        );
      }
    }

    return <String, Object?>{
      'jsonrpc': '2.0',
      'method': 'textDocument/publishDiagnostics',
      'params': <String, Object?>{
        'uri': uri,
        'diagnostics': diagnostics,
      },
    };
  }

  Map<String, Object?>? _handleHover(Object? params) {
    if (params is! Map) {
      return null;
    }
    final textDocument = params['textDocument'];
    final position = params['position'];
    if (textDocument is! Map || position is! Map) {
      return null;
    }

    final uri = textDocument['uri'];
    final line = position['line'];
    final character = position['character'];
    if (uri is! String || line is! int || character is! int) {
      return null;
    }

    final source = _openDocuments[uri];
    if (source == null) {
      return null;
    }

    final offset = _offsetFromPosition(source, line, character);
    if (offset == null) {
      return null;
    }

    final parsed = FsxParser().parseFile(source, path: uri);
    final ast = parsed.ast;
    if (ast == null) {
      return null;
    }

    final target = _findNodeAtOffset(ast.root, offset);
    if (target == null) {
      return null;
    }

    final contents = _hoverContentsForNode(target);
    final startLine = target.span.line > 0 ? target.span.line - 1 : 0;
    final startChar = target.span.column > 0 ? target.span.column - 1 : 0;
    final width = target.span.endOffset > target.span.startOffset
        ? target.span.endOffset - target.span.startOffset
        : 1;

    return <String, Object?>{
      'contents': <String, Object?>{
        'kind': 'markdown',
        'value': contents,
      },
      'range': <String, Object?>{
        'start': <String, Object?>{
          'line': startLine,
          'character': startChar,
        },
        'end': <String, Object?>{
          'line': startLine,
          'character': startChar + width,
        },
      },
    };
  }

  Object? _handleDefinition(Object? params) {
    if (params is! Map) {
      return null;
    }
    final textDocument = params['textDocument'];
    final position = params['position'];
    if (textDocument is! Map || position is! Map) {
      return null;
    }

    final uri = textDocument['uri'];
    final line = position['line'];
    final character = position['character'];
    if (uri is! String || line is! int || character is! int) {
      return null;
    }

    final source = _openDocuments[uri];
    if (source == null) {
      return null;
    }

    final offset = _offsetFromPosition(source, line, character);
    if (offset == null) {
      return null;
    }

    final parsed = FsxParser().parseFile(source, path: uri);
    final ast = parsed.ast;
    if (ast == null) {
      return null;
    }

    final targetNode = _findNodeAtOffset(ast.root, offset);
    if (targetNode is! FsxElement) {
      return null;
    }

    final aliasImport = ast.imports.firstWhere(
      (d) => d.alias == targetNode.tagName && d.packageUri.endsWith('.fsx'),
      orElse: () => FsxImportDirective(
        span: const SourceSpan(
          startOffset: 0,
          endOffset: 0,
          line: 1,
          column: 1,
        ),
        packageUri: '',
        alias: null,
        showSymbols: const <String>[],
      ),
    );

    if (aliasImport.packageUri.isEmpty) {
      return null;
    }

    final targetUri =
        _resolveFsxImportUri(baseUri: uri, importUri: aliasImport.packageUri);
    if (targetUri == null) {
      return null;
    }

    final range = _readTargetRange(targetUri);
    return <String, Object?>{
      'uri': targetUri,
      'range': range,
    };
  }

  Object? _handleDocumentSymbol(Object? params) {
    if (params is! Map) {
      return null;
    }
    final textDocument = params['textDocument'];
    if (textDocument is! Map) {
      return null;
    }
    final uri = textDocument['uri'];
    if (uri is! String) {
      return null;
    }
    final source = _openDocuments[uri];
    if (source == null) {
      return <Object?>[];
    }

    final parsed = FsxParser().parseFile(source, path: uri);
    final ast = parsed.ast;
    if (ast == null) {
      return <Object?>[];
    }

    final symbols = <Map<String, Object?>>[];
    if (ast.component != null) {
      symbols.add(
        _documentSymbol(
          name: '@component',
          detail:
              ast.component!.stateful ? 'stateful: true' : 'stateful: false',
          kind: 8,
          span: ast.component!.span,
        ),
      );
    }
    if (ast.propsBlock != null) {
      symbols.add(
        _documentSymbol(
          name: '@props',
          detail: 'Props block',
          kind: 8,
          span: ast.propsBlock!.span,
        ),
      );
    }
    if (ast.codeBlock != null) {
      symbols.add(
        _documentSymbol(
          name: '@code',
          detail: 'Code block',
          kind: 8,
          span: ast.codeBlock!.span,
        ),
      );
    }
    if (ast.lifecycleBlock != null) {
      symbols.add(
        _documentSymbol(
          name: '@lifecycle',
          detail: 'Lifecycle block',
          kind: 8,
          span: ast.lifecycleBlock!.span,
        ),
      );
    }

    for (final import in ast.imports) {
      symbols.add(
        _documentSymbol(
          name: '@import',
          detail: import.packageUri,
          kind: 2,
          span: import.span,
        ),
      );
    }

    symbols.add(_elementDocumentSymbol(ast.root));
    return symbols;
  }

  Object? _handleCompletion(Object? params) {
    if (params is! Map) {
      return null;
    }
    final textDocument = params['textDocument'];
    final position = params['position'];
    if (textDocument is! Map || position is! Map) {
      return null;
    }
    final uri = textDocument['uri'];
    final line = position['line'];
    final character = position['character'];
    if (uri is! String || line is! int || character is! int) {
      return null;
    }
    final source = _openDocuments[uri];
    if (source == null) {
      return <Object?>[];
    }
    final offset = _offsetFromPosition(source, line, character);
    if (offset == null) {
      return <Object?>[];
    }

    final parsed = FsxParser().parseFile(source, path: uri);
    final ast = parsed.ast;
    final context = _detectCompletionContext(source, offset);
    final seen = <String>{};
    final items = <Map<String, Object?>>[];

    void addItem({
      required String label,
      required int kind,
      required String detail,
      String? insertText,
      int? insertTextFormat,
    }) {
      if (!seen.add(label)) {
        return;
      }
      items.add(<String, Object?>{
        'label': label,
        'kind': kind,
        'detail': detail,
        if (insertText != null) 'insertText': insertText,
        if (insertTextFormat != null) 'insertTextFormat': insertTextFormat,
      });
    }

    if (context == _CompletionContext.directive ||
        context == _CompletionContext.generic) {
      for (final directive in _directiveCompletions) {
        addItem(
          label: directive.label,
          kind: 14,
          detail: 'FSX directive',
          insertText: directive.insertText,
          insertTextFormat: 2,
        );
      }
    }

    if (context == _CompletionContext.tag ||
        context == _CompletionContext.generic) {
      addItem(label: 'fsx:if', kind: 7, detail: 'FSX control-flow tag');
      addItem(label: 'fsx:for', kind: 7, detail: 'FSX control-flow tag');
      for (final builtIn in _defaultTagCompletions) {
        addItem(label: builtIn, kind: 7, detail: 'Common Flutter widget');
      }
    }

    if (ast != null) {
      if (context == _CompletionContext.tag ||
          context == _CompletionContext.generic) {
        for (final import in ast.imports) {
          final alias = import.alias;
          if (alias != null && alias.isNotEmpty) {
            addItem(label: alias, kind: 7, detail: 'Imported FSX alias');
          }
        }
        _collectElementTags(
          ast.root,
          (tag) => addItem(label: tag, kind: 7, detail: 'Tag in current file'),
        );
      }

      if (context == _CompletionContext.expression ||
          context == _CompletionContext.generic) {
        for (final symbol in _extractExpressionSymbols(ast)) {
          addItem(label: symbol, kind: 6, detail: 'Symbol');
        }
      }
    }

    return items;
  }

  Object? _handleRename(Object? params) {
    final renameContext = _aliasRenameContextFromParams(params);
    if (renameContext == null) {
      return null;
    }
    final newName = (params as Map)['newName'];
    if (newName is! String ||
        !RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(newName) ||
        newName == renameContext.oldName) {
      return null;
    }

    final edits = _renameAliasEdits(
      source: renameContext.source,
      oldName: renameContext.oldName,
      newName: newName,
    );
    if (edits.isEmpty) {
      return null;
    }

    return <String, Object?>{
      'changes': <String, Object?>{
        renameContext.uri: edits,
      },
    };
  }

  Object? _handlePrepareRename(Object? params) {
    final renameContext = _aliasRenameContextFromParams(params);
    if (renameContext == null) {
      return null;
    }
    return <String, Object?>{
      'range': <String, Object?>{
        'start': _positionFromOffset(
            renameContext.source, renameContext.range.startOffset),
        'end': _positionFromOffset(
            renameContext.source, renameContext.range.endOffset),
      },
      'placeholder': renameContext.oldName,
    };
  }

  Object? _handleReferences(Object? params) {
    final renameContext = _aliasRenameContextFromParams(params);
    if (renameContext == null) {
      return <Object?>[];
    }
    final edits = _renameAliasEdits(
      source: renameContext.source,
      oldName: renameContext.oldName,
      newName: renameContext.oldName,
    );
    return edits
        .map(
          (edit) => <String, Object?>{
            'uri': renameContext.uri,
            'range': edit['range'],
          },
        )
        .toList();
  }

  int? _offsetFromPosition(
      String source, int lineZeroBased, int charZeroBased) {
    if (lineZeroBased < 0 || charZeroBased < 0) {
      return null;
    }
    var line = 0;
    var offset = 0;
    while (line < lineZeroBased && offset < source.length) {
      final code = source.codeUnitAt(offset);
      offset++;
      if (code == 10) {
        line++;
      }
    }
    if (line != lineZeroBased) {
      return null;
    }

    final target = offset + charZeroBased;
    if (target < 0 || target > source.length) {
      return null;
    }
    return target;
  }

  FsxNode? _findNodeAtOffset(FsxNode node, int offset) {
    if (offset < node.span.startOffset || offset > node.span.endOffset) {
      return null;
    }
    if (node is FsxElement) {
      for (final child in node.children) {
        final found = _findNodeAtOffset(child, offset);
        if (found != null) {
          return found;
        }
      }
    }
    return node;
  }

  String _hoverContentsForNode(FsxNode node) {
    if (node is FsxElement) {
      final typeArgs = node.typeArguments ?? '';
      return 'FSX Tag: `${node.tagName}$typeArgs`';
    }
    if (node is FsxInterpolation) {
      return 'FSX Interpolation: `${node.expression}`';
    }
    if (node is FsxExpressionNode) {
      return 'FSX Expression: `${node.expression}`';
    }
    if (node is FsxText) {
      final text = node.text.trim();
      return text.isEmpty ? 'FSX Text Node' : 'FSX Text: `$text`';
    }
    return 'FSX Node: `${node.runtimeType}`';
  }

  String? _resolveFsxImportUri({
    required String baseUri,
    required String importUri,
  }) {
    if (importUri.startsWith('./') || importUri.startsWith('../')) {
      final base = Uri.tryParse(baseUri);
      if (base == null) {
        return null;
      }
      return base.resolve(importUri).toString();
    }
    if (importUri.startsWith('file://')) {
      return importUri;
    }
    return null;
  }

  Map<String, Object?> _readTargetRange(String uriText) {
    final uri = Uri.tryParse(uriText);
    if (uri == null || uri.scheme != 'file') {
      return _zeroRange();
    }
    final file = File.fromUri(uri);
    if (!file.existsSync()) {
      return _zeroRange();
    }
    try {
      final source = file.readAsStringSync();
      final parsed = FsxParser().parseFile(source, path: uriText);
      final ast = parsed.ast;
      if (ast == null) {
        return _zeroRange();
      }
      final span = ast.root.span;
      final line = span.line > 0 ? span.line - 1 : 0;
      final char = span.column > 0 ? span.column - 1 : 0;
      return <String, Object?>{
        'start': <String, Object?>{'line': line, 'character': char},
        'end': <String, Object?>{'line': line, 'character': char + 1},
      };
    } catch (_) {
      return _zeroRange();
    }
  }

  Map<String, Object?> _zeroRange() {
    return <String, Object?>{
      'start': <String, Object?>{'line': 0, 'character': 0},
      'end': <String, Object?>{'line': 0, 'character': 1},
    };
  }

  Map<String, Object?> _elementDocumentSymbol(FsxElement element) {
    final children = <Map<String, Object?>>[];
    for (final child in element.children) {
      if (child is FsxElement) {
        children.add(_elementDocumentSymbol(child));
      }
    }
    return _documentSymbol(
      name: element.tagName,
      detail: element.typeArguments,
      kind: 5,
      span: element.span,
      children: children,
    );
  }

  Map<String, Object?> _documentSymbol({
    required String name,
    required int kind,
    required SourceSpan span,
    String? detail,
    List<Map<String, Object?>>? children,
  }) {
    final line = span.line > 0 ? span.line - 1 : 0;
    final char = span.column > 0 ? span.column - 1 : 0;
    final width = span.endOffset > span.startOffset
        ? span.endOffset - span.startOffset
        : 1;
    return <String, Object?>{
      'name': name,
      'detail': detail ?? '',
      'kind': kind,
      'range': <String, Object?>{
        'start': <String, Object?>{'line': line, 'character': char},
        'end': <String, Object?>{'line': line, 'character': char + width},
      },
      'selectionRange': <String, Object?>{
        'start': <String, Object?>{'line': line, 'character': char},
        'end': <String, Object?>{'line': line, 'character': char + width},
      },
      'children': children ?? <Object?>[],
    };
  }

  Map<String, Object?> _toLspDiagnostic({
    required String code,
    required String message,
    required SourceSpan span,
    required String phase,
  }) {
    final line = span.line > 0 ? span.line - 1 : 0;
    final char = span.column > 0 ? span.column - 1 : 0;
    final width = span.endOffset > span.startOffset
        ? span.endOffset - span.startOffset
        : 1;
    return <String, Object?>{
      'range': <String, Object?>{
        'start': <String, Object?>{
          'line': line,
          'character': char,
        },
        'end': <String, Object?>{
          'line': line,
          'character': char + width,
        },
      },
      'severity': 1,
      'code': code,
      'source': 'fsx',
      'message': message,
      'data': <String, Object?>{
        'phase': phase,
        'startOffset': span.startOffset,
        'endOffset': span.endOffset,
      },
    };
  }

  Map<String, Object?> _errorResponse(Object? id, int code, String message) {
    return <String, Object?>{
      'jsonrpc': '2.0',
      'id': id,
      'error': <String, Object?>{
        'code': code,
        'message': message,
      },
    };
  }

  void _collectElementTags(
      FsxElement element, void Function(String tag) onTag) {
    onTag(element.tagName);
    for (final child in element.children) {
      if (child is FsxElement) {
        _collectElementTags(child, onTag);
      }
    }
  }

  _CompletionContext _detectCompletionContext(String source, int offset) {
    if (offset > 0 && source[offset - 1] == '@') {
      return _CompletionContext.directive;
    }
    if (_isDirectiveLine(source, offset)) {
      return _CompletionContext.directive;
    }
    if (_isInsideExpression(source, offset)) {
      return _CompletionContext.expression;
    }
    if (_isInsideTag(source, offset)) {
      return _CompletionContext.tag;
    }
    return _CompletionContext.generic;
  }

  bool _isDirectiveLine(String source, int offset) {
    var lineStart = offset;
    while (lineStart > 0 && source.codeUnitAt(lineStart - 1) != 10) {
      lineStart--;
    }
    final linePrefix = source.substring(lineStart, offset).trimLeft();
    return linePrefix.startsWith('@');
  }

  bool _isInsideExpression(String source, int offset) {
    var depth = 0;
    for (var i = 0; i < offset && i < source.length; i++) {
      if (source[i] == '{') {
        depth++;
      } else if (source[i] == '}' && depth > 0) {
        depth--;
      }
    }
    return depth > 0;
  }

  bool _isInsideTag(String source, int offset) {
    final safe = offset.clamp(0, source.length);
    final left = source.substring(0, safe);
    final lastOpen = left.lastIndexOf('<');
    final lastClose = left.lastIndexOf('>');
    return lastOpen > lastClose;
  }

  _TextRange? _identifierRangeAtOffset(String source, int offset) {
    if (source.isEmpty) {
      return null;
    }
    var cursor = offset.clamp(0, source.length);
    if (cursor == source.length && cursor > 0) {
      cursor--;
    }
    if (!_isIdentifierChar(source.codeUnitAt(cursor)) &&
        cursor > 0 &&
        _isIdentifierChar(source.codeUnitAt(cursor - 1))) {
      cursor--;
    }
    if (!_isIdentifierChar(source.codeUnitAt(cursor))) {
      return null;
    }

    var start = cursor;
    while (start > 0 && _isIdentifierChar(source.codeUnitAt(start - 1))) {
      start--;
    }
    var end = cursor + 1;
    while (end < source.length && _isIdentifierChar(source.codeUnitAt(end))) {
      end++;
    }
    return _TextRange(start, end);
  }

  bool _isIdentifierChar(int codeUnit) =>
      (codeUnit >= 65 && codeUnit <= 90) ||
      (codeUnit >= 97 && codeUnit <= 122) ||
      (codeUnit >= 48 && codeUnit <= 57) ||
      codeUnit == 95;

  List<Map<String, Object?>> _renameAliasEdits({
    required String source,
    required String oldName,
    required String newName,
  }) {
    final edits = <Map<String, Object?>>[];
    final pattern = RegExp('\\b${RegExp.escape(oldName)}\\b');
    for (final match in pattern.allMatches(source)) {
      final start = match.start;
      final end = match.end;
      if (!_isAliasDeclarationOccurrence(source, start) &&
          !_isTagAliasOccurrence(source, start)) {
        continue;
      }
      edits.add(
        <String, Object?>{
          'range': <String, Object?>{
            'start': _positionFromOffset(source, start),
            'end': _positionFromOffset(source, end),
          },
          'newText': newName,
        },
      );
    }
    return edits;
  }

  _AliasRenameContext? _aliasRenameContextFromParams(Object? params) {
    if (params is! Map) {
      return null;
    }
    final textDocument = params['textDocument'];
    final position = params['position'];
    if (textDocument is! Map || position is! Map) {
      return null;
    }

    final uri = textDocument['uri'];
    final line = position['line'];
    final character = position['character'];
    if (uri is! String || line is! int || character is! int) {
      return null;
    }
    final source = _openDocuments[uri];
    if (source == null) {
      return null;
    }
    final offset = _offsetFromPosition(source, line, character);
    if (offset == null) {
      return null;
    }

    final range = _identifierRangeAtOffset(source, offset);
    if (range == null) {
      return null;
    }
    final oldName = source.substring(range.startOffset, range.endOffset);

    final parsed = FsxParser().parseFile(source, path: uri);
    final ast = parsed.ast;
    if (ast == null || !ast.imports.any((i) => i.alias == oldName)) {
      return null;
    }

    return _AliasRenameContext(
      uri: uri,
      source: source,
      oldName: oldName,
      range: range,
    );
  }

  bool _isAliasDeclarationOccurrence(String source, int startOffset) {
    var lineStart = startOffset;
    while (lineStart > 0 && source.codeUnitAt(lineStart - 1) != 10) {
      lineStart--;
    }
    var lineEnd = startOffset;
    while (lineEnd < source.length && source.codeUnitAt(lineEnd) != 10) {
      lineEnd++;
    }
    final line = source.substring(lineStart, lineEnd);
    if (!line.trimLeft().startsWith('@import')) {
      return false;
    }
    final relative = startOffset - lineStart;
    final prefix = line.substring(0, relative);
    return RegExp(r'\bas\s*$').hasMatch(prefix.trimRight());
  }

  bool _isTagAliasOccurrence(String source, int startOffset) {
    if (startOffset <= 0) {
      return false;
    }
    final previous = source.codeUnitAt(startOffset - 1);
    if (previous == 60) {
      return true;
    }
    return startOffset >= 2 &&
        previous == 47 &&
        source.codeUnitAt(startOffset - 2) == 60;
  }

  Map<String, Object?> _positionFromOffset(String source, int offset) {
    var line = 0;
    var character = 0;
    final safe = offset.clamp(0, source.length);
    for (var i = 0; i < safe; i++) {
      if (source.codeUnitAt(i) == 10) {
        line++;
        character = 0;
      } else {
        character++;
      }
    }
    return <String, Object?>{
      'line': line,
      'character': character,
    };
  }

  Set<String> _extractExpressionSymbols(FsxFile ast) {
    final symbols = <String>{};

    for (final import in ast.imports) {
      final alias = import.alias;
      if (alias != null && alias.isNotEmpty) {
        symbols.add(alias);
      }
    }

    if (ast.propsBlock != null) {
      final code = ast.propsBlock!.dartCode;
      for (final statement in code.split(';')) {
        final cleaned = statement.trim();
        if (cleaned.isEmpty) {
          continue;
        }
        final left = cleaned.split('=').first.trim();
        final tokens =
            left.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
        if (tokens.isEmpty) {
          continue;
        }
        final name = tokens.last;
        if (RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name)) {
          symbols.add(name);
        }
      }
    }

    if (ast.codeBlock != null) {
      final code = ast.codeBlock!.dartCode;
      for (final match in RegExp(
        r'\b(?:final|var|const)\s+([A-Za-z_][A-Za-z0-9_]*)',
      ).allMatches(code)) {
        symbols.add(match.group(1)!);
      }
      for (final match in RegExp(
        r'\b[A-Za-z_][A-Za-z0-9_<>\?]*\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?:=|;)',
      ).allMatches(code)) {
        symbols.add(match.group(1)!);
      }
    }

    symbols.addAll(const <String>{'context', 'widget'});
    return symbols;
  }
}

const _defaultTagCompletions = <String>{
  'Container',
  'Column',
  'Row',
  'Stack',
  'Text',
  'Center',
  'Scaffold',
  'MaterialApp',
  'SizedBox',
  'Expanded',
  'ListView',
  'Padding',
};

const _directiveCompletions = <_DirectiveCompletion>[
  _DirectiveCompletion('@import', "@import '\${1:path}'\${2: as Alias};"),
  _DirectiveCompletion('@component', '@component(stateful: \${1:false})'),
  _DirectiveCompletion('@props', '@props {\n  \${1:final String title;}\n}'),
  _DirectiveCompletion('@code', '@code {\n  \${1:final count = 0;}\n}'),
  _DirectiveCompletion(
    '@lifecycle',
    '@lifecycle {\n  \${1:@override void initState() { super.initState(); }}\n}',
  ),
];

class _DirectiveCompletion {
  final String label;
  final String insertText;

  const _DirectiveCompletion(this.label, this.insertText);
}

enum _CompletionContext { directive, tag, expression, generic }

class _TextRange {
  final int startOffset;
  final int endOffset;

  const _TextRange(this.startOffset, this.endOffset);
}

class _AliasRenameContext {
  final String uri;
  final String source;
  final String oldName;
  final _TextRange range;

  const _AliasRenameContext({
    required this.uri,
    required this.source,
    required this.oldName,
    required this.range,
  });
}
