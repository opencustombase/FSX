import 'prop_spec.dart';

class ComponentSpec {
  final String name;
  final Map<String, PropSpec> props;
  final bool allowsChildren;

  const ComponentSpec({
    required this.name,
    required this.props,
    required this.allowsChildren,
  });
}
