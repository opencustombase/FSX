import 'package:fsx_parser/fsx_parser.dart';
import 'package:test/test.dart';

void main() {
  test('lex simple single element', () {
    final lexer = Lexer(source: '<Text>Hello</Text>', filePath: 'a.fsx');
    final tokens = lexer.scanTokens();

    expect(tokens.where((t) => t.type == TokenType.tagOpen).length,
        greaterThan(0));
    expect(tokens.last.type, TokenType.eof);
  });

  test('lex nested elements', () {
    final lexer = Lexer(
      source: '<Column><Text>Hi</Text></Column>',
      filePath: 'a.fsx',
    );
    final tokens = lexer.scanTokens();

    expect(tokens.where((t) => t.lexeme == 'Column').length, 2);
    expect(tokens.where((t) => t.lexeme == 'Text').length, 2);
  });

  test('lex text and interpolation', () {
    final lexer = Lexer(source: '<Text>{title}</Text>', filePath: 'a.fsx');
    final tokens = lexer.scanTokens();

    expect(tokens.any((t) => t.type == TokenType.braceOpen), isTrue);
    expect(tokens.any((t) => t.type == TokenType.braceClose), isTrue);
  });

  test('lex self-closing element', () {
    final lexer = Lexer(source: '<Spacer />', filePath: 'a.fsx');
    final tokens = lexer.scanTokens();

    expect(tokens.any((t) => t.type == TokenType.slash), isTrue);
    expect(tokens.last.type, TokenType.eof);
  });

  test('lex malformed input returns recoverable token stream', () {
    final lexer = Lexer(source: '<Text', filePath: 'a.fsx');
    final tokens = lexer.scanTokens();

    expect(tokens, isNotEmpty);
    expect(tokens.last.type, TokenType.eof);
  });
}
