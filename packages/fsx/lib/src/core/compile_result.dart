import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_codegen/fsx_codegen.dart';
import 'package:fsx_parser/fsx_parser.dart';

class CompileResult {
  final bool success;
  final String message;
  final String? outputDart;
  final List<ParseError> parseErrors;
  final List<AnalysisError> analysisErrors;
  final List<CodegenError> codegenErrors;

  const CompileResult({
    required this.success,
    required this.message,
    required this.outputDart,
    required this.parseErrors,
    required this.analysisErrors,
    required this.codegenErrors,
  });
}
