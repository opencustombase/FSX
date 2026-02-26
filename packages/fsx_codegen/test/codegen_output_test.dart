import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_codegen/fsx_codegen.dart';
import 'package:fsx_parser/fsx_parser.dart';
import 'package:test/test.dart';

AnalysisResult analyze(String source, {required Set<String> knownSymbols}) {
  final parser = FsxParser();
  final parsed = parser.parseFile(source, path: 'output.fsx');
  expect(parsed.hasErrors, isFalse);

  final registry = ComponentRegistry(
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

  return FsxAnalyzer(
    registry: registry,
    knownSymbols: knownSymbols,
  ).analyze(parsed.ast!);
}

void main() {
  String normalize(String input) {
    return input.replaceAll(RegExp(r'\s+'), '');
  }

  test('generated output for login example matches expected', () {
    const source = "@import 'package:flutter/material.dart';"
        '<Column><Text value={title}></Text><Button onTap={onSubmit}><Text>Sign in</Text></Button></Column>';
    final analysis = analyze(source, knownSymbols: {'title', 'onSubmit'});

    final generator = FsxCodeGenerator(
      options: const GenerationOptions(className: 'Login', stateful: false),
    );
    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    const expected = '''
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: prefer_const_constructors_in_immutables, unused_element

import 'package:flutter/material.dart';

class Login extends StatelessWidget {
  Login({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(value: title),
      Button(onTap: onSubmit, child: Text('Sign in'))
    ]);
  }
}
''';
    expect(normalize(result.outputDart!), normalize(expected));
  });

  test('generated output for list example matches expected', () {
    const source = "@import 'package:flutter/material.dart';"
        '<Column>{items.map((item) => ListTile(title: item.name))}</Column>';
    final analysis = analyze(source, knownSymbols: {'items'});

    final generator = FsxCodeGenerator(
      options: const GenerationOptions(
        className: 'ListViewFsx',
        stateful: false,
      ),
    );
    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    const expected = '''
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: prefer_const_constructors_in_immutables, unused_element

import 'package:flutter/material.dart';

class ListViewFsx extends StatelessWidget {
  ListViewFsx({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      ...(items.map((item) => ListTile(title: item.name))).toList()
    ]);
  }
}
''';
    expect(normalize(result.outputDart!), normalize(expected));
  });
}
