import 'package:fsx_parser/fsx_parser.dart';

/// Extension point for custom FSX codegen behavior.
///
/// Return `null` to fall back to built-in generation for the element.
abstract class FsxCodegenPlugin {
  const FsxCodegenPlugin();

  String? emitElement(
    FsxElement element,
    FsxCodegenPluginContext context,
  );
}

/// Helper API exposed to plugins to reuse built-in emit behavior.
abstract class FsxCodegenPluginContext {
  const FsxCodegenPluginContext();

  String emitElement(FsxElement element);

  String emitChildren(List<FsxNode> children);

  String emitValue(FsxValue value);

  String singleChildSlotFor(String tagName);
}
