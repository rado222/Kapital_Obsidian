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

  /// Parses human input like "12 500,50", "12500.5", "-99.99" into exact minor units
  /// using pure string/integer parsing without `double.parse`.
  static Money? tryParse(String input, Currency currency) {
    final cleaned = input
        .replaceAll(RegExp(r'[\s\u00A0\u202F_]'), '')
        .replaceAll(',', '.')
        .trim();
    if (cleaned.isEmpty) return null;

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
