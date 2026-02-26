import 'package:fsx_parser/fsx_parser.dart';
import 'package:test/test.dart';

String snapshotNode(FsxNode node) {
  if (node is FsxElement) {
    final tag = '${node.tagName}${node.typeArguments ?? ''}';
    final attrs = node.attributes
        .map((a) =>
            '${a.name}:${a.value is FsxLiteralValue ? (a.value as FsxLiteralValue).value : '{${(a.value as FsxExpressionValue).expression}}'}')
        .join(',');
    final children = node.children.map(snapshotNode).join(',');
    return 'E($tag|$attrs|[$children])';
  }
  if (node is FsxText) {
    return 'T(${node.text.trim()})';
  }
  if (node is FsxInterpolation) {
    return 'I(${node.expression})';
  }
  if (node is FsxExpressionNode) {
    return 'X(${node.expression})';
  }
  return 'N';
}

void main() {
  test('AST snapshot fixture for mixed template', () {
    const src = '<Column title="x"><Text>{name}</Text><Spacer /></Column>';
    final parser = FsxParser();
    final result = parser.parseFile(src, path: 'snapshot.fsx');

    expect(result.hasErrors, isFalse);
    final snapshot = snapshotNode(result.ast!.root);
    expect(snapshot, 'E(Column|title:x|[E(Text||[I(name)]),E(Spacer||[])])');
  });
}
