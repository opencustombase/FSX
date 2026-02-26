sealed class FsxValue {
  const FsxValue();
}

class FsxLiteralValue extends FsxValue {
  final String value;

  const FsxLiteralValue(this.value);
}

class FsxExpressionValue extends FsxValue {
  final String expression;

  const FsxExpressionValue(this.expression);
}
