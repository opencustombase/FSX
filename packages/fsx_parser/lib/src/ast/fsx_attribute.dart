import 'fsx_node.dart';
import 'fsx_value.dart';
import '../source_span.dart';

class FsxAttribute extends FsxNode {
  final String name;
  final FsxValue value;

  const FsxAttribute({
    required SourceSpan span,
    required this.name,
    required this.value,
  }) : super(span);
}
