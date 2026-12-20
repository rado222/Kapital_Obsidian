import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';
import 'package:kapital/core/money/currency.dart';

/// Exact monetary value stored strictly in integer minor units (kopeks, cents).
/// Never uses IEEE-754 floating point arithmetic.
class Money extends Equatable implements Comparable<Money> {
  const Money({
    required this.minorUnits,
    required this.currency,
  });

  factory Money.zero(Currency currency) =>
      Money(minorUnits: 0, currency: currency);

  final int minorUnits;
  final Currency currency;

  bool get isZero => minorUnits == 0;
  bool get isPositive => minorUnits > 0;
  bool get isNegative => minorUnits < 0;

  Money abs() => Money(minorUnits: minorUnits.abs(), currency: currency);

  Money operator -() => Money(minorUnits: -minorUnits, currency: currency);

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(
      minorUnits: minorUnits + other.minorUnits,
      currency: currency,
    );
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(
      minorUnits: minorUnits - other.minorUnits,
      currency: currency,
    );
  }

  void _assertSameCurrency(Money other) {
    if (currency.code != other.currency.code) {
      throw ArgumentError(
        'Cannot combine ${currency.code} and ${other.currency.code} without explicit exchange rate conversion.',
      );
    }
  }

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return minorUnits.compareTo(other.minorUnits);
  }

  /// Parses human input like "12 500,50", "12500.5", "-99.99", or simple
  /// arithmetic expressions like "2500 + 800" / "1500 * 2" into exact minor units
  /// using pure integer/rational arithmetic without `double.parse`.
  static Money? tryParse(String input, Currency currency) {
    final cleaned = input
        .replaceAll(RegExp(r'[\s\u00A0\u202F_]'), '')
        .replaceAll(',', '.')
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .trim();
    if (cleaned.isEmpty) return null;

    if (_hasInfixOperator(cleaned)) {
      return _tryParseExpression(cleaned, currency);
    }
    return _tryParseSingleNumber(cleaned, currency);
  }

  static bool _hasInfixOperator(String s) {
    for (var i = 1; i < s.length; i++) {
      final ch = s[i];
      if (ch == '+' || ch == '-' || ch == '*' || ch == '/') {
        return true;
      }
    }
    return false;
  }

  static Money? _tryParseExpression(String expr, Currency currency) {
    final numbers = <(BigInt, BigInt)>[];
    final operators = <String>[];
    var i = 0;

    while (i < expr.length) {
      var negative = false;
      if (expr[i] == '+' || expr[i] == '-') {
        negative = expr[i] == '-';
        i++;
      }
      final start = i;
      var dotCount = 0;
      while (i < expr.length) {
        final code = expr.codeUnitAt(i);
        final isDigit = code >= 48 && code <= 57;
        if (isDigit) {
          i++;
        } else if (expr[i] == '.' && dotCount == 0) {
          dotCount++;
          i++;
        } else {
          break;
        }
      }
      if (i == start) return null;
      final token = expr.substring(start, i);
      final rational = _parseRational(token, negative: negative);
      if (rational == null) return null;
      numbers.add(rational);

      if (i < expr.length) {
        final op = expr[i];
        if (op != '+' && op != '-' && op != '*' && op != '/') return null;
        operators.add(op);
        i++;
        if (i == expr.length) return null; // trailing operator
      }
    }

    if (numbers.isEmpty || operators.length != numbers.length - 1) return null;

    // Pass 1: evaluate * and /
    final reducedNums = <(BigInt, BigInt)>[numbers.first];
    final reducedOps = <String>[];
    for (var idx = 0; idx < operators.length; idx++) {
      final op = operators[idx];
      final rhs = numbers[idx + 1];
      if (op == '*' || op == '/') {
        final lhs = reducedNums.removeLast();
        if (op == '*') {
          reducedNums.add(_simplify(lhs.$1 * rhs.$1, lhs.$2 * rhs.$2));
        } else {
          if (rhs.$1 == BigInt.zero) return null;
          reducedNums.add(_simplify(lhs.$1 * rhs.$2, lhs.$2 * rhs.$1));
        }
      } else {
        reducedOps.add(op);
        reducedNums.add(rhs);
      }
    }

    // Pass 2: evaluate + and -
    var acc = reducedNums.first;
    for (var idx = 0; idx < reducedOps.length; idx++) {
      final rhs = reducedNums[idx + 1];
      if (reducedOps[idx] == '+') {
        acc = _simplify(acc.$1 * rhs.$2 + rhs.$1 * acc.$2, acc.$2 * rhs.$2);
      } else {
        acc = _simplify(acc.$1 * rhs.$2 - rhs.$1 * acc.$2, acc.$2 * rhs.$2);
      }
    }

    final factor = BigInt.from(currency.minorFactor);
    final scaledNum = acc.$1 * factor;
    final den = acc.$2;
    final isNeg = scaledNum.isNegative;
    final absNum = scaledNum.abs();
    final halfDen = den ~/ BigInt.two;
    final rounded = (absNum + halfDen) ~/ den;
    final signed = isNeg ? -rounded : rounded;
    if (!signed.isValidInt) return null;
    return Money(minorUnits: signed.toInt(), currency: currency);
  }

  static (BigInt, BigInt)? _parseRational(
    String token, {
    required bool negative,
  }) {
    final parts = token.split('.');
    if (parts.length > 2) return null;
    final wholeStr = parts[0].isEmpty ? '0' : parts[0];
    final fracStr = parts.length == 2 ? parts[1] : '';
    if (wholeStr.isEmpty && fracStr.isEmpty) return null;
    final combined = BigInt.tryParse('$wholeStr$fracStr');
    if (combined == null) return null;
    final den = BigInt.from(10).pow(fracStr.length);
    return _simplify(negative ? -combined : combined, den);
  }

  static (BigInt, BigInt) _simplify(BigInt num, BigInt den) {
    if (den.isNegative) {
      num = -num;
      den = -den;
    }
    if (num == BigInt.zero) return (BigInt.zero, BigInt.one);
    final g = num.abs().gcd(den);
    return (num ~/ g, den ~/ g);
  }

  static Money? _tryParseSingleNumber(String cleaned, Currency currency) {
    var negative = false;
    var unsigned = cleaned;
    if (unsigned.startsWith('-')) {
      negative = true;
      unsigned = unsigned.substring(1);
    } else if (unsigned.startsWith('+')) {
      unsigned = unsigned.substring(1);
    }

    if (unsigned.isEmpty) return null;
    final parts = unsigned.split('.');
    if (parts.length > 2) return null;

    final wholePartStr = parts[0].isEmpty ? '0' : parts[0];
    final fracPartStr = parts.length == 2 ? parts[1] : '';

    if (!RegExp(r'^\d+$').hasMatch(wholePartStr)) return null;
    if (fracPartStr.isNotEmpty && !RegExp(r'^\d+$').hasMatch(fracPartStr)) {
      return null;
    }
    if (fracPartStr.length > currency.scale && currency.scale == 0) {
      return null;
    }

    final whole = int.tryParse(wholePartStr);
    if (whole == null) return null;

    var normalizedFrac = fracPartStr;
    if (normalizedFrac.length > currency.scale) {
      normalizedFrac = normalizedFrac.substring(0, currency.scale);
    } else {
      normalizedFrac = normalizedFrac.padRight(currency.scale, '0');
    }

    final frac = normalizedFrac.isEmpty ? 0 : int.tryParse(normalizedFrac);
    if (frac == null) return null;

    final totalMinor = whole * currency.minorFactor + frac;
    return Money(
      minorUnits: negative ? -totalMinor : totalMinor,
      currency: currency,
    );
  }

  /// Formats the monetary value cleanly for display without floating-point conversion.
  String format({
    String locale = 'ru_RU',
    bool showPlusSign = false,
    bool omitZeroDecimals = false,
  }) {
    final sign = minorUnits < 0
        ? '−'
        : (showPlusSign && minorUnits > 0 ? '+' : '');
    final absMinor = minorUnits.abs();
    final factor = currency.minorFactor;
    final whole = absMinor ~/ factor;
    final frac = absMinor % factor;

    final wholeFormatter = NumberFormat.decimalPattern(locale);
    final wholeFormatted = wholeFormatter.format(whole);

    final decimalSep = locale.startsWith('ru') ? ',' : '.';
    final showDecimals =
        currency.scale > 0 && (!omitZeroDecimals || frac != 0);
    final fracFormatted = showDecimals
        ? '$decimalSep${frac.toString().padLeft(currency.scale, '0')}'
        : '';

    final numberPart = '$wholeFormatted$fracFormatted';
    if (currency.symbolBefore && !locale.startsWith('ru')) {
      return '$sign${currency.symbol}$numberPart';
    }
    return '$sign$numberPart ${currency.symbol}';
  }

  /// Plain decimal string for pre-filling input fields (e.g., "1250.50").
  String toPlainInputString() {
    final absMinor = minorUnits.abs();
    final sign = minorUnits < 0 ? '-' : '';
    if (currency.scale == 0) return '$sign$absMinor';
    final whole = absMinor ~/ currency.minorFactor;
    final frac = absMinor % currency.minorFactor;
    if (frac == 0) return '$sign$whole';
    final fracStr = frac
        .toString()
        .padLeft(currency.scale, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    return '$sign$whole.$fracStr';
  }

  @override
  List<Object?> get props => [minorUnits, currency.code];
}
