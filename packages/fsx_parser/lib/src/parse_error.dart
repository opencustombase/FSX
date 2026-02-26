import 'source_span.dart';

class ParseError {
  final String code;
  final String message;
  final SourceSpan span;

  const ParseError({
    required this.code,
    required this.message,
    required this.span,
  });
}
