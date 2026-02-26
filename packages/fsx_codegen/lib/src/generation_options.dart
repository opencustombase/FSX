import 'plugin.dart';

class GenerationOptions {
  final String className;
  final bool stateful;
  final Map<String, String> singleChildSlots;
  final Set<String> multiChildTags;
  final Map<String, Map<String, String>> namedSlots;
  final List<FsxCodegenPlugin> plugins;

  const GenerationOptions({
    required this.className,
    required this.stateful,
    this.singleChildSlots = const <String, String>{},
    this.multiChildTags = const <String>{},
    this.namedSlots = const <String, Map<String, String>>{},
    this.plugins = const <FsxCodegenPlugin>[],
  });
}
