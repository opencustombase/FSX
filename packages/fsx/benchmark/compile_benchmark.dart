import 'package:fsx/fsx.dart';
import 'package:fsx_analyzer/fsx_analyzer.dart';
import 'package:fsx_codegen/fsx_codegen.dart';
import 'package:fsx_parser/fsx_parser.dart';

void main() {
  final compiler = FsxCompiler(
    parser: FsxParser(),
    analyzer: FsxAnalyzer(
      registry: ComponentRegistry(),
      knownSymbols: {
        'title',
        'subtitle',
        'items',
        'onTap',
      },
    ),
    generator: const FsxCodeGenerator(
      options: GenerationOptions(
        className: 'BenchWidget',
        stateful: false,
      ),
    ),
  );

  const source = '''
@import 'package:flutter/material.dart';
<Column>
  <Text value={title}></Text>
  <Text value={subtitle}></Text>
  <Column>
    {...items.map((item) => ListTile(title: item.name, onTap: () => onTap(item)))}
  </Column>
</Column>
''';

  const iterations = 2000;
  final sw = Stopwatch()..start();
  var success = 0;

  for (var i = 0; i < iterations; i++) {
    final result = compiler.compile(source, path: 'bench.fsx');
    if (result.success) {
      success++;
    }
  }
  sw.stop();

  final totalMs = sw.elapsedMilliseconds;
  final perOpUs = (sw.elapsedMicroseconds / iterations).toStringAsFixed(2);
  print('FSX compile benchmark');
  print('iterations: $iterations');
  print('success: $success');
  print('total_ms: $totalMs');
  print('per_op_us: $perOpUs');
}
