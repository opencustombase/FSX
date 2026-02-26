import 'package:fsx_parser/fsx_parser.dart';

import 'analysis_error.dart';
import 'symbol_table.dart';

class AnalysisResult {
  final FsxFile ast;
  final SymbolTable symbols;
  final List<AnalysisError> errors;

  const AnalysisResult({
    required this.ast,
    required this.symbols,
    required this.errors,
  });

  bool get hasErrors => errors.isNotEmpty;
}
