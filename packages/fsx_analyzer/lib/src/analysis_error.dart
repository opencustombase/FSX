import 'package:fsx_parser/fsx_parser.dart';

class AnalysisError {
  final String code;
  final String message;
  final SourceSpan span;

  const AnalysisError({
    required this.code,
    required this.message,
    required this.span,
  });
}
