import 'package:fsx_parser/fsx_parser.dart';
import 'package:test/test.dart';

void main() {
  final parser = FsxParser();

  test('parse valid minimal template', () {
    final result = parser.parseFile('<Text>Hello</Text>', path: 'a.fsx');

    expect(result.hasErrors, isFalse);
    expect(result.ast, isNotNull);
    expect(result.ast!.root.tagName, 'Text');
  });

  test('parse mixed text and interpolation template', () {
    final result = parser.parseFile('<Text>Hello {name}</Text>', path: 'a.fsx');

    expect(result.hasErrors, isFalse);
    expect(result.ast!.root.children.length, 2);
    expect(result.ast!.root.children[0], isA<FsxText>());
    expect(result.ast!.root.children[1], isA<FsxInterpolation>());
  });

  test('parse deeply nested template', () {
    const src = '<A><B><C><D>ok</D></C></B></A>';
    final result = parser.parseFile(src, path: 'a.fsx');

    expect(result.hasErrors, isFalse);
    expect(result.ast!.root.tagName, 'A');
  });

  test('parse generic tag with type arguments', () {
    const src = '<ComboBox<String> selectedItem={choice}></ComboBox>';
    final result = parser.parseFile(src, path: 'a.fsx');

    expect(result.hasErrors, isFalse);
    expect(result.ast!.root.tagName, 'ComboBox');
    expect(result.ast!.root.typeArguments, '<String>');
  });

  test('parse template with imports', () {
    const src = "@import 'package:app/widgets.dart' as w show PrimaryButton;"
        '@component(stateful: true)'
        '@props { final String title; final int? count; }'
        '@code { final String title = "Welcome"; }'
        '@lifecycle { @override void initState() { super.initState(); } }'
        '<Column><w:PrimaryButton /></Column>';
    final result = parser.parseFile(src, path: 'a.fsx');

    expect(result.hasErrors, isFalse);
    expect(result.ast!.imports.length, 1);
    expect(result.ast!.component?.stateful, isTrue);
    expect(result.ast!.propsBlock, isNotNull);
    expect(result.ast!.codeBlock, isNotNull);
    expect(result.ast!.lifecycleBlock, isNotNull);
    expect(result.ast!.codeBlock!.dartCode, contains('title'));
    expect(result.ast!.imports.single.alias, 'w');
    expect(result.ast!.imports.single.showSymbols, ['PrimaryButton']);
  });

  test('parse malformed tag returns parse error with span', () {
    final result = parser.parseFile('<></>', path: 'a.fsx');

    expect(result.hasErrors, isTrue);
    expect(result.errors.first.span.line, greaterThanOrEqualTo(1));
    expect(result.errors.first.span.column, greaterThanOrEqualTo(1));
  });

  test('parse mismatched close tag returns parse error with span', () {
    final result = parser.parseFile('<Text></Row>', path: 'a.fsx');

    expect(result.hasErrors, isTrue);
    expect(
      result.errors.any((e) => e.code == 'element.mismatched_close'),
      isTrue,
    );
  });

  test('parse unbalanced interpolation returns parse error with span', () {
    final result = parser.parseFile('<Text>{name</Text>', path: 'a.fsx');

    expect(result.hasErrors, isTrue);
    expect(
      result.errors.any((e) => e.code == 'interpolation.unbalanced'),
      isTrue,
    );
  });

  test('parse escaped quote inside attribute literal', () {
    final result = parser.parseFile(
      r"<Text value='He said \'hi\''></Text>",
      path: 'a.fsx',
    );

    expect(result.hasErrors, isFalse);
    expect(result.ast?.root.attributes.first.name, 'value');
  });

  test('parse unterminated quoted attribute returns explicit error', () {
    final result =
        parser.parseFile("<Text value='broken></Text>", path: 'a.fsx');

    expect(result.hasErrors, isTrue);
    expect(
      result.errors.any((e) => e.code == 'attribute.string.unterminated'),
      isTrue,
    );
  });
}
