import 'symbol.dart';

class SymbolTable {
  final Map<String, Symbol> localSymbols;

  SymbolTable({Map<String, Symbol>? localSymbols})
      : localSymbols = localSymbols ?? <String, Symbol>{};

  void define(Symbol symbol) {
    localSymbols[symbol.name] = symbol;
  }

  Symbol? lookup(String name) {
    return localSymbols[name];
  }
}
