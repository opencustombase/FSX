import 'package:fsx_parser/fsx_parser.dart';
import 'package:test/test.dart';

void main() {
  test('SourceSpan stores constructor values', () {
    const span = SourceSpan(
      startOffset: 1,
      endOffset: 4,
      line: 2,
      column: 3,
    );

    expect(span.startOffset, 1);
    expect(span.endOffset, 4);
    expect(span.line, 2);
    expect(span.column, 3);
  });

  test('Token stores constructor values', () {
    const span = SourceSpan(
      startOffset: 0,
      endOffset: 1,
      line: 1,
      column: 1,
    );
    const token = Token(type: TokenType.identifier, lexeme: 'Text', span: span);

    expect(token.type, TokenType.identifier);
    expect(token.lexeme, 'Text');
    expect(token.span, same(span));
  });
}
