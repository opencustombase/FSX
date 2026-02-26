class SourceSpan {
  final int startOffset;
  final int endOffset;
  final int line;
  final int column;

  const SourceSpan({
    required this.startOffset,
    required this.endOffset,
    required this.line,
    required this.column,
  });
}
