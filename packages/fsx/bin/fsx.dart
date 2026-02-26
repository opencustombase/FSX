import 'dart:async';
import 'dart:io';

import 'package:fsx/src/cli/fsx_cli_runner.dart';

Future<void> main(List<String> args) async {
  final code = await runFsxCli(args);
  if (code != 0) {
    exit(code);
  }
}
