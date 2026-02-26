import 'package:fsx/src/core/compile_result.dart';
import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_codegen/fsx_codegen.dart';
import 'package:fsx_parser/fsx_parser.dart';
import 'package:test/test.dart';

void main() {
  group('CompileResult', () {
    test('stores success true case', () {
      const result = CompileResult(
        success: true,
        message: 'compile.success',
        outputDart: 'class A {}',
        parseErrors: [],
        analysisErrors: [],
        codegenErrors: [],
      );

      expect(result.success, isTrue);
      expect(result.message, 'compile.success');
      expect(result.outputDart, 'class A {}');
    });

    test('stores success false case', () {
      const result = CompileResult(
        success: false,
        message: 'compile.failed',
        outputDart: null,
        parseErrors: [],
        analysisErrors: [],
        codegenErrors: [],
      );

      expect(result.success, isFalse);
      expect(result.message, 'compile.failed');
      expect(result.outputDart, isNull);
    });

    test('retains provided error lists', () {
      const span = SourceSpan(
        startOffset: 0,
        endOffset: 0,
        line: 1,
        column: 1,
      );
      final parseErrors = <ParseError>[
        const ParseError(code: 'parse.err', message: 'parse', span: span),
      ];
      final analysisErrors = <AnalysisError>[
        const AnalysisError(code: 'an.err', message: 'analysis', span: span),
      ];
      final codegenErrors = <CodegenError>[
        const CodegenError(code: 'cg.err', message: 'codegen', span: span),
      ];

      final result = CompileResult(
        success: false,
        message: 'compile.failed',
        outputDart: null,
        parseErrors: parseErrors,
        analysisErrors: analysisErrors,
        codegenErrors: codegenErrors,
      );

      expect(result.parseErrors, same(parseErrors));
      expect(result.analysisErrors, same(analysisErrors));
      expect(result.codegenErrors, same(codegenErrors));
    });
  });
}
