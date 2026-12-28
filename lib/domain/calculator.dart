/// The sum typed on the Add screen, such as `1200+350×2`.
///
/// The operators are `+`, `-`, `×` and `÷`. Multiplication and division are
/// worked out before addition and subtraction.
class Calculator {
  const Calculator([this.expression = '']);

  final String expression;

  static const operators = '+-×÷';
  static const _maxLength = 24;
  static final _trailing = RegExp(r'[+\-×÷.]+$');
  static final _tokens = RegExp(r'\d*\.?\d+|[+\-×÷]');

  /// Whether there is something to work out, rather than a plain number.
  bool get isSum => RegExp(r'\d[+\-×÷]').hasMatch(expression);

  /// Returns the calculator after [key] is pressed. A key that makes no sense
  /// at this point leaves the expression as it is.
  Calculator press(String key, {required int decimals}) {
    final e = expression;
    if (key == '⌫') {
      return Calculator(e.isEmpty ? e : e.substring(0, e.length - 1));
    }
    if (operators.contains(key)) {
      final kept = e.replaceFirst(_trailing, '');
      return kept.isEmpty ? this : Calculator('$kept$key');
    }
    if (e.length >= _maxLength) return this;
    if (key == '.') {
      if (decimals == 0 || RegExp(r'\.\d*$').hasMatch(e)) return this;
      return Calculator(RegExp(r'\d$').hasMatch(e) ? '$e.' : '${e}0.');
    }
    // A digit, up to the number of decimal places the currency has.
    final fraction = RegExp(r'\.(\d*)$').firstMatch(e)?.group(1);
    if (fraction != null && fraction.length >= decimals) return this;
    if (RegExp(r'(^|[+\-×÷])0$').hasMatch(e)) {
      return Calculator('${e.substring(0, e.length - 1)}$key');
    }
    return Calculator('$e$key');
  }

  /// The result. An unfinished ending, such as `12+`, is ignored.
  /// Returns null when dividing by zero.
  double? get value {
    final tokens = _tokens
        .allMatches(expression.replaceFirst(_trailing, ''))
        .map((m) => m.group(0)!)
        .toList();
    if (tokens.isEmpty) return 0;
    var total = 0.0;
    var term = double.parse(tokens.first);
    for (var i = 1; i + 1 < tokens.length; i += 2) {
      final n = double.parse(tokens[i + 1]);
      switch (tokens[i]) {
        case '×':
          term *= n;
        case '÷':
          if (n == 0) return null;
          term /= n;
        case '-':
          total += term;
          term = -n;
        default:
          total += term;
          term = n;
      }
    }
    return total + term;
  }
}
