import 'component_spec.dart';

class ComponentRegistry {
  final Map<String, ComponentSpec> builtIns;
  final Map<String, ComponentSpec> imported;

  ComponentRegistry({
    Map<String, ComponentSpec>? builtIns,
    Map<String, ComponentSpec>? imported,
  })  : builtIns = builtIns ?? <String, ComponentSpec>{},
        imported = imported ?? <String, ComponentSpec>{};

  bool get isEmpty => builtIns.isEmpty && imported.isEmpty;

  ComponentSpec? resolveTag(String tagName) {
    return imported[tagName] ?? builtIns[tagName];
  }
}
