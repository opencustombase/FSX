import '../source_span.dart';
import 'fsx_node.dart';

class FsxCodeBlock extends FsxNode {
  final String dartCode;

  const FsxCodeBlock({
    required SourceSpan span,
    required this.dartCode,
  }) : super(span);
}
