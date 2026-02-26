import '../source_span.dart';
import 'fsx_node.dart';

class FsxPropsBlock extends FsxNode {
  final String dartCode;

  const FsxPropsBlock({
    required SourceSpan span,
    required this.dartCode,
  }) : super(span);
}
