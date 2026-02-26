import 'package:fsx_builder/src/build_yaml_migrator.dart';
import 'package:test/test.dart';

void main() {
  test('adds missing options defaults', () {
    final input = '''
targets:
  \$default:
    builders:
      fsx_builder|fsxBuilder:
        enabled: true
''';

    final result = migrateBuildYaml(input);

    expect(result.changed, isTrue);
    expect(result.output, contains('options:'));
    expect(result.output, contains('strict_mode: true'));
    expect(
        result.output, contains('auto_component_registry_from_imports: true'));
  });

  test('maps permissive_mode to strict_mode and removes deprecated key', () {
    final input = '''
targets:
  \$default:
    builders:
      fsx_builder|fsxBuilder:
        options:
          permissive_mode: true
''';

    final result = migrateBuildYaml(input);

    expect(result.changed, isTrue);
    expect(result.output, isNot(contains('permissive_mode: true')));
    expect(result.output, contains('strict_mode: false'));
    expect(
        result.output, contains('auto_component_registry_from_imports: true'));
  });

  test('no changes when config already migrated', () {
    final input = '''
targets:
  \$default:
    builders:
      fsx_builder|fsxBuilder:
        options:
          strict_mode: true
          auto_component_registry_from_imports: true
''';

    final result = migrateBuildYaml(input);

    expect(result.changed, isFalse);
  });
}
