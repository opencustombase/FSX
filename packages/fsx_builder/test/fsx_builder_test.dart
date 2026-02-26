import 'package:build/build.dart';
import 'package:build_test/build_test.dart';
import 'package:fsx_builder/fsx_builder.dart';
import 'package:test/test.dart';

void main() {
  test('extension mapping correctness', () {
    final builder = FsxBuilder(options: BuilderOptions(const {}));

    expect(builder.buildExtensions, const {
      'lib/src/{{path}}.fsx': [
        'lib/generated/{{path}}.g.dart',
        'lib/generated/{{path}}.fsx.map.json',
      ],
    });
  });

  test('fsx input creates g.dart output', () async {
    final builder = fsxBuilder(
      BuilderOptions({
        'strict_mode': false,
      }),
    );

    await testBuilder(
      builder,
      {'a|lib/src/login.fsx': '<Column><Text value={title}></Text></Column>'},
      outputs: {
        'a|lib/generated/login.g.dart': decodedMatches(
          allOf([contains('class Login extends'), contains('return Column(')]),
        ),
      },
    );
  });

  test('builder emits optional source map sidecar', () async {
    final builder = fsxBuilder(
      BuilderOptions({
        'strict_mode': false,
        'emit_source_map': true,
      }),
    );

    await testBuilder(
      builder,
      {'a|lib/src/login.fsx': '<Column><Text value={title}></Text></Column>'},
      outputs: {
        'a|lib/generated/login.g.dart': decodedMatches(
          contains('class Login extends'),
        ),
        'a|lib/generated/login.fsx.map.json': decodedMatches(
          allOf([
            contains('"version":1'),
            contains('"sourcePath":"lib/src/login.fsx"'),
            contains('"generatedPath":"lib/generated/login.g.dart"'),
            contains('"tagName":"Column"'),
            contains('"tagName":"Text"'),
            contains('"generatedStartLine":'),
            contains('"generatedEndColumn":'),
          ]),
        ),
      },
    );
  });

  test('invalid fsx reports build failure', () async {
    final builder = fsxBuilder(BuilderOptions(const {}));

    await expectLater(
      () => testBuilder(
        builder,
        {'a|lib/src/invalid.fsx': '<Column>'},
      ),
      throwsA(isA<Exception>()),
    );
  });

  test('entrypoint builder emits runApp import and bootstrap', () async {
    final builder = fsxEntrypointBuilder(BuilderOptions(const {}));

    await testBuilder(
      builder,
      {'a|lib/src/app/main.fsx': '<Container></Container>'},
      outputs: {
        'a|lib/main.dart': decodedMatches(
          allOf([
            contains("import 'package:flutter/widgets.dart';"),
            contains("import 'generated/app/main.g.dart';"),
            contains('runApp(Main());'),
          ]),
        ),
      },
    );
  });

  test('entrypoint builder supports configurable paths and class name',
      () async {
    final builder = fsxEntrypointBuilder(
      BuilderOptions({
        'entrypoint_input': 'lib/src/app/bootstrap.fsx',
        'entrypoint_output': 'lib/bootstrap.dart',
        'entrypoint_import': 'generated/app/bootstrap.g.dart',
        'entrypoint_class_name': 'AppRoot',
      }),
    );

    await testBuilder(
      builder,
      {'a|lib/src/app/bootstrap.fsx': '<Container></Container>'},
      outputs: {
        'a|lib/bootstrap.dart': decodedMatches(
          allOf([
            contains("import 'generated/app/bootstrap.g.dart';"),
            contains('runApp(AppRoot());'),
          ]),
        ),
      },
    );
  });

  test('builder forwards child slot config to codegen', () async {
    final builder = fsxBuilder(
      BuilderOptions({
        'single_child_slots': {'NavigationView': 'content'},
      }),
    );

    await testBuilder(
      builder,
      {
        'a|lib/src/page.fsx':
            '<NavigationView><Container></Container></NavigationView>'
      },
      outputs: {
        'a|lib/generated/page.g.dart': decodedMatches(
          contains('NavigationView(content: Container())'),
        ),
      },
    );
  });

  test('builder forwards multi-child tag config to codegen', () async {
    final builder = fsxBuilder(
      BuilderOptions({
        'strict_mode': false,
        'multi_child_tags': ['Column'],
      }),
    );

    await testBuilder(
      builder,
      {'a|lib/src/page.fsx': '<Column>{buildSection()}</Column>'},
      outputs: {
        'a|lib/generated/page.g.dart': decodedMatches(
          contains('Column(children: [buildSection()])'),
        ),
      },
    );
  });

  test('builder forwards named slot config to codegen', () async {
    final builder = fsxBuilder(
      BuilderOptions({
        'strict_mode': false,
        'named_slots': {
          'CardLayout': {
            'Header': 'header',
            'Body': 'body',
          },
        },
      }),
    );

    await testBuilder(
      builder,
      {
        'a|lib/src/page.fsx':
            '<CardLayout><Header><Text>Top</Text></Header><Body><Text>Main</Text></Body></CardLayout>',
      },
      outputs: {
        'a|lib/generated/page.g.dart': decodedMatches(
          contains(
              'CardLayout(header: Header(child: Text(\'Top\')), body: Body(child: Text(\'Main\')))'),
        ),
      },
    );
  });

  test('strict mode is enabled by default', () async {
    final builder = fsxBuilder(BuilderOptions(const {}));

    await expectLater(
      () => testBuilder(
        builder,
        {'a|lib/src/login.fsx': '<Text value={title}></Text>'},
      ),
      throwsA(isA<Exception>()),
    );
  });

  test('auto component registry resolves local dart imports', () async {
    final builder = fsxBuilder(
      BuilderOptions({
        'auto_component_registry_from_imports': true,
      }),
    );

    await testBuilder(
      builder,
      {
        'a|lib/src/widgets/fancy.dart': '''
import 'package:flutter/widgets.dart';
class Fancy extends StatelessWidget {
  const Fancy({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
''',
        'a|lib/src/page.fsx':
            "@import './widgets/fancy.dart';<Fancy title='hello'></Fancy>",
      },
      outputs: {
        'a|lib/generated/page.g.dart': decodedMatches(
          contains('Fancy(title: \'hello\')'),
        ),
      },
    );
  });

  test('auto component registry is enabled by default', () async {
    final builder = fsxBuilder(BuilderOptions(const {}));

    await testBuilder(
      builder,
      {
        'a|lib/src/widgets/fancy.dart': '''
import 'package:flutter/widgets.dart';
class Fancy extends StatelessWidget {
  const Fancy({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
''',
        'a|lib/src/page.fsx':
            "@import './widgets/fancy.dart';<Fancy title='hello'></Fancy>",
      },
      outputs: {
        'a|lib/generated/page.g.dart': decodedMatches(
          contains('Fancy(title: \'hello\')'),
        ),
      },
    );
  });

  test('auto component registry validates props for known imported components',
      () async {
    final builder = fsxBuilder(
      BuilderOptions({
        'auto_component_registry_from_imports': true,
      }),
    );

    await expectLater(
      () => testBuilder(
        builder,
        {
          'a|lib/src/widgets/fancy.dart': '''
import 'package:flutter/widgets.dart';
class Fancy extends StatelessWidget {
  const Fancy({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
''',
          'a|lib/src/page.fsx':
              "@import './widgets/fancy.dart';<Fancy wrong='x'></Fancy>",
        },
      ),
      throwsA(isA<Exception>()),
    );
  });

  test('auto component registry can infer props from named constructor',
      () async {
    final builder = fsxBuilder(
      BuilderOptions({
        'auto_component_registry_from_imports': true,
      }),
    );

    await testBuilder(
      builder,
      {
        'a|lib/src/widgets/fancy.dart': '''
import 'package:flutter/widgets.dart';
class Fancy extends StatelessWidget {
  const Fancy.custom({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
''',
        'a|lib/src/page.fsx':
            "@import './widgets/fancy.dart';<Fancy title='hello'></Fancy>",
      },
      outputs: {
        'a|lib/generated/page.g.dart': decodedMatches(
          contains('Fancy(title: \'hello\')'),
        ),
      },
    );
  });

  test(
      'auto component registry can disallow children when no child slot exists',
      () async {
    final builder = fsxBuilder(
      BuilderOptions({
        'auto_component_registry_from_imports': true,
      }),
    );

    await expectLater(
      () => testBuilder(
        builder,
        {
          'a|lib/src/widgets/leaf.dart': '''
import 'package:flutter/widgets.dart';
class Leaf extends StatelessWidget {
  const Leaf({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
''',
          'a|lib/src/page.fsx':
              "@import './widgets/leaf.dart';<Leaf title='x'><Text>Child</Text></Leaf>",
        },
      ),
      throwsA(isA<Exception>()),
    );
  });

  test('auto component registry enforces unknown tag errors in strict mode',
      () async {
    final builder = fsxBuilder(
      BuilderOptions({
        'auto_component_registry_from_imports': true,
      }),
    );

    await expectLater(
      () => testBuilder(
        builder,
        {
          'a|lib/src/widgets/fancy.dart': '''
import 'package:flutter/widgets.dart';
class Fancy extends StatelessWidget {
  const Fancy({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
''',
          'a|lib/src/page.fsx':
              "@import './widgets/fancy.dart';<UnknownTag title='x'></UnknownTag>",
        },
      ),
      throwsA(isA<Exception>()),
    );
  });
}
