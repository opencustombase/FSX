class BuildYamlMigrationResult {
  final String output;
  final bool changed;
  final List<String> notes;

  const BuildYamlMigrationResult({
    required this.output,
    required this.changed,
    required this.notes,
  });
}

BuildYamlMigrationResult migrateBuildYaml(String input) {
  final lines = input.split('\n');
  final out = <String>[...lines];
  final notes = <String>[];
  var changed = false;

  final builderIndex =
      _findLineIndex(out, RegExp(r'^\s*fsx_builder\|fsxBuilder:\s*$'));
  if (builderIndex < 0) {
    return BuildYamlMigrationResult(
      output: input,
      changed: false,
      notes: const ['No fsx_builder|fsxBuilder block found.'],
    );
  }

  final builderIndent = _leadingSpaces(out[builderIndex]);
  final blockEnd =
      _findBlockEnd(out, startIndex: builderIndex, parentIndent: builderIndent);

  var optionsIndex = -1;
  for (var i = builderIndex + 1; i < blockEnd; i++) {
    if (RegExp(r'^\s*options:\s*$').hasMatch(out[i])) {
      optionsIndex = i;
      break;
    }
  }

  if (optionsIndex < 0) {
    final optionsIndent = builderIndent + 2;
    final keyIndent = optionsIndent + 2;
    out.insert(builderIndex + 1, '${' ' * optionsIndent}options:');
    out.insert(builderIndex + 2, '${' ' * keyIndent}strict_mode: true');
    out.insert(
      builderIndex + 3,
      '${' ' * keyIndent}auto_component_registry_from_imports: true',
    );
    changed = true;
    notes.add('Added missing options block with strict defaults.');
    return BuildYamlMigrationResult(
      output: out.join('\n'),
      changed: changed,
      notes: notes,
    );
  }

  final optionsIndent = _leadingSpaces(out[optionsIndex]);
  final optionsEnd = _findBlockEnd(
    out,
    startIndex: optionsIndex,
    parentIndent: optionsIndent,
  );
  var strictIndex = -1;
  var autoRegistryIndex = -1;
  var permissiveIndex = -1;
  bool? permissiveValue;

  for (var i = optionsIndex + 1; i < optionsEnd; i++) {
    final line = out[i];
    final trimmed = line.trimLeft();
    if (_leadingSpaces(line) <= optionsIndent ||
        trimmed.isEmpty ||
        trimmed.startsWith('#')) {
      continue;
    }

    if (trimmed.startsWith('strict_mode:')) {
      strictIndex = i;
    } else if (trimmed.startsWith('auto_component_registry_from_imports:')) {
      autoRegistryIndex = i;
    } else if (trimmed.startsWith('permissive_mode:')) {
      permissiveIndex = i;
      final value = trimmed.substring('permissive_mode:'.length).trim();
      if (value == 'true') {
        permissiveValue = true;
      } else if (value == 'false') {
        permissiveValue = false;
      }
    }
  }

  if (permissiveIndex >= 0) {
    out.removeAt(permissiveIndex);
    changed = true;
    notes.add('Removed deprecated permissive_mode option.');
    if (strictIndex >= 0 && permissiveIndex < strictIndex) {
      strictIndex--;
    }
    if (autoRegistryIndex >= 0 && permissiveIndex < autoRegistryIndex) {
      autoRegistryIndex--;
    }
    if (strictIndex < 0 && permissiveValue != null) {
      final insertAt = optionsIndex + 1;
      out.insert(insertAt,
          '${' ' * (optionsIndent + 2)}strict_mode: ${!permissiveValue}');
      strictIndex = insertAt;
      changed = true;
      notes.add('Mapped permissive_mode to strict_mode.');
      if (autoRegistryIndex >= insertAt) {
        autoRegistryIndex++;
      }
    }
  }

  if (strictIndex < 0) {
    out.insert(
        optionsIndex + 1, '${' ' * (optionsIndent + 2)}strict_mode: true');
    changed = true;
    notes.add('Added strict_mode: true.');
    if (autoRegistryIndex >= optionsIndex + 1) {
      autoRegistryIndex++;
    }
  }

  if (autoRegistryIndex < 0) {
    out.insert(
      optionsIndex + 1,
      '${' ' * (optionsIndent + 2)}auto_component_registry_from_imports: true',
    );
    changed = true;
    notes.add('Added auto_component_registry_from_imports: true.');
  }

  return BuildYamlMigrationResult(
    output: out.join('\n'),
    changed: changed,
    notes: notes,
  );
}

int _findLineIndex(List<String> lines, RegExp pattern) {
  for (var i = 0; i < lines.length; i++) {
    if (pattern.hasMatch(lines[i])) {
      return i;
    }
  }
  return -1;
}

int _leadingSpaces(String line) {
  var i = 0;
  while (i < line.length && line.codeUnitAt(i) == 32) {
    i++;
  }
  return i;
}

int _findBlockEnd(
  List<String> lines, {
  required int startIndex,
  required int parentIndent,
}) {
  var i = startIndex + 1;
  while (i < lines.length) {
    final line = lines[i];
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      i++;
      continue;
    }
    if (_leadingSpaces(line) <= parentIndent) {
      break;
    }
    i++;
  }
  return i;
}
