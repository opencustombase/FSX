import 'fsx_node.dart';
import '../source_span.dart';

class FsxText extends FsxNode {
  final String text;

  const FsxText({
    required SourceSpan span,
    required this.text,
  }) : super(span);
}
