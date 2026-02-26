import '../source_span.dart';

abstract class FsxNode {
  final SourceSpan span;

  const FsxNode(this.span);
}
