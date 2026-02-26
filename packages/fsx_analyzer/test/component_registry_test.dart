import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:test/test.dart';

void main() {
  test('resolveTag finds built-in component', () {
    final registry = ComponentRegistry(
      builtIns: {
        'Text': const ComponentSpec(
          name: 'Text',
          props: {},
          allowsChildren: true,
        ),
      },
    );

    final spec = registry.resolveTag('Text');
    expect(spec, isNotNull);
    expect(spec!.name, 'Text');
  });

  test('resolveTag finds imported component', () {
    final registry = ComponentRegistry(
      imported: {
        'PrimaryButton': const ComponentSpec(
          name: 'PrimaryButton',
          props: {},
          allowsChildren: true,
        ),
      },
    );

    final spec = registry.resolveTag('PrimaryButton');
    expect(spec, isNotNull);
    expect(spec!.name, 'PrimaryButton');
  });

  test('resolveTag returns null for unknown tag', () {
    final registry = ComponentRegistry();

    expect(registry.resolveTag('Nope'), isNull);
  });
}
