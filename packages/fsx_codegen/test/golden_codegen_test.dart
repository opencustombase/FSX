import 'dart:io';

import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_codegen/fsx_codegen.dart';
import 'package:fsx_parser/fsx_parser.dart';
import 'package:test/test.dart';

void main() {
  final fixturesDir = Directory('test/fixtures/golden');
  final updateGoldens = Platform.environment['UPDATE_GOLDENS'] == '1' ||
      Platform.environment['UPDATE_GOLDENS'] == 'true';

  final fixtureFiles = fixturesDir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.fsx'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  test('golden fixtures exist', () {
    expect(fixtureFiles, isNotEmpty);
  });

  for (final fsxFile in fixtureFiles) {
    final stem = _basenameWithoutExtension(fsxFile.path);
    final expectedFile = File('${fixturesDir.path}/$stem.expected.dart');
    test('golden codegen: $stem', () {
      final source = fsxFile.readAsStringSync();
      final parsed = FsxParser().parseFile(source, path: 'fixture/$stem.fsx');
      expect(parsed.hasErrors, isFalse, reason: 'Parser errors for $stem');
      expect(parsed.ast, isNotNull, reason: 'AST is null for $stem');

      final analysis = FsxAnalyzer(
        registry: _fixtureRegistry(),
        knownSymbols: _fixtureKnownSymbols(),
      ).analyze(parsed.ast!);
      expect(
        analysis.hasErrors,
        isFalse,
        reason: 'Analyzer errors for $stem: ${analysis.errors}',
      );

      final className = _pascal(stem);
      final generated = FsxCodeGenerator(
        options: GenerationOptions(className: className, stateful: false),
      ).generate(analysis);
      expect(
        generated.hasErrors,
        isFalse,
        reason: 'Codegen errors for $stem: ${generated.errors}',
      );
      final output = generated.outputDart!;

      if (updateGoldens || !expectedFile.existsSync()) {
        expectedFile.writeAsStringSync(output);
      }

      final expected = expectedFile.readAsStringSync();
      expect(
        _normalize(output),
        _normalize(expected),
        reason: 'Golden mismatch for $stem.\n'
            'Set UPDATE_GOLDENS=1 to refresh expected snapshots.',
      );
    });
  }
}

ComponentRegistry _fixtureRegistry() {
  return ComponentRegistry(
    builtIns: {
      'Column': const ComponentSpec(
        name: 'Column',
        props: {},
        allowsChildren: true,
      ),
      'Text': const ComponentSpec(
        name: 'Text',
        props: {
          'value': PropSpec(name: 'value', type: 'dynamic', required: false),
        },
        allowsChildren: true,
      ),
      'ListTile': const ComponentSpec(
        name: 'ListTile',
        props: {
          'title': PropSpec(name: 'title', type: 'dynamic', required: false),
        },
        allowsChildren: false,
      ),
      'ElevatedButton': const ComponentSpec(
        name: 'ElevatedButton',
        props: {
          'onPressed':
              PropSpec(name: 'onPressed', type: 'dynamic', required: false),
        },
        allowsChildren: true,
      ),
    },
    imported: {
      'Button': const ComponentSpec(
        name: 'Button',
        props: {
          'onTap': PropSpec(name: 'onTap', type: 'dynamic', required: true),
        },
        allowsChildren: true,
      ),
    },
  );
}

Set<String> _fixtureKnownSymbols() {
  return {
    'title',
    'onSubmit',
    'items',
    'selected',
    'onSave',
    'count',
  };
}

String _basenameWithoutExtension(String path) {
  final fileName = path.replaceAll('\\', '/').split('/').last;
  final dot = fileName.lastIndexOf('.');
  if (dot <= 0) {
    return fileName;
  }
  return fileName.substring(0, dot);
}

String _pascal(String name) {
  final parts =
      name.split(RegExp(r'[^A-Za-z0-9]+')).where((p) => p.isNotEmpty).toList();
  return parts
      .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
      .join();
}

String _normalize(String input) {
  return input.replaceAll(RegExp(r'\s+'), '');
}
