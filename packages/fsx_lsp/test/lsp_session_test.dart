import 'dart:io';

import 'package:fsx_lsp/fsx_lsp.dart';
import 'package:test/test.dart';

void main() {
  test('initialize returns server capabilities', () {
    final session = FsxLspSession();

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 1,
      'method': 'initialize',
      'params': <String, Object?>{},
    });

    expect(out, hasLength(1));
    expect(out.first['id'], 1);
    final result = out.first['result'] as Map<String, Object?>;
    final capabilities = result['capabilities'] as Map<String, Object?>;
    expect(capabilities['textDocumentSync'], 1);
    expect(capabilities['hoverProvider'], isTrue);
    expect(capabilities['definitionProvider'], isTrue);
    expect(capabilities['documentSymbolProvider'], isTrue);
    expect(capabilities['referencesProvider'], isTrue);
    expect(capabilities['renameProvider'], isA<Map>());
    expect(capabilities['completionProvider'], isA<Map>());
  });

  test('didOpen publishes diagnostics for invalid expression symbol', () {
    final session = FsxLspSession();

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'method': 'textDocument/didOpen',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{
          'uri': 'file:///tmp/page.fsx',
          'languageId': 'fsx',
          'version': 1,
          'text': '<Text value={missing}></Text>',
        },
      },
    });

    expect(out, hasLength(1));
    expect(out.first['method'], 'textDocument/publishDiagnostics');
    final params = out.first['params'] as Map<String, Object?>;
    final diagnostics = params['diagnostics'] as List<dynamic>;
    expect(diagnostics, isNotEmpty);
    expect(diagnostics.first['code'], 'expression.symbol.unknown');
  });

  test('didClose clears diagnostics', () {
    final session = FsxLspSession();

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'method': 'textDocument/didClose',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{'uri': 'file:///tmp/page.fsx'},
      },
    });

    expect(out, hasLength(1));
    final params = out.first['params'] as Map<String, Object?>;
    expect(params['diagnostics'], isEmpty);
  });

  test('shutdown request toggles shutdown flag', () {
    final session = FsxLspSession();

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 99,
      'method': 'shutdown',
    });

    expect(out, hasLength(1));
    expect(out.first['id'], 99);
    expect(session.shutdownRequested, isTrue);
  });

  test('hover returns tag details for open document position', () {
    final session = FsxLspSession();
    session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'method': 'textDocument/didOpen',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{
          'uri': 'file:///tmp/hover.fsx',
          'languageId': 'fsx',
          'version': 1,
          'text': '<Text value={title}></Text>',
        },
      },
    });

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 7,
      'method': 'textDocument/hover',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{'uri': 'file:///tmp/hover.fsx'},
        'position': <String, Object?>{'line': 0, 'character': 1},
      },
    });

    expect(out, hasLength(1));
    expect(out.first['id'], 7);
    final result = out.first['result'] as Map<String, Object?>;
    final contents = result['contents'] as Map<String, Object?>;
    expect(contents['value'], contains('FSX Tag: `Text`'));
  });

  test('hover returns null when document is not open', () {
    final session = FsxLspSession();
    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 8,
      'method': 'textDocument/hover',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{'uri': 'file:///tmp/missing.fsx'},
        'position': <String, Object?>{'line': 0, 'character': 1},
      },
    });

    expect(out, hasLength(1));
    expect(out.first['result'], isNull);
  });

  test('definition resolves local fsx import alias to target uri', () {
    final tempDir = Directory.systemTemp.createTempSync('fsx_lsp_def_');
    addTearDown(() => tempDir.deleteSync(recursive: true));

    final home = File('${tempDir.path}/home.fsx')
      ..writeAsStringSync('<Text>Home</Text>');
    final page = File('${tempDir.path}/page.fsx');
    page.writeAsStringSync(
        "@import './home.fsx' as HomePage;\n<HomePage></HomePage>");

    final session = FsxLspSession();
    session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'method': 'textDocument/didOpen',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{
          'uri': page.uri.toString(),
          'languageId': 'fsx',
          'version': 1,
          'text': page.readAsStringSync(),
        },
      },
    });

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 11,
      'method': 'textDocument/definition',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{'uri': page.uri.toString()},
        'position': <String, Object?>{'line': 1, 'character': 2},
      },
    });

    expect(out, hasLength(1));
    final result = out.first['result'] as Map<String, Object?>;
    expect(result['uri'], home.uri.toString());
    final range = result['range'] as Map<String, Object?>;
    expect(range['start'], isA<Map>());
    expect(range['end'], isA<Map>());
  });

  test('documentSymbol returns directives and element tree', () {
    final session = FsxLspSession();
    session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'method': 'textDocument/didOpen',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{
          'uri': 'file:///tmp/symbols.fsx',
          'languageId': 'fsx',
          'version': 1,
          'text':
              "@import './home.fsx' as Home;\n@component(stateful: true)\n<Column><Text>Hi</Text></Column>",
        },
      },
    });

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 12,
      'method': 'textDocument/documentSymbol',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{'uri': 'file:///tmp/symbols.fsx'},
      },
    });

    expect(out, hasLength(1));
    final result = out.first['result'] as List<dynamic>;
    expect(result, isNotEmpty);
    expect(result.any((s) => s['name'] == '@import'), isTrue);
    expect(result.any((s) => s['name'] == '@component'), isTrue);
    final root = result.firstWhere((s) => s['name'] == 'Column');
    expect(root['children'], isA<List>());
    final rootChildren = root['children'] as List<dynamic>;
    expect(rootChildren.any((s) => s['name'] == 'Text'), isTrue);
  });

  test('completion in tag context returns tags and aliases only', () {
    final session = FsxLspSession();
    session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'method': 'textDocument/didOpen',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{
          'uri': 'file:///tmp/completion.fsx',
          'languageId': 'fsx',
          'version': 1,
          'text':
              "@import './home.fsx' as HomePage;\n<Column><Text>Hi</Text></Column>",
        },
      },
    });

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 13,
      'method': 'textDocument/completion',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{'uri': 'file:///tmp/completion.fsx'},
        'position': <String, Object?>{'line': 1, 'character': 1},
      },
    });

    expect(out, hasLength(1));
    final result = out.first['result'] as List<dynamic>;
    expect(result.any((i) => i['label'] == '@import'), isFalse);
    expect(result.any((i) => i['label'] == 'Text'), isTrue);
    expect(result.any((i) => i['label'] == 'HomePage'), isTrue);
    expect(result.any((i) => i['label'] == 'fsx:if'), isTrue);
  });

  test('completion in directive context returns directive snippets', () {
    final session = FsxLspSession();
    session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'method': 'textDocument/didOpen',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{
          'uri': 'file:///tmp/directive_completion.fsx',
          'languageId': 'fsx',
          'version': 1,
          'text': '@\n<Column></Column>',
        },
      },
    });

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 14,
      'method': 'textDocument/completion',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{
          'uri': 'file:///tmp/directive_completion.fsx'
        },
        'position': <String, Object?>{'line': 0, 'character': 1},
      },
    });

    expect(out, hasLength(1));
    final result = out.first['result'] as List<dynamic>;
    expect(result.any((i) => i['label'] == '@import'), isTrue);
    expect(result.any((i) => i['label'] == 'Text'), isFalse);
    final import = result.firstWhere((i) => i['label'] == '@import');
    expect(import['insertText'], contains(r"@import '${1:path}'"));
    expect(import['insertTextFormat'], 2);
  });

  test('completion in expression context returns symbols', () {
    final session = FsxLspSession();
    session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'method': 'textDocument/didOpen',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{
          'uri': 'file:///tmp/expression_completion.fsx',
          'languageId': 'fsx',
          'version': 1,
          'text': '@props { final String title; }\n<Text value={}></Text>',
        },
      },
    });

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 15,
      'method': 'textDocument/completion',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{
          'uri': 'file:///tmp/expression_completion.fsx'
        },
        'position': <String, Object?>{'line': 1, 'character': 13},
      },
    });

    expect(out, hasLength(1));
    final result = out.first['result'] as List<dynamic>;
    expect(result.any((i) => i['label'] == 'title'), isTrue);
    expect(result.any((i) => i['label'] == '@import'), isFalse);
  });

  test('rename updates fsx import alias and tag usages', () {
    final session = FsxLspSession();
    const uri = 'file:///tmp/rename_alias.fsx';
    const source =
        "@import './home.fsx' as HomePage;\n<Column><HomePage></HomePage></Column>";
    session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'method': 'textDocument/didOpen',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{
          'uri': uri,
          'languageId': 'fsx',
          'version': 1,
          'text': source,
        },
      },
    });

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 16,
      'method': 'textDocument/rename',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{'uri': uri},
        'position': <String, Object?>{'line': 1, 'character': 10},
        'newName': 'DashboardPage',
      },
    });

    expect(out, hasLength(1));
    final result = out.first['result'] as Map<String, Object?>;
    final changes = result['changes'] as Map<String, Object?>;
    final edits = changes[uri] as List<dynamic>;
    expect(edits, hasLength(3));
    expect(edits.every((e) => e['newText'] == 'DashboardPage'), isTrue);
  });

  test('prepareRename returns import alias range and placeholder', () {
    final session = FsxLspSession();
    const uri = 'file:///tmp/prepare_rename_alias.fsx';
    const source =
        "@import './home.fsx' as HomePage;\n<Column><HomePage></HomePage></Column>";
    session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'method': 'textDocument/didOpen',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{
          'uri': uri,
          'languageId': 'fsx',
          'version': 1,
          'text': source,
        },
      },
    });

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 17,
      'method': 'textDocument/prepareRename',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{'uri': uri},
        'position': <String, Object?>{'line': 1, 'character': 10},
      },
    });

    expect(out, hasLength(1));
    final result = out.first['result'] as Map<String, Object?>;
    expect(result['placeholder'], 'HomePage');
    final range = result['range'] as Map<String, Object?>;
    expect(range['start'], isA<Map>());
    expect(range['end'], isA<Map>());
  });

  test('references returns alias declaration and tag usages', () {
    final session = FsxLspSession();
    const uri = 'file:///tmp/references_alias.fsx';
    const source =
        "@import './home.fsx' as HomePage;\n<Column><HomePage></HomePage></Column>";
    session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'method': 'textDocument/didOpen',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{
          'uri': uri,
          'languageId': 'fsx',
          'version': 1,
          'text': source,
        },
      },
    });

    final out = session.handleIncoming(<String, Object?>{
      'jsonrpc': '2.0',
      'id': 18,
      'method': 'textDocument/references',
      'params': <String, Object?>{
        'textDocument': <String, Object?>{'uri': uri},
        'position': <String, Object?>{'line': 1, 'character': 10},
      },
    });

    expect(out, hasLength(1));
    final result = out.first['result'] as List<dynamic>;
    expect(result, hasLength(3));
    expect(result.every((r) => r['uri'] == uri), isTrue);
  });
}
