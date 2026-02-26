import 'ast/fsx_attribute.dart';
import 'ast/fsx_code_block.dart';
import 'ast/fsx_component_directive.dart';
import 'ast/fsx_element.dart';
import 'ast/fsx_expression_node.dart';
import 'ast/fsx_file.dart';
import 'ast/fsx_import_directive.dart';
import 'ast/fsx_interpolation.dart';
import 'ast/fsx_lifecycle_block.dart';
import 'ast/fsx_node.dart';
import 'ast/fsx_props_block.dart';
import 'ast/fsx_text.dart';
import 'ast/fsx_value.dart';
import 'parse_error.dart';
import 'parse_result.dart';
import 'source_span.dart';

class FsxParser {
  ParseResult parseFile(String source, {required String path}) {
    final state = _ParserState(source);
    final imports = <FsxImportDirective>[];
    final errors = <ParseError>[];
    FsxComponentDirective? component;
    FsxPropsBlock? propsBlock;
    FsxCodeBlock? codeBlock;
    FsxLifecycleBlock? lifecycleBlock;

    state.skipWhitespace();
    while (true) {
      state.skipWhitespace();
      if (state.startsWith('@import')) {
        final directive = _parseImport(state, errors);
        if (directive != null) {
          imports.add(directive);
        }
        continue;
      }
      if (state.startsWith('@component')) {
        component = _parseComponentDirective(state, errors);
        continue;
      }
      if (state.startsWith('@props')) {
        propsBlock = _parsePropsBlock(state, errors);
        continue;
      }
      if (state.startsWith('@code')) {
        codeBlock = _parseCodeBlock(state, errors);
        continue;
      }
      if (state.startsWith('@lifecycle')) {
        lifecycleBlock = _parseLifecycleBlock(state, errors);
        continue;
      }
      break;
    }

    final root = _parseElement(state, errors);
    state.skipWhitespace();

    if (root == null) {
      return ParseResult(ast: null, errors: errors);
    }

    if (!state.isAtEnd) {
      errors.add(_error(
        code: 'unexpected.trailing_content',
        message: 'Unexpected trailing content after root element.',
        span: state.currentSpan(),
      ));
    }

    final ast = FsxFile(
      span: SourceSpan(
        startOffset: 0,
        endOffset: source.length,
        line: 1,
        column: 1,
      ),
      imports: imports,
      component: component,
      propsBlock: propsBlock,
      codeBlock: codeBlock,
      lifecycleBlock: lifecycleBlock,
      root: root,
    );

    return ParseResult(ast: ast, errors: errors);
  }

  FsxCodeBlock? _parseCodeBlock(_ParserState state, List<ParseError> errors) {
    final start = state.mark();
    state.consumeLiteral('@code');
    state.skipWhitespace();

    final body = state.readBracedBlock();
    if (body == null) {
      errors.add(_error(
        code: 'code_block.unbalanced',
        message: 'Unbalanced braces in @code block.',
        span: state.currentSpan(),
      ));
      return null;
    }

    return FsxCodeBlock(span: state.spanFrom(start), dartCode: body.trim());
  }

  FsxPropsBlock? _parsePropsBlock(_ParserState state, List<ParseError> errors) {
    final start = state.mark();
    state.consumeLiteral('@props');
    state.skipWhitespace();

    final body = state.readBracedBlock();
    if (body == null) {
      errors.add(_error(
        code: 'props_block.unbalanced',
        message: 'Unbalanced braces in @props block.',
        span: state.currentSpan(),
      ));
      return null;
    }
    return FsxPropsBlock(span: state.spanFrom(start), dartCode: body.trim());
  }

  FsxLifecycleBlock? _parseLifecycleBlock(
    _ParserState state,
    List<ParseError> errors,
  ) {
    final start = state.mark();
    state.consumeLiteral('@lifecycle');
    state.skipWhitespace();

    final body = state.readBracedBlock();
    if (body == null) {
      errors.add(_error(
        code: 'lifecycle_block.unbalanced',
        message: 'Unbalanced braces in @lifecycle block.',
        span: state.currentSpan(),
      ));
      return null;
    }
    return FsxLifecycleBlock(
      span: state.spanFrom(start),
      dartCode: body.trim(),
    );
  }

  FsxComponentDirective? _parseComponentDirective(
    _ParserState state,
    List<ParseError> errors,
  ) {
    final start = state.mark();
    state.consumeLiteral('@component');
    state.skipWhitespace();
    final body = state.readParenthesizedBody();
    if (body == null) {
      errors.add(_error(
        code: 'component.invalid',
        message: 'Component directive requires parenthesized options.',
        span: state.currentSpan(),
      ));
      return null;
    }

    final statefulMatch =
        RegExp(r'stateful\s*:\s*(true|false)').firstMatch(body);
    if (statefulMatch == null) {
      errors.add(_error(
        code: 'component.stateful.missing',
        message: 'Component directive must declare stateful: true|false.',
        span: state.spanFrom(start),
      ));
      return null;
    }

    final stateful = statefulMatch.group(1) == 'true';
    return FsxComponentDirective(
      span: state.spanFrom(start),
      stateful: stateful,
    );
  }

  FsxImportDirective? _parseImport(
      _ParserState state, List<ParseError> errors) {
    final start = state.mark();
    state.consumeLiteral('@import');
    state.skipWhitespace();

    final packageUri = state.readQuotedString();
    if (packageUri == null) {
      if (state.lastQuotedStringUnterminated) {
        errors.add(_error(
          code: 'import.string.unterminated',
          message: 'Import directive has an unterminated quoted URI.',
          span: state.currentSpan(),
        ));
        state.skipToLineEnd();
        return null;
      }
      errors.add(_error(
        code: 'import.invalid',
        message: 'Import directive requires a quoted package URI.',
        span: state.currentSpan(),
      ));
      state.skipToLineEnd();
      return null;
    }

    String? alias;
    var showSymbols = <String>[];

    state.skipWhitespace();
    if (state.startsWith('as ')) {
      state.consumeLiteral('as');
      state.skipWhitespace();
      alias = state.readIdentifier();
      if (alias == null) {
        errors.add(_error(
          code: 'import.alias.invalid',
          message: 'Import alias is invalid.',
          span: state.currentSpan(),
        ));
      }
      state.skipWhitespace();
    }

    if (state.startsWith('show ')) {
      state.consumeLiteral('show');
      state.skipWhitespace();
      showSymbols = state.readCsvIdentifiers();
      state.skipWhitespace();
    }

    if (state.peek() == ';') {
      state.advance();
    }
    state.skipWhitespace();

    return FsxImportDirective(
      span: state.spanFrom(start),
      packageUri: packageUri,
      alias: alias,
      showSymbols: showSymbols,
    );
  }

  FsxElement? _parseElement(_ParserState state, List<ParseError> errors) {
    state.skipWhitespace();
    if (!state.consumeIf('<')) {
      errors.add(_error(
        code: 'element.expected',
        message: 'Expected root element.',
        span: state.currentSpan(),
      ));
      return null;
    }

    final start = state.markAtOffset(state.offset - 1);
    if (state.consumeIf('/')) {
      errors.add(_error(
        code: 'element.unexpected_closing',
        message: 'Unexpected closing tag.',
        span: state.currentSpan(),
      ));
      return null;
    }

    final tagName = state.readIdentifier();
    if (tagName == null) {
      errors.add(_error(
        code: 'element.tag.invalid',
        message: 'Tag name is required.',
        span: state.currentSpan(),
      ));
      return null;
    }
    final typeArguments = _readTypeArgumentsIfPresent(state, errors);

    final attributes = <FsxAttribute>[];
    while (true) {
      state.skipWhitespace();
      if (state.startsWith('/>') || state.peek() == '>') {
        break;
      }
      final attribute = _parseAttribute(state, errors);
      if (attribute != null) {
        attributes.add(attribute);
      } else {
        state.skipUntilAny(['>', '/', '\n']);
        break;
      }
    }

    if (state.consumeLiteralIf('/>')) {
      return FsxElement(
        span: state.spanFrom(start),
        tagName: tagName,
        typeArguments: typeArguments,
        attributes: attributes,
        children: const [],
      );
    }

    if (!state.consumeIf('>')) {
      errors.add(_error(
        code: 'element.open.invalid',
        message: 'Expected ">" to close opening tag.',
        span: state.currentSpan(),
      ));
      return FsxElement(
        span: state.spanFrom(start),
        tagName: tagName,
        typeArguments: typeArguments,
        attributes: attributes,
        children: const [],
      );
    }

    final children = <FsxNode>[];
    while (!state.isAtEnd) {
      if (state.startsWith('</')) {
        break;
      }
      if (state.peek() == '<') {
        final child = _parseElement(state, errors);
        if (child != null) {
          children.add(child);
        }
        continue;
      }
      if (state.peek() == '{') {
        final expr = _parseInterpolation(state, errors);
        if (expr != null) {
          children.add(expr);
        }
        continue;
      }
      final text = _parseText(state);
      if (text != null && text.text.isNotEmpty) {
        children.add(text);
      }
    }

    if (!state.consumeLiteralIf('</')) {
      errors.add(_error(
        code: 'element.unclosed',
        message: 'Unclosed tag <$tagName>.',
        span: state.currentSpan(),
      ));
      return FsxElement(
        span: state.spanFrom(start),
        tagName: tagName,
        typeArguments: typeArguments,
        attributes: attributes,
        children: children,
      );
    }

    final closeName = state.readIdentifier();
    if (closeName != tagName) {
      errors.add(_error(
        code: 'element.mismatched_close',
        message: 'Expected closing tag </$tagName>.',
        span: state.currentSpan(),
      ));
    }

    state.skipWhitespace();
    if (!state.consumeIf('>')) {
      errors.add(_error(
        code: 'element.close.invalid',
        message: 'Expected ">" to close closing tag.',
        span: state.currentSpan(),
      ));
    }

    return FsxElement(
      span: state.spanFrom(start),
      tagName: tagName,
      typeArguments: typeArguments,
      attributes: attributes,
      children: children,
    );
  }

  String? _readTypeArgumentsIfPresent(
    _ParserState state,
    List<ParseError> errors,
  ) {
    state.skipWhitespace();
    if (state.peek() != '<') {
      return null;
    }
    final sb = StringBuffer();
    var depth = 0;
    while (!state.isAtEnd) {
      final c = state.peek()!;
      if (c == '<') {
        depth++;
        sb.write(c);
        state.advance();
        continue;
      }
      if (c == '>') {
        depth--;
        sb.write(c);
        state.advance();
        if (depth == 0) {
          return sb.toString();
        }
        continue;
      }
      if (c == '"' || c == "'") {
        final quote = c;
        sb.write(c);
        state.advance();
        while (!state.isAtEnd) {
          final qc = state.peek()!;
          sb.write(qc);
          state.advance();
          if (qc == quote) {
            break;
          }
        }
        continue;
      }
      sb.write(c);
      state.advance();
    }
    errors.add(_error(
      code: 'element.type_arguments.unbalanced',
      message: 'Unbalanced generic type arguments in tag name.',
      span: state.currentSpan(),
    ));
    return null;
  }

  FsxAttribute? _parseAttribute(_ParserState state, List<ParseError> errors) {
    final start = state.mark();
    final name = state.readIdentifier();
    if (name == null) {
      errors.add(_error(
        code: 'attribute.name.invalid',
        message: 'Invalid attribute name.',
        span: state.currentSpan(),
      ));
      return null;
    }

    state.skipWhitespace();
    if (!state.consumeIf('=')) {
      errors.add(_error(
        code: 'attribute.equals.missing',
        message: 'Expected "=" after attribute name.',
        span: state.currentSpan(),
      ));
      return null;
    }

    state.skipWhitespace();
    final quoteValue = state.readQuotedString();
    if (quoteValue != null) {
      return FsxAttribute(
        span: state.spanFrom(start),
        name: name,
        value: FsxLiteralValue(quoteValue),
      );
    }
    if (state.lastQuotedStringUnterminated) {
      errors.add(_error(
        code: 'attribute.string.unterminated',
        message: 'Unterminated quoted attribute value.',
        span: state.currentSpan(),
      ));
      return null;
    }

    if (state.peek() == '{') {
      final expr = state.readExpressionBody();
      if (expr == null) {
        errors.add(_error(
          code: 'attribute.expression.invalid',
          message: 'Unbalanced attribute expression braces.',
          span: state.currentSpan(),
        ));
        return null;
      }
      return FsxAttribute(
        span: state.spanFrom(start),
        name: name,
        value: FsxExpressionValue(expr),
      );
    }

    errors.add(_error(
      code: 'attribute.value.invalid',
      message: 'Attribute value must be quoted text or {expression}.',
      span: state.currentSpan(),
    ));
    return null;
  }

  FsxNode? _parseInterpolation(_ParserState state, List<ParseError> errors) {
    final start = state.mark();
    final expr = state.readExpressionBody();
    if (expr == null) {
      errors.add(_error(
        code: 'interpolation.unbalanced',
        message: 'Unbalanced interpolation braces.',
        span: state.currentSpan(),
      ));
      return null;
    }

    final trimmed = expr.trim();
    if (trimmed.startsWith('<')) {
      return FsxExpressionNode(
          span: state.spanFrom(start), expression: trimmed);
    }

    return FsxInterpolation(span: state.spanFrom(start), expression: trimmed);
  }

  FsxText? _parseText(_ParserState state) {
    final start = state.mark();
    final text = state.readUntilAny(['<', '{']);
    if (text.isEmpty) {
      return null;
    }
    return FsxText(span: state.spanFrom(start), text: text);
  }

  ParseError _error({
    required String code,
    required String message,
    required SourceSpan span,
  }) {
    return ParseError(code: code, message: message, span: span);
  }
}

class _ParserState {
  final String source;
  int offset = 0;
  int line = 1;
  int column = 1;
  bool lastQuotedStringUnterminated = false;

  _ParserState(this.source);

  bool get isAtEnd => offset >= source.length;

  int mark() => offset;

  int markAtOffset(int customOffset) => customOffset;

  String? peek() => isAtEnd ? null : source[offset];

  bool startsWith(String pattern) => source.startsWith(pattern, offset);

  void skipWhitespace() {
    while (!isAtEnd) {
      final c = source[offset];
      if (!c.trim().isEmpty) {
        break;
      }
      advance();
    }
  }

  void skipToLineEnd() {
    while (!isAtEnd && source[offset] != '\n') {
      advance();
    }
  }

  void skipUntilAny(List<String> stopChars) {
    while (!isAtEnd && !stopChars.contains(source[offset])) {
      advance();
    }
  }

  bool consumeIf(String expected) {
    if (peek() == expected) {
      advance();
      return true;
    }
    return false;
  }

  bool consumeLiteralIf(String expected) {
    if (startsWith(expected)) {
      consumeLiteral(expected);
      return true;
    }
    return false;
  }

  void consumeLiteral(String literal) {
    for (var i = 0; i < literal.length; i++) {
      advance();
    }
  }

  void advance() {
    if (isAtEnd) {
      return;
    }
    final c = source[offset];
    offset++;
    if (c == '\n') {
      line++;
      column = 1;
    } else {
      column++;
    }
  }

  String? readIdentifier() {
    if (isAtEnd) {
      return null;
    }
    final start = offset;
    while (!isAtEnd) {
      final c = source[offset];
      final code = c.codeUnitAt(0);
      final ident = (code >= 65 && code <= 90) ||
          (code >= 97 && code <= 122) ||
          (code >= 48 && code <= 57) ||
          c == '_' ||
          c == ':' ||
          c == '-';
      if (!ident) {
        break;
      }
      advance();
    }
    if (offset == start) {
      return null;
    }
    return source.substring(start, offset);
  }

  List<String> readCsvIdentifiers() {
    final values = <String>[];
    while (!isAtEnd) {
      skipWhitespace();
      final id = readIdentifier();
      if (id == null) {
        break;
      }
      values.add(id);
      skipWhitespace();
      if (peek() == ',') {
        advance();
      } else {
        break;
      }
    }
    return values;
  }

  String? readQuotedString() {
    lastQuotedStringUnterminated = false;
    if (isAtEnd) {
      return null;
    }
    final q = source[offset];
    if (q != '"' && q != "'") {
      return null;
    }
    advance();
    final sb = StringBuffer();
    var escaped = false;
    while (!isAtEnd) {
      final c = source[offset];
      advance();
      if (escaped) {
        sb.write(c);
        escaped = false;
        continue;
      }
      if (c == r'\') {
        escaped = true;
        sb.write(c);
        continue;
      }
      if (c == q) {
        return sb.toString();
      }
      sb.write(c);
    }
    lastQuotedStringUnterminated = true;
    return null;
  }

  String? readExpressionBody() {
    if (!consumeIf('{')) {
      return null;
    }
    final sb = StringBuffer();
    var depth = 1;
    while (!isAtEnd) {
      final c = source[offset];
      advance();
      if (c == '{') {
        depth++;
        sb.write(c);
        continue;
      }
      if (c == '}') {
        depth--;
        if (depth == 0) {
          return sb.toString();
        }
        sb.write(c);
        continue;
      }
      sb.write(c);
    }
    return null;
  }

  String? readBracedBlock() {
    return readExpressionBody();
  }

  String? readParenthesizedBody() {
    if (!consumeIf('(')) {
      return null;
    }
    final sb = StringBuffer();
    var depth = 1;
    while (!isAtEnd) {
      final c = source[offset];
      advance();
      if (c == '(') {
        depth++;
        sb.write(c);
        continue;
      }
      if (c == ')') {
        depth--;
        if (depth == 0) {
          return sb.toString();
        }
        sb.write(c);
        continue;
      }
      sb.write(c);
    }
    return null;
  }

  String readUntilAny(List<String> stopChars) {
    final start = offset;
    while (!isAtEnd && !stopChars.contains(source[offset])) {
      advance();
    }
    return source.substring(start, offset);
  }

  SourceSpan spanFrom(int startOffset) {
    final lc = _lineColumnFor(startOffset);
    return SourceSpan(
      startOffset: startOffset,
      endOffset: offset,
      line: lc.$1,
      column: lc.$2,
    );
  }

  SourceSpan currentSpan() {
    return SourceSpan(
      startOffset: offset,
      endOffset: offset,
      line: line,
      column: column,
    );
  }

  (int, int) _lineColumnFor(int targetOffset) {
    var l = 1;
    var c = 1;
    for (var i = 0; i < targetOffset && i < source.length; i++) {
      if (source[i] == '\n') {
        l++;
        c = 1;
      } else {
        c++;
      }
    }
    return (l, c);
  }
}
