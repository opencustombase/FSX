import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_codegen/fsx_codegen.dart';
import 'package:fsx_parser/fsx_parser.dart';
import 'package:test/test.dart';

AnalysisResult analyzeSource(String source) {
  final parser = FsxParser();
  final parsed = parser.parseFile(source, path: 'test.fsx');
  expect(
    parsed.hasErrors,
    isFalse,
    reason: 'Parser should succeed in test setup.',
  );

  final registry = ComponentRegistry(
    builtIns: {
      'Column': const ComponentSpec(
        name: 'Column',
        props: {},
        allowsChildren: true,
      ),
      'Text': const ComponentSpec(
        name: 'Text',
        props: {
          'value': PropSpec(name: 'value', type: 'dynamic', required: false),
        },
        allowsChildren: true,
      ),
      'ListTile': const ComponentSpec(
        name: 'ListTile',
        props: {
          'title': PropSpec(name: 'title', type: 'dynamic', required: false),
          'subtitle': PropSpec(
            name: 'subtitle',
            type: 'dynamic',
            required: false,
          ),
        },
        allowsChildren: false,
      ),
    },
    imported: {
      'Button': const ComponentSpec(
        name: 'Button',
        props: {
          'onTap': PropSpec(name: 'onTap', type: 'dynamic', required: false),
          'onPressed': PropSpec(
            name: 'onPressed',
            type: 'dynamic',
            required: false,
          ),
        },
        allowsChildren: true,
      ),
      'FilledButton': const ComponentSpec(
        name: 'FilledButton',
        props: {
          'onPressed': PropSpec(
            name: 'onPressed',
            type: 'dynamic',
            required: false,
          ),
        },
        allowsChildren: true,
      ),
      'NavigationView': const ComponentSpec(
        name: 'NavigationView',
        props: {},
        allowsChildren: true,
      ),
      'ComboBox': const ComponentSpec(
        name: 'ComboBox',
        props: {
          'selectedItem': PropSpec(
            name: 'selectedItem',
            type: 'dynamic',
            required: false,
          ),
        },
        allowsChildren: true,
      ),
      'CardLayout': const ComponentSpec(
        name: 'CardLayout',
        props: {
          'header': PropSpec(name: 'header', type: 'dynamic', required: false),
          'body': PropSpec(name: 'body', type: 'dynamic', required: false),
        },
        allowsChildren: true,
      ),
      'Header': const ComponentSpec(
        name: 'Header',
        props: {},
        allowsChildren: true,
      ),
      'Body': const ComponentSpec(
        name: 'Body',
        props: {},
        allowsChildren: true,
      ),
      'PluginText': const ComponentSpec(
        name: 'PluginText',
        props: {
          'value': PropSpec(name: 'value', type: 'dynamic', required: false),
        },
        allowsChildren: true,
      ),
    },
  );

  final analyzer = FsxAnalyzer(
    registry: registry,
    knownSymbols: {
      'title',
      'items',
      'item',
      'name',
      'email',
      'onTap',
      'clickCount',
      'buildSection',
      'choice',
    },
  );

  return analyzer.analyze(parsed.ast!);
}

void main() {
  test('generate class skeleton for simple template', () {
    final analysis = analyzeSource('<Column><Text>Hi</Text></Column>');
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(className: 'Simple', stateful: false),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(result.outputDart, contains('class Simple extends StatelessWidget'));
    expect(result.outputDart, contains('Widget build(BuildContext context)'));
  });

  test('generate expression attribute binding output', () {
    final analysis = analyzeSource('<Text value={title}></Text>');
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(className: 'Expr', stateful: false),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(result.outputDart, contains('Text(value: title)'));
  });

  test('generate mapped child expression output', () {
    final analysis = analyzeSource(
      '<Column>{items.map((item) => ListTile(title: item.name))}</Column>',
    );
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(className: 'MapChild', stateful: false),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(
      result.outputDart,
      contains('...(items.map((item) => ListTile(title: item.name))).toList()'),
    );
  });

  test('single expression child can be emitted as children list via config',
      () {
    final analysis = analyzeSource('<Column>{buildSection()}</Column>');
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(
        className: 'LayoutExpr',
        stateful: false,
        multiChildTags: {'Column'},
      ),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(result.outputDart, contains('Column(children: [buildSection()])'));
  });

  test('collapse mixed inline text and interpolation to single arg', () {
    final analysis = analyzeSource('<Text>Button clicks: {clickCount}</Text>');
    final generator = FsxCodeGenerator(
      options:
          const GenerationOptions(className: 'InlineText', stateful: false),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(result.outputDart, contains("Text('Button clicks:\${clickCount}')"));
  });

  test('generate fsx import alias as symbol show import', () {
    final analysis = analyzeSource(
      "@import './pages/home.fsx' as HomePage; <Column></Column>",
    );
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(className: 'Imports', stateful: false),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(
      result.outputDart,
      contains("import './pages/home.g.dart' show HomePage;"),
    );
  });

  test('generate package import alias as dart namespace import', () {
    final analysis = analyzeSource(
      "@import 'package:flutter/services.dart' as services; <Column></Column>",
    );
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(className: 'Imports', stateful: false),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(
      result.outputDart,
      contains("import 'package:flutter/services.dart' as services;"),
    );
  });

  test('generate stateful component with props and lifecycle', () {
    final analysis = analyzeSource(
      "@import 'package:flutter/material.dart';"
      '@component(stateful: true)'
      '@props { final String title; final int? count; }'
      '@lifecycle {'
      '@override void initState() { super.initState(); }'
      '@override void dispose() { super.dispose(); }'
      '}'
      '<Column><Text value={title}></Text></Column>',
    );
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(
        className: 'StatefulCard',
        stateful: false,
      ),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(
      result.outputDart,
      contains('class StatefulCard extends StatefulWidget'),
    );
    expect(result.outputDart, contains('final String title;'));
    expect(result.outputDart, contains('final int? count;'));
    expect(
      result.outputDart,
      contains('StatefulCard({super.key, required this.title, this.count});'),
    );
    expect(
      result.outputDart,
      contains('State<StatefulCard> createState() => _StatefulCardState();'),
    );
    expect(result.outputDart, contains('String get title => widget.title;'));
    expect(result.outputDart, contains('int? get count => widget.count;'));
    expect(result.outputDart, contains('void initState()'));
    expect(result.outputDart, contains('void dispose()'));
  });

  test('generate constructor defaults from @props initializers', () {
    final analysis = analyzeSource(
      '@props { final String title = \'Hello\'; final int retries = 3; }'
      '<Column><Text value={title}></Text></Column>',
    );
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(
        className: 'WithDefaults',
        stateful: false,
      ),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(result.outputDart, contains('final String title;'));
    expect(result.outputDart, contains('final int retries;'));
    expect(
      result.outputDart,
      contains(
          'WithDefaults({super.key, this.title = \'Hello\', this.retries = 3});'),
    );
  });

  test('late non-nullable props are required constructor params', () {
    final analysis = analyzeSource(
      '@props { late final String title; }'
      '<Column><Text value={title}></Text></Column>',
    );
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(
        className: 'LateRequired',
        stateful: false,
      ),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(result.outputDart, contains('late final String title;'));
    expect(result.outputDart,
        contains('LateRequired({super.key, required this.title});'));
  });

  test('late props with declaration initializer are not constructor params',
      () {
    final analysis = analyzeSource(
      '@props { late final String title = \'Hello\'; }'
      '<Column><Text value={title}></Text></Column>',
    );
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(
        className: 'LateInitialized',
        stateful: false,
      ),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(result.outputDart, contains("late final String title = 'Hello';"));
    expect(result.outputDart, contains('LateInitialized({super.key});'));
  });

  test('generate third-party button components with child and onPressed', () {
    final analysis = analyzeSource(
      '@code {'
      'void increment() {}'
      'void reset() {}'
      '}'
      '<Column>'
      '<FilledButton onPressed={increment}><Text>Increment</Text></FilledButton>'
      '<Button onPressed={reset}><Text>Reset</Text></Button>'
      '</Column>',
    );
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(
        className: 'FluentButtons',
        stateful: false,
      ),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(
      result.outputDart,
      contains("FilledButton(onPressed: increment, child: Text('Increment'))"),
    );
    expect(
      result.outputDart,
      contains("Button(onPressed: reset, child: Text('Reset'))"),
    );
  });

  test('single-child slot name is configurable', () {
    final analysis = analyzeSource(
      '<NavigationView>{buildSection()}</NavigationView>',
    );
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(
        className: 'NavPage',
        stateful: false,
        singleChildSlots: {'NavigationView': 'content'},
      ),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(
      result.outputDart,
      contains('NavigationView(content: buildSection())'),
    );
  });

  test('emit generic component type arguments in constructor call', () {
    final analysis = analyzeSource(
      '<ComboBox<String> selectedItem={choice}></ComboBox>',
    );
    final generator = FsxCodeGenerator(
      options:
          const GenerationOptions(className: 'GenericTag', stateful: false),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(
        result.outputDart, contains('ComboBox<String>(selectedItem: choice)'));
  });

  test('emit fsx:if as collection if entry', () {
    final analysis = analyzeSource(
      '<Column><fsx:if condition={title.isNotEmpty}><Text value={title}></Text></fsx:if></Column>',
    );
    final generator = FsxCodeGenerator(
      options:
          const GenerationOptions(className: 'IfDirective', stateful: false),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(result.outputDart,
        contains('if (title.isNotEmpty) Text(value: title)'));
  });

  test('emit fsx:for as collection for entry', () {
    final analysis = analyzeSource(
      '<Column><fsx:for each={items} as="item"><ListTile title={item.name}></ListTile></fsx:for></Column>',
    );
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(
        className: 'ForDirective',
        stateful: false,
      ),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(
      result.outputDart,
      contains('for (final item in items) ListTile(title: item.name)'),
    );
  });

  test('emit configured named slots from child tags', () {
    final analysis = analyzeSource(
      '<CardLayout><Header><Text value={title}></Text></Header><Body><Text>Body</Text></Body></CardLayout>',
    );
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(
        className: 'NamedSlots',
        stateful: false,
        namedSlots: {
          'CardLayout': {
            'Header': 'header',
            'Body': 'body',
          },
        },
      ),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(
      result.outputDart,
      contains(
          'CardLayout(header: Header(child: Text(value: title)), body: Body(child: Text(\'Body\')))'),
    );
  });

  test('plugin API can override element emission', () {
    final analysis = analyzeSource('<PluginText value="Hello"></PluginText>');
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(
        className: 'PluginView',
        stateful: false,
        plugins: <FsxCodegenPlugin>[PluginTextPlugin()],
      ),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(
      result.outputDart,
      contains("Text('PLUGIN:' + 'Hello')"),
    );
  });

  test('plugin API is compatible with fallback generation when not handled',
      () {
    final analysis = analyzeSource('<Text value={title}></Text>');
    final generator = FsxCodeGenerator(
      options: const GenerationOptions(
        className: 'PluginFallback',
        stateful: false,
        plugins: <FsxCodegenPlugin>[PluginTextPlugin()],
      ),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isFalse);
    expect(result.outputDart, contains('Text(value: title)'));
  });

  test('generation failure returns CodegenError', () {
    const span = SourceSpan(startOffset: 0, endOffset: 1, line: 1, column: 1);

    final ast = FsxFile(
      span: span,
      imports: const [],
      component: null,
      propsBlock: null,
      codeBlock: null,
      lifecycleBlock: null,
      root: FsxElement(
        span: span,
        tagName: 'Column',
        attributes: const [],
        children: [FakeNode(span)],
      ),
    );

    final analysis = AnalysisResult(
      ast: ast,
      symbols: SymbolTable(),
      errors: const [],
    );

    final generator = FsxCodeGenerator(
      options: const GenerationOptions(className: 'Broken', stateful: false),
    );

    final result = generator.generate(analysis);

    expect(result.hasErrors, isTrue);
    expect(result.errors.first.code, 'generation.failed');
  });
}

class FakeNode extends FsxNode {
  const FakeNode(super.span);
}

class PluginTextPlugin extends FsxCodegenPlugin {
  const PluginTextPlugin();

  @override
  String? emitElement(
    FsxElement element,
    FsxCodegenPluginContext context,
  ) {
    if (element.tagName != 'PluginText') {
      return null;
    }
    FsxAttribute? valueAttr;
    for (final attr in element.attributes) {
      if (attr.name == 'value') {
        valueAttr = attr;
        break;
      }
    }
    if (valueAttr == null) {
      return "Text('PLUGIN')";
    }
    return "Text('PLUGIN:' + ${context.emitValue(valueAttr.value)})";
  }
}
