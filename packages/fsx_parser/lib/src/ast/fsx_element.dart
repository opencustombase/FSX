import 'fsx_attribute.dart';
import 'fsx_node.dart';
import '../source_span.dart';

class FsxElement extends FsxNode {
  final String tagName;
  final String? typeArguments;
  final List<FsxAttribute> attributes;
  final List<FsxNode> children;

  const FsxElement({
    required SourceSpan span,
    required this.tagName,
    this.typeArguments,
    required this.attributes,
    required this.children,
  }) : super(span);
}
