class DartEmitter {
  final StringBuffer buffer = StringBuffer();
  int indentLevel = 0;

  void writeln([String line = '']) {
    if (line.isEmpty) {
      buffer.writeln();
      return;
    }
    buffer.writeln('${'  ' * indentLevel}$line');
  }

  String build() => buffer.toString();
}
