import 'package:fsx/fsx.dart';
import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_codegen/fsx_codegen.dart';
import 'package:fsx_parser/fsx_parser.dart';
import 'package:test/test.dart';

FsxCompiler makeCompiler({FsxCodeGenerator? generator}) {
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
    },
  );

  return FsxCompiler(
    parser: FsxParser(),
    analyzer: FsxAnalyzer(registry: registry, knownSymbols: {'title'}),
    generator: generator ??
        const FsxCodeGenerator(
          options: GenerationOptions(className: 'Test', stateful: false),
        ),
  );
}

void main() {
  test('compile success path returns Dart output', () {
    final compiler = makeCompiler();

    final result = compiler.compile(
      '<Column><Text value={title}></Text></Column>',
      path: 'a.fsx',
    );

    expect(result.success, isTrue);
    expect(result.outputDart, isNotNull);
    expect(result.message, 'compile.success');
  });

  test('compile returns parse errors and stops pipeline', () {
    final compiler = makeCompiler();

    final result = compiler.compile('<Text', path: 'a.fsx');

    expect(result.success, isFalse);
    expect(result.message, 'compile.parse_failed');
    expect(result.parseErrors, isNotEmpty);
    expect(result.analysisErrors, isEmpty);
    expect(result.codegenErrors, isEmpty);
  });

  test('compile returns analysis errors and stops pipeline', () {
    final emptyRegistryCompiler = FsxCompiler(
      parser: FsxParser(),
      analyzer: FsxAnalyzer(registry: ComponentRegistry()),
      generator: const FsxCodeGenerator(
        options: GenerationOptions(className: 'X', stateful: false),
      ),
    );

    final result =
        emptyRegistryCompiler.compile('<Text value={x}></Text>', path: 'a.fsx');

    expect(result.success, isFalse);
    expect(result.message, 'compile.analysis_failed');
    expect(result.analysisErrors, isNotEmpty);
    expect(result.codegenErrors, isEmpty);
  });

  test('compile returns codegen errors when generation fails', () {
    final compiler = makeCompiler(generator: const FakeFailGenerator());

    final result = compiler.compile('<Column></Column>', path: 'a.fsx');

    expect(result.success, isFalse);
    expect(result.message, 'compile.codegen_failed');
    expect(result.codegenErrors, isNotEmpty);
  });
}

class FakeFailGenerator extends FsxCodeGenerator {
  const FakeFailGenerator()
      : super(
          options: const GenerationOptions(className: 'Fail', stateful: false),
        );

  @override
  GenerationResult generate(AnalysisResult analysis) {
    return const GenerationResult(
      outputDart: null,
      errors: [
        CodegenError(
          code: 'forced.failure',
          message: 'Forced failure for test.',
          span: null,
        ),
      ],
    );
  }
}
