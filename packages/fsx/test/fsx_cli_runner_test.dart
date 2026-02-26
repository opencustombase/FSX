import 'dart:convert';

import 'package:fsx/src/cli/fsx_cli_runner.dart';
import 'package:test/test.dart';

void main() {
  test('analyze emits json diagnostics and non-zero exit on error', () async {
    final out = StringBuffer();
    final err = StringBuffer();

    final code = await runFsxCli(
      ['analyze', 'a.fsx', '--json'],
      out: out,
      err: err,
      fileExists: (_) async => true,
      readFile: (_) async => '<Text value={missing}></Text>',
    );

    expect(code, 1);
    expect(err.toString(), isEmpty);

    final payload = jsonDecode(out.toString().trim()) as Map<String, dynamic>;
    expect(payload['command'], 'analyze');
    expect(payload['path'], 'a.fsx');
    expect(payload['success'], false);
    expect(payload['strict'], true);
    expect(payload['sourceMapPath'], isNull);
    final diagnostics = payload['diagnostics'] as List<dynamic>;
    expect(diagnostics, isNotEmpty);
    expect(diagnostics.first['code'], 'expression.symbol.unknown');
  });

  test('analyze returns success for valid template in strict mode', () async {
    final out = StringBuffer();
    final err = StringBuffer();

    final code = await runFsxCli(
      ['analyze', 'ok.fsx'],
      out: out,
      err: err,
      fileExists: (_) async => true,
      readFile: (_) async =>
          '@props { final String title; }<Text value={title}></Text>',
    );

    expect(code, 0);
    expect(err.toString(), isEmpty);
    expect(out.toString(), contains('OK: ok.fsx'));
  });

  test('analyze supports --no-strict to suppress unknown symbol diagnostics',
      () async {
    final out = StringBuffer();
    final err = StringBuffer();

    final code = await runFsxCli(
      ['analyze', 'x.fsx', '--no-strict'],
      out: out,
      err: err,
      fileExists: (_) async => true,
      readFile: (_) async => '<Text value={missing}></Text>',
    );

    expect(code, 0);
    expect(err.toString(), isEmpty);
    expect(out.toString(), contains('OK: x.fsx'));
  });

  test('returns file not found when input path is missing on disk', () async {
    final out = StringBuffer();
    final err = StringBuffer();

    final code = await runFsxCli(
      ['analyze', 'missing.fsx'],
      out: out,
      err: err,
      fileExists: (_) async => false,
      readFile: (_) async => '',
    );

    expect(code, 66);
    expect(err.toString(), contains('File not found: missing.fsx'));
  });

  test('analyze attaches source map node context when map is present',
      () async {
    final out = StringBuffer();
    final err = StringBuffer();
    final mapPath = 'lib/generated/page.fsx.map.json';

    final code = await runFsxCli(
      ['analyze', 'lib/src/page.fsx', '--json'],
      out: out,
      err: err,
      fileExists: (path) async => path == 'lib/src/page.fsx' || path == mapPath,
      readFile: (path) async {
        if (path == mapPath) {
          return '''
{"version":1,"sourcePath":"lib/src/page.fsx","generatedPath":"lib/generated/page.g.dart","className":"Page","mappings":[{"path":"root","kind":"FsxElement","tagName":"Text","line":1,"column":1,"startOffset":0,"endOffset":29}]}
''';
        }
        return '<Text value={missing}></Text>';
      },
    );

    expect(code, 1);
    expect(err.toString(), isEmpty);
    final payload = jsonDecode(out.toString().trim()) as Map<String, dynamic>;
    expect(payload['sourceMapPath'], mapPath);
    final diagnostics = payload['diagnostics'] as List<dynamic>;
    expect(diagnostics.first['sourceMapPath'], mapPath);
    expect(diagnostics.first['sourceMapNode']['tagName'], 'Text');
  });

  test('analyze supports --no-source-map', () async {
    final out = StringBuffer();
    final err = StringBuffer();

    final code = await runFsxCli(
      ['analyze', 'lib/src/page.fsx', '--json', '--no-source-map'],
      out: out,
      err: err,
      fileExists: (_) async => true,
      readFile: (_) async => '<Text value={missing}></Text>',
    );

    expect(code, 1);
    final payload = jsonDecode(out.toString().trim()) as Map<String, dynamic>;
    expect(payload['sourceMapPath'], isNull);
  });

  test('analyze supports --lsp output shape', () async {
    final out = StringBuffer();
    final err = StringBuffer();

    final code = await runFsxCli(
      ['analyze', 'a.fsx', '--lsp'],
      out: out,
      err: err,
      fileExists: (_) async => true,
      readFile: (_) async => '<Text value={missing}></Text>',
    );

    expect(code, 1);
    expect(err.toString(), isEmpty);
    final payload = jsonDecode(out.toString().trim()) as Map<String, dynamic>;
    expect(payload['uri'], contains('a.fsx'));
    final diagnostics = payload['diagnostics'] as List<dynamic>;
    expect(diagnostics, isNotEmpty);
    expect(diagnostics.first['source'], 'fsx');
    expect(diagnostics.first['code'], 'expression.symbol.unknown');
    expect(
        diagnostics.first['range']['start']['line'], greaterThanOrEqualTo(0));
  });

  test('map resolves generated line/column to fsx node', () async {
    final out = StringBuffer();
    final err = StringBuffer();
    const mapPath = 'lib/generated/page.fsx.map.json';

    final code = await runFsxCli(
      ['map', mapPath, '--line', '8', '--column', '10', '--json'],
      out: out,
      err: err,
      fileExists: (path) async => path == mapPath,
      readFile: (_) async => '''
{"version":1,"sourcePath":"lib/src/page.fsx","generatedPath":"lib/generated/page.g.dart","className":"Page","mappings":[{"path":"root","kind":"FsxElement","tagName":"Column","line":1,"column":1,"startOffset":0,"endOffset":39,"generatedStartLine":7,"generatedStartColumn":8,"generatedEndLine":9,"generatedEndColumn":2},{"path":"root.children[0]","kind":"FsxElement","tagName":"Text","line":1,"column":9,"startOffset":8,"endOffset":32,"generatedStartLine":8,"generatedStartColumn":3,"generatedEndLine":8,"generatedEndColumn":28}]}
''',
    );

    expect(code, 0);
    expect(err.toString(), isEmpty);
    final payload = jsonDecode(out.toString().trim()) as Map<String, dynamic>;
    expect(payload['sourceMapPath'], mapPath);
    expect(payload['generatedLine'], 8);
    expect(payload['generatedColumn'], 10);
    expect(payload['match']['tagName'], 'Text');
  });

  test('map returns not found when no generated mapping matches', () async {
    final out = StringBuffer();
    final err = StringBuffer();
    const mapPath = 'lib/generated/page.fsx.map.json';

    final code = await runFsxCli(
      ['map', mapPath, '--line', '99', '--column', '99'],
      out: out,
      err: err,
      fileExists: (path) async => path == mapPath,
      readFile: (_) async => '''
{"version":1,"sourcePath":"lib/src/page.fsx","generatedPath":"lib/generated/page.g.dart","className":"Page","mappings":[]}
''',
    );

    expect(code, 1);
    expect(err.toString(), isEmpty);
    expect(out.toString(), contains('No FSX mapping found'));
  });
}
