import 'dart:io';

import 'package:fsx_builder/src/build_yaml_migrator.dart';

Future<void> main(List<String> args) async {
  final checkOnly = args.contains('--check');
  final targetPath = _pathFromArgs(args) ?? 'build.yaml';
  final file = File(targetPath);

  if (!await file.exists()) {
    stderr.writeln('fsx_migrate: file not found: $targetPath');
    exitCode = 1;
    return;
  }

  final input = await file.readAsString();
  final result = migrateBuildYaml(input);

  if (result.notes.isNotEmpty) {
    for (final note in result.notes) {
      stdout.writeln('fsx_migrate: $note');
    }
  }

  if (checkOnly) {
    if (result.changed) {
      stderr.writeln('fsx_migrate: migration required for $targetPath');
      exitCode = 2;
      return;
    }
    stdout.writeln('fsx_migrate: no changes required for $targetPath');
    return;
  }

  if (!result.changed) {
    stdout.writeln('fsx_migrate: no changes required for $targetPath');
    return;
  }

  await file.writeAsString(result.output);
  stdout.writeln('fsx_migrate: updated $targetPath');
}

String? _pathFromArgs(List<String> args) {
  for (final arg in args) {
    if (arg == '--check') {
      continue;
    }
    return arg;
  }
  return null;
}
