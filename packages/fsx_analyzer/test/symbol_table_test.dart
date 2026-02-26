import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:test/test.dart';

void main() {
  test('symbol define and lookup success', () {
    final table = SymbolTable();
    const symbol = Symbol(
      name: 'user',
      kind: SymbolKind.variable,
      dartType: 'User',
    );

    table.define(symbol);

    final found = table.lookup('user');
    expect(found, isNotNull);
    expect(found!.name, 'user');
    expect(found.kind, SymbolKind.variable);
  });

  test('lookup missing symbol returns null', () {
    final table = SymbolTable();

    expect(table.lookup('missing'), isNull);
  });
}
