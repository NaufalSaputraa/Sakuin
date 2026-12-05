/// Pure-Dart calculator expression evaluator for Sakuin's custom numpad.
///
/// Supports `+`, `-`, `*`/`×`, and `/`/`÷` with standard operator precedence,
/// Indonesian thousand-separator display formatting, and safe bounds.
class AmountExpressionEvaluator {
  AmountExpressionEvaluator._();

  static const double maxSafeAmount = 999999999999.0;
  static const int _maxOperandDigits = 12;

  static const Set<String> _operators = {'+', '-', '*', '/'};

  static String _normalizeOp(String op) {
    if (op == '×') return '*';
    if (op == '÷') return '/';
    return op;
  }

  static String _displayOp(String op) {
    switch (op) {
      case '*':
        return '×';
      case '/':
        return '÷';
      default:
        return op;
    }
  }

  static bool _isOperatorChar(String ch) =>
      _operators.contains(_normalizeOp(ch));

  /// Returns `true` if [expression] contains an arithmetic operator after index 0.
  static bool hasOperator(String expression) {
    final trimmed = expression.trim();
    if (trimmed.length <= 1) return false;
    for (var i = 1; i < trimmed.length; i++) {
      if (_isOperatorChar(trimmed[i])) return true;
    }
    return false;
  }

  /// Appends a digit (`'0'`..`'9'`) or `'000'` to [expression].
  static String appendDigit(String expression, String digit) {
    if (digit.isEmpty) return expression;

    final currentOpIdx = _lastOperatorIndex(expression);
    final currentOperand = currentOpIdx == -1
        ? expression
        : expression.substring(currentOpIdx + 1);

    if (digit == '000') {
      if (currentOperand.isEmpty || currentOperand == '0') {
        return expression;
      }
      if (currentOperand.length + 3 > _maxOperandDigits) {
        return expression;
      }
      return '$expression$digit';
    }

    if (currentOperand == '0') {
      if (digit == '0') return expression;
      final prefix =
          currentOpIdx == -1 ? '' : expression.substring(0, currentOpIdx + 1);
      return '$prefix$digit';
    }

    if (currentOperand.length + digit.length > _maxOperandDigits) {
      return expression;
    }
    return '$expression$digit';
  }

  /// Appends or replaces a trailing arithmetic operator.
  static String appendOperator(String expression, String operatorSymbol) {
    final normalized = _normalizeOp(operatorSymbol);
    if (!_operators.contains(normalized)) return expression;
    if (expression.isEmpty) return '';

    final last = expression[expression.length - 1];
    if (_isOperatorChar(last)) {
      return '${expression.substring(0, expression.length - 1)}$normalized';
    }
    return '$expression$normalized';
  }

  /// Removes the last character from [expression].
  static String backspace(String expression) {
    if (expression.isEmpty) return '';
    return expression.substring(0, expression.length - 1);
  }

  /// Evaluates [expression] respecting `*`/`/` precedence over `+`/`-`.
  ///
  /// Trailing operators are ignored (`"25000+"` -> `25000.0`).
  /// Returns `null` on empty/invalid input or division by zero.
  static double? evaluate(String expression) {
    var clean = expression
        .replaceAll(' ', '')
        .replaceAll('.', '')
        .replaceAll('×', '*')
        .replaceAll('÷', '/');

    if (clean.isEmpty) return null;

    while (clean.isNotEmpty && _isOperatorChar(clean[clean.length - 1])) {
      clean = clean.substring(0, clean.length - 1);
    }
    if (clean.isEmpty) return null;

    final numbers = <double>[];
    final ops = <String>[];
    final buffer = StringBuffer();

    for (var i = 0; i < clean.length; i++) {
      final ch = clean[i];
      if (_isOperatorChar(ch) && i > 0) {
        final numVal = double.tryParse(buffer.toString());
        if (numVal == null) return null;
        numbers.add(numVal);
        ops.add(ch);
        buffer.clear();
      } else {
        buffer.write(ch);
      }
    }

    final lastVal = double.tryParse(buffer.toString());
    if (lastVal == null) return null;
    numbers.add(lastVal);

    if (numbers.isEmpty || numbers.length != ops.length + 1) return null;

    // Pass 1: * and /
    final reducedNums = <double>[numbers.first];
    final reducedOps = <String>[];
    for (var i = 0; i < ops.length; i++) {
      final op = ops[i];
      final nextNum = numbers[i + 1];
      if (op == '*') {
        reducedNums[reducedNums.length - 1] = reducedNums.last * nextNum;
      } else if (op == '/') {
        if (nextNum == 0) return null;
        reducedNums[reducedNums.length - 1] = reducedNums.last / nextNum;
      } else {
        reducedOps.add(op);
        reducedNums.add(nextNum);
      }
    }

    // Pass 2: + and -
    var total = reducedNums.first;
    for (var i = 0; i < reducedOps.length; i++) {
      if (reducedOps[i] == '+') {
        total += reducedNums[i + 1];
      } else {
        total -= reducedNums[i + 1];
      }
    }

    if (total.isNaN || total.isInfinite) return null;
    return total.roundToDouble();
  }

  /// Formats [expression] with Indonesian dot thousand separators per operand.
  static String formatDisplay(String expression) {
    if (expression.isEmpty) return '0';
    final clean = expression
        .replaceAll(' ', '')
        .replaceAll('.', '')
        .replaceAll('×', '*')
        .replaceAll('÷', '/');

    final out = StringBuffer();
    final numBuf = StringBuffer();

    void flushNum() {
      if (numBuf.isEmpty) return;
      out.write(_formatIntToken(numBuf.toString()));
      numBuf.clear();
    }

    for (var i = 0; i < clean.length; i++) {
      final ch = clean[i];
      if (_isOperatorChar(ch) && i > 0) {
        flushNum();
        out.write(' ${_displayOp(ch)} ');
      } else {
        numBuf.write(ch);
      }
    }
    flushNum();
    return out.toString().trimRight();
  }

  static String _formatIntToken(String digits) {
    if (digits.length <= 3) return digits;
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final fromRight = digits.length - i;
      if (i > 0 && fromRight % 3 == 0 && digits[i - 1] != '-') {
        buf.write('.');
      }
      buf.write(digits[i]);
    }
    return buf.toString();
  }

  static int _lastOperatorIndex(String expression) {
    for (var i = expression.length - 1; i >= 1; i--) {
      if (_isOperatorChar(expression[i])) return i;
    }
    return -1;
  }
}
