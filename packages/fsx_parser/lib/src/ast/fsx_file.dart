import 'fsx_element.dart';
import 'fsx_code_block.dart';
import 'fsx_component_directive.dart';
import 'fsx_import_directive.dart';
import 'fsx_lifecycle_block.dart';
import 'fsx_node.dart';
import 'fsx_props_block.dart';
import '../source_span.dart';

class FsxFile extends FsxNode {
  final List<FsxImportDirective> imports;
  final FsxComponentDirective? component;
  final FsxPropsBlock? propsBlock;
  final FsxCodeBlock? codeBlock;
  final FsxLifecycleBlock? lifecycleBlock;
  final FsxElement root;

  const FsxFile({
    required SourceSpan span,
    required this.imports,
    required this.component,
    required this.propsBlock,
    required this.codeBlock,
    required this.lifecycleBlock,
    required this.root,
  }) : super(span);
}
