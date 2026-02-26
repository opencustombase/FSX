import 'symbol_kind.dart';

class Symbol {
  final String name;
  final SymbolKind kind;
  final String? dartType;

  const Symbol({
    required this.name,
    required this.kind,
    required this.dartType,
  });
}
