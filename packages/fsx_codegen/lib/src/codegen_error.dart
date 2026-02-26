import 'package:fsx_parser/fsx_parser.dart';

class CodegenError {
  final String code;
  final String message;
  final SourceSpan? span;

  const CodegenError({
    required this.code,
    required this.message,
    required this.span,
  });
}
