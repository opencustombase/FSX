import 'package:fsx_codegen/fsx_codegen.dart';
import 'package:test/test.dart';

void main() {
  test('emitter writes deterministic line output', () {
    final emitter = DartEmitter();
    emitter.writeln('class A {');
    emitter.indentLevel++;
    emitter.writeln('void x() {}');
    emitter.indentLevel--;
    emitter.writeln('}');

    expect(emitter.build(), 'class A {\n  void x() {}\n}\n');
  });
}
