import 'package:fsx_parser/fsx_parser.dart';
import 'package:test/test.dart';

void main() {
  test('AST classes construct and expose fields', () {
    const span = SourceSpan(
      startOffset: 0,
      endOffset: 10,
      line: 1,
      column: 1,
    );

    const import = FsxImportDirective(
      span: span,
      packageUri: 'package:app/widgets.dart',
      alias: 'w',
      showSymbols: ['PrimaryButton'],
    );
    const component = FsxComponentDirective(span: span, stateful: true);
    const propsBlock = FsxPropsBlock(
      span: span,
      dartCode: 'final String title;',
    );

    const attr = FsxAttribute(
      span: span,
      name: 'title',
      value: FsxLiteralValue('Hello'),
    );

    const text = FsxText(span: span, text: 'Hi');
    const interp = FsxInterpolation(span: span, expression: 'title');
    const exprNode = FsxExpressionNode(
      span: span,
      expression: 'items.map((x) => x)',
    );

    const root = FsxElement(
      span: span,
      tagName: 'Column',
      attributes: [attr],
      children: [text, interp, exprNode],
    );

    const codeBlock = FsxCodeBlock(span: span, dartCode: 'final String title;');
    const lifecycleBlock = FsxLifecycleBlock(
      span: span,
      dartCode: '@override void initState() { super.initState(); }',
    );
    const file = FsxFile(
      span: span,
      imports: [import],
      component: component,
      propsBlock: propsBlock,
      codeBlock: codeBlock,
      lifecycleBlock: lifecycleBlock,
      root: root,
    );

    expect(file.imports.single.packageUri, 'package:app/widgets.dart');
    expect(file.component?.stateful, isTrue);
    expect(file.propsBlock?.dartCode, contains('title'));
    expect(file.codeBlock?.dartCode, contains('title'));
    expect(file.lifecycleBlock?.dartCode, contains('initState'));
    expect(file.root.tagName, 'Column');
    expect(file.root.typeArguments, isNull);
    expect(file.root.attributes.single.name, 'title');
    expect((file.root.children[0] as FsxText).text, 'Hi');
    expect((file.root.children[1] as FsxInterpolation).expression, 'title');
    expect(
      (file.root.children[2] as FsxExpressionNode).expression,
      'items.map((x) => x)',
    );
  });
}
