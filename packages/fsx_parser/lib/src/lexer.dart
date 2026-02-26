import 'source_span.dart';
import 'token.dart';
import 'token_type.dart';

class Lexer {
  final String source;
  final String filePath;

  Lexer({required this.source, required this.filePath});

  List<Token> scanTokens() {
    final tokens = <Token>[];
    var i = 0;
    var line = 1;
    var column = 1;

    SourceSpan spanFor(int start, int end, int startLine, int startColumn) {
      return SourceSpan(
        startOffset: start,
        endOffset: end,
        line: startLine,
        column: startColumn,
      );
    }

    bool isIdentChar(String c) {
      final code = c.codeUnitAt(0);
      return (code >= 65 && code <= 90) ||
          (code >= 97 && code <= 122) ||
          (code >= 48 && code <= 57) ||
          c == '_' ||
          c == ':' ||
          c == '-';
    }

    while (i < source.length) {
      final ch = source[i];
      final start = i;
      final startLine = line;
      final startColumn = column;

      if (ch == '\n') {
        i++;
        line++;
        column = 1;
        continue;
      }

      if (ch.trim().isEmpty) {
        i++;
        column++;
        continue;
      }

      if (ch == '<') {
        tokens.add(Token(
          type: TokenType.tagOpen,
          lexeme: ch,
          span: spanFor(start, i + 1, startLine, startColumn),
        ));
        i++;
        column++;
        continue;
      }

      if (ch == '>') {
        tokens.add(Token(
          type: TokenType.tagClose,
          lexeme: ch,
          span: spanFor(start, i + 1, startLine, startColumn),
        ));
        i++;
        column++;
        continue;
      }

      if (ch == '/') {
        tokens.add(Token(
          type: TokenType.slash,
          lexeme: ch,
          span: spanFor(start, i + 1, startLine, startColumn),
        ));
        i++;
        column++;
        continue;
      }

      if (ch == '{') {
        tokens.add(Token(
          type: TokenType.braceOpen,
          lexeme: ch,
          span: spanFor(start, i + 1, startLine, startColumn),
        ));
        i++;
        column++;
        continue;
      }

      if (ch == '}') {
        tokens.add(Token(
          type: TokenType.braceClose,
          lexeme: ch,
          span: spanFor(start, i + 1, startLine, startColumn),
        ));
        i++;
        column++;
        continue;
      }

      if (ch == '=') {
        tokens.add(Token(
          type: TokenType.equals,
          lexeme: ch,
          span: spanFor(start, i + 1, startLine, startColumn),
        ));
        i++;
        column++;
        continue;
      }

      if (ch == '"' || ch == "'") {
        final quote = ch;
        i++;
        column++;
        final sb = StringBuffer();
        while (i < source.length && source[i] != quote) {
          if (source[i] == '\n') {
            line++;
            column = 1;
          } else {
            column++;
          }
          sb.write(source[i]);
          i++;
        }
        if (i < source.length) {
          i++;
          column++;
        }
        tokens.add(Token(
          type: TokenType.string,
          lexeme: sb.toString(),
          span: spanFor(start, i, startLine, startColumn),
        ));
        continue;
      }

      if (isIdentChar(ch)) {
        final sb = StringBuffer();
        while (i < source.length && isIdentChar(source[i])) {
          sb.write(source[i]);
          i++;
          column++;
        }
        tokens.add(Token(
          type: TokenType.identifier,
          lexeme: sb.toString(),
          span: spanFor(start, i, startLine, startColumn),
        ));
        continue;
      }

      final sb = StringBuffer();
      while (i < source.length) {
        final c = source[i];
        if (c == '<' || c == '{' || c == '}' || c == '>' || c == '\n') {
          break;
        }
        sb.write(c);
        i++;
        column++;
      }
      if (sb.isNotEmpty) {
        tokens.add(Token(
          type: TokenType.text,
          lexeme: sb.toString(),
          span: spanFor(start, i, startLine, startColumn),
        ));
      } else {
        tokens.add(Token(
          type: TokenType.symbol,
          lexeme: ch,
          span: spanFor(start, i + 1, startLine, startColumn),
        ));
        i++;
        column++;
      }
    }

    tokens.add(Token(
      type: TokenType.eof,
      lexeme: '',
      span: SourceSpan(
        startOffset: source.length,
        endOffset: source.length,
        line: line,
        column: column,
      ),
    ));

    return tokens;
  }
}
