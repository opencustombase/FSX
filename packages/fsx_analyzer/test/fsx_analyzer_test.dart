import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_parser/fsx_parser.dart';
import 'package:test/test.dart';

FsxAnalyzer buildAnalyzer() {
  final textSpec = ComponentSpec(
    name: 'Text',
    props: {
      'value': const PropSpec(name: 'value', type: 'String', required: true),
    },
    allowsChildren: false,
  );

  final columnSpec = ComponentSpec(
    name: 'Column',
    props: const {},
    allowsChildren: true,
  );

  final buttonSpec = ComponentSpec(
    name: 'Button',
    props: {
      'onTap': const PropSpec(name: 'onTap', type: 'dynamic', required: true),
    },
    allowsChildren: true,
  );

  return FsxAnalyzer(
    registry: ComponentRegistry(
      builtIns: {'Text': textSpec, 'Column': columnSpec},
      imported: {'Button': buttonSpec},
    ),
    knownSymbols: {'title', 'onSubmit', 'items', 'user'},
  );
}

void main() {
  final parser = FsxParser();

  test('valid AST produces no analysis errors', () {
    const src =
        '<Column><Button onTap={onSubmit}><Text value={title} /></Button></Column>';
    final parsed = parser.parseFile(src, path: 'a.fsx');
    expect(parsed.hasErrors, isFalse);

    final analyzer = buildAnalyzer();
    final result = analyzer.analyze(parsed.ast!);

    expect(result.hasErrors, isFalse);
  });

  test('unknown tag produces analysis error with span', () {
    const src = '<Colum></Colum>';
    final parsed = parser.parseFile(src, path: 'a.fsx');

    final analyzer = buildAnalyzer();
    final result = analyzer.analyze(parsed.ast!);

    expect(result.hasErrors, isTrue);
    expect(result.errors.any((e) => e.code == 'tag.unknown'), isTrue);
    expect(result.errors.first.span.line, greaterThanOrEqualTo(1));
  });

  test('unknown prop produces analysis error with span', () {
    const src = '<Text value={title} wrong={title}></Text>';
    final parsed = parser.parseFile(src, path: 'a.fsx');

    final analyzer = buildAnalyzer();
    final result = analyzer.analyze(parsed.ast!);

    expect(result.errors.any((e) => e.code == 'prop.unknown'), isTrue);
  });

  test('missing required prop produces analysis error with span', () {
    const src = '<Text></Text>';
    final parsed = parser.parseFile(src, path: 'a.fsx');

    final analyzer = buildAnalyzer();
    final result = analyzer.analyze(parsed.ast!);

    expect(result.errors.any((e) => e.code == 'prop.required.missing'), isTrue);
  });

  test('disallowed children produces analysis error', () {
    const src = '<Text value="hello"><Column></Column></Text>';
    final parsed = parser.parseFile(src, path: 'a.fsx');

    final analyzer = buildAnalyzer();
    final result = analyzer.analyze(parsed.ast!);

    expect(result.errors.any((e) => e.code == 'children.disallowed'), isTrue);
  });

  test('unknown expression symbol produces analysis error', () {
    const src = '<Text value={missingSymbol}></Text>';
    final parsed = parser.parseFile(src, path: 'a.fsx');

    final analyzer = buildAnalyzer();
    final result = analyzer.analyze(parsed.ast!);

    expect(
      result.errors.any((e) => e.code == 'expression.symbol.unknown'),
      isTrue,
    );
  });

  test('@props declarations are available as expression symbols', () {
    const src = '@props { final String title; }'
        '<Column><Text value={title}></Text></Column>';
    final parsed = parser.parseFile(src, path: 'a.fsx');

    final analyzer = buildAnalyzer();
    final result = analyzer.analyze(parsed.ast!);

    expect(
      result.errors.any((e) => e.code == 'expression.symbol.unknown'),
      isFalse,
    );
  });

  test('@lifecycle requires @component(stateful: true)', () {
    const src =
        '@lifecycle { @override void initState() { super.initState(); } }'
        '<Column></Column>';
    final parsed = parser.parseFile(src, path: 'a.fsx');

    final analyzer = buildAnalyzer();
    final result = analyzer.analyze(parsed.ast!);

    expect(
      result.errors.any((e) => e.code == 'lifecycle.requires_stateful'),
      isTrue,
    );
  });

  test('empty registry still validates expression symbols', () {
    const src = '<Unknown value={missing}></Unknown>';
    final parsed = parser.parseFile(src, path: 'a.fsx');

    final analyzer = FsxAnalyzer(
      registry: ComponentRegistry(),
      allowUnknownExpressionSymbols: false,
    );
    final result = analyzer.analyze(parsed.ast!);

    expect(result.errors.any((e) => e.code == 'tag.unknown'), isFalse);
    expect(
      result.errors.any((e) => e.code == 'expression.symbol.unknown'),
      isTrue,
    );
  });

  test('fsx:for introduces alias symbol for child expressions', () {
    const src = '<Column><fsx:for each={items} as="item">'
        '<Text value={item.name}></Text>'
        '</fsx:for></Column>';
    final parsed = parser.parseFile(src, path: 'a.fsx');

    final analyzer = buildAnalyzer();
    final result = analyzer.analyze(parsed.ast!);

    expect(
      result.errors.any((e) => e.code == 'expression.symbol.unknown'),
      isFalse,
    );
  });

  test('fsx:for missing each reports directive error', () {
    const src =
        '<Column><fsx:for as="item"><Text value={item}></Text></fsx:for></Column>';
    final parsed = parser.parseFile(src, path: 'a.fsx');

    final analyzer = buildAnalyzer();
    final result = analyzer.analyze(parsed.ast!);

    expect(
      result.errors.any((e) => e.code == 'directive.for.each.missing'),
      isTrue,
    );
  });
}
