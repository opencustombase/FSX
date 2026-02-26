import '../source_span.dart';
import 'fsx_node.dart';

class FsxComponentDirective extends FsxNode {
  final bool stateful;

  const FsxComponentDirective({
    required SourceSpan span,
    required this.stateful,
  }) : super(span);
}
