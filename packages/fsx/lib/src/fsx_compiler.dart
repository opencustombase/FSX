import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_codegen/fsx_codegen.dart';
import 'package:fsx_parser/fsx_parser.dart';

import 'core/compile_result.dart';

class FsxCompiler {
  final FsxParser parser;
  final FsxAnalyzer analyzer;
  final FsxCodeGenerator generator;

  const FsxCompiler({
    required this.parser,
    required this.analyzer,
    required this.generator,
  });

  ParseResult parse(String source, {required String path}) {
    return parser.parseFile(source, path: path);
  }

  AnalysisResult analyze(ParseResult parsed) {
    if (parsed.ast == null) {
      throw StateError('Cannot analyze null AST.');
    }
    return analyzer.analyze(parsed.ast!);
  }

  GenerationResult generate(AnalysisResult analyzed) {
    return generator.generate(analyzed);
  }

  CompileResult compile(String source, {required String path}) {
    final parsed = parse(source, path: path);
    if (parsed.hasErrors || parsed.ast == null) {
      return CompileResult(
        success: false,
        message: 'compile.parse_failed',
        outputDart: null,
        parseErrors: parsed.errors,
        analysisErrors: const [],
        codegenErrors: const [],
      );
    }

    final analyzed = analyze(parsed);
    if (analyzed.hasErrors) {
      return CompileResult(
        success: false,
        message: 'compile.analysis_failed',
        outputDart: null,
        parseErrors: const [],
        analysisErrors: analyzed.errors,
        codegenErrors: const [],
      );
    }

    final generated = generate(analyzed);
    if (generated.hasErrors || generated.outputDart == null) {
      return CompileResult(
        success: false,
        message: 'compile.codegen_failed',
        outputDart: null,
        parseErrors: const [],
        analysisErrors: const [],
        codegenErrors: generated.errors,
      );
    }

    return CompileResult(
      success: true,
      message: 'compile.success',
      outputDart: generated.outputDart,
      parseErrors: const [],
      analysisErrors: const [],
      codegenErrors: const [],
    );
  }
}
