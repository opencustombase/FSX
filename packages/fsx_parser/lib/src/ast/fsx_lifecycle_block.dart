import '../source_span.dart';
import 'fsx_node.dart';

class FsxLifecycleBlock extends FsxNode {
  final String dartCode;

  const FsxLifecycleBlock({
    required SourceSpan span,
    required this.dartCode,
  }) : super(span);
}
