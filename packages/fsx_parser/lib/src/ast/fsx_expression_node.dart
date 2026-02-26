import 'fsx_node.dart';
import '../source_span.dart';

class FsxExpressionNode extends FsxNode {
  final String expression;

  const FsxExpressionNode({
    required SourceSpan span,
    required this.expression,
  }) : super(span);
}
