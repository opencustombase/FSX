import 'fsx_node.dart';
import '../source_span.dart';

class FsxImportDirective extends FsxNode {
  final String packageUri;
  final String? alias;
  final List<String> showSymbols;

  const FsxImportDirective({
    required SourceSpan span,
    required this.packageUri,
    required this.alias,
    required this.showSymbols,
  }) : super(span);
}
