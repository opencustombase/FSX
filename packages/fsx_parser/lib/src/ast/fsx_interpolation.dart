import 'fsx_node.dart';
import '../source_span.dart';

class FsxInterpolation extends FsxNode {
  final String expression;

  const FsxInterpolation({
    required SourceSpan span,
    required this.expression,
  }) : super(span);
}
