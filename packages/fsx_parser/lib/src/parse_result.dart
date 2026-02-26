import 'ast/fsx_file.dart';
import 'parse_error.dart';

class ParseResult {
  final FsxFile? ast;
  final List<ParseError> errors;

  const ParseResult({
    required this.ast,
    required this.errors,
  });

  bool get hasErrors => errors.isNotEmpty;
}
