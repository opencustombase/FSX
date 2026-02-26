import 'codegen_error.dart';

class GenerationResult {
  final String? outputDart;
  final List<CodegenError> errors;

  const GenerationResult({required this.outputDart, required this.errors});

  bool get hasErrors => errors.isNotEmpty;
}
