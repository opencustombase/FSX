import 'source_span.dart';
import 'token_type.dart';

class Token {
  final TokenType type;
  final String lexeme;
  final SourceSpan span;

  const Token({
    required this.type,
    required this.lexeme,
    required this.span,
  });
}
