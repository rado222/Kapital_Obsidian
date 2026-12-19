import 'package:equatable/equatable.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';

/// Fixed-point exchange rate: 1 unit of [baseCode] = ([rateScaled] / 10^8) units of [quoteCode].
/// Example: 1 USD = 92.50 RUB -> baseCode='USD', quoteCode='RUB', rateScaled = 9_250_000_000.
class ExchangeRate extends Equatable {
  const ExchangeRate({
    required this.baseCode,
    required this.quoteCode,
    required this.rateScaled,
    required this.updatedAt,
    this.source = 'manual',
  });

  static const int scale = 8;
  static const int scaleFactor = 100000000; // 10^8

  final String baseCode;
  final String quoteCode;
  final int rateScaled;
  final DateTime updatedAt;
  final String source;

  String get pairKey => '${baseCode.toUpperCase()}_${quoteCode.toUpperCase()}';

  static ExchangeRate? tryParse({
    required String baseCode,
    required String quoteCode,
    required String decimalRate,
    required DateTime updatedAt,
    String source = 'manual',
  }) {
    final cleaned = decimalRate
        .replaceAll(RegExp(r'[\s\u00A0]'), '')
        .replaceAll(',', '.')
        .trim();
    if (cleaned.isEmpty) return null;
    final parts = cleaned.split('.');
    if (parts.length > 2) return null;

    final wholeStr = parts[0].isEmpty ? '0' : parts[0];
    final fracStr = parts.length == 2 ? parts[1] : '';
    if (!RegExp(r'^\d+$').hasMatch(wholeStr)) return null;
    if (fracStr.isNotEmpty && !RegExp(r'^\d+$').hasMatch(fracStr)) return null;

    final whole = int.tryParse(wholeStr);
    if (whole == null) return null;

    final normalizedFrac = fracStr.length > scale
        ? fracStr.substring(0, scale)
        : fracStr.padRight(scale, '0');
    final frac = int.tryParse(normalizedFrac);
    if (frac == null) return null;

    final totalScaled = whole * scaleFactor + frac;
    if (totalScaled <= 0) return null;

    return ExchangeRate(
      baseCode: baseCode.toUpperCase(),
      quoteCode: quoteCode.toUpperCase(),
      rateScaled: totalScaled,
      updatedAt: updatedAt,
      source: source,
    );
  }

  String toDisplayString({int decimals = 2}) {
    final whole = rateScaled ~/ scaleFactor;
    final rem = rateScaled % scaleFactor;
    final fracFull = rem.toString().padLeft(scale, '0');
    final trimmed = fracFull.substring(0, decimals.clamp(0, scale));
    return decimals > 0 ? '$whole.$trimmed' : '$whole';
  }

  @override
  List<Object?> get props => [baseCode, quoteCode, rateScaled, source];
}

/// Converts [Money] between arbitrary currencies using exact [BigInt] fixed-point math.
/// Supports direct pairs, inverse pairs, and cross-rates via USD or RUB pivot.
class ExchangeRateTable {
  ExchangeRateTable(Iterable<ExchangeRate> rates)
      : _ratesByPair = {
          for (final r in rates) r.pairKey: r,
        };

  final Map<String, ExchangeRate> _ratesByPair;

  List<ExchangeRate> get allRates => _ratesByPair.values.toList(growable: false);

  /// Converts [amount] into [targetCurrency] using exact integer/BigInt math with half-up rounding.
  Money convert(Money amount, Currency targetCurrency) {
    final fromCode = amount.currency.code;
    final toCode = targetCurrency.code;
    if (fromCode == toCode || amount.isZero) {
      if (fromCode == toCode) return amount;
      return Money.zero(targetCurrency);
    }

    final ratio = _resolveScaledRate(fromCode, toCode);
    if (ratio == null) {
      // Safe fallback 1:1 major units if an exotic custom currency has no rate configured yet.
      final adjusted = (BigInt.from(amount.minorUnits) *
              BigInt.from(targetCurrency.minorFactor)) ~/
          BigInt.from(amount.currency.minorFactor);
      return Money(minorUnits: adjusted.toInt(), currency: targetCurrency);
    }

    // minorTarget = minorSource * ratioNumerator * targetMinorFactor / (ratioDenominator * sourceMinorFactor)
    final numerator = BigInt.from(amount.minorUnits.abs()) *
        ratio.$1 *
        BigInt.from(targetCurrency.minorFactor);
    final denominator = ratio.$2 * BigInt.from(amount.currency.minorFactor);

    // Half-up integer rounding: (numerator + denominator / 2) ~/ denominator
    final roundedAbs = ((numerator + (denominator >> 1)) ~/ denominator).toInt();
    return Money(
      minorUnits: amount.isNegative ? -roundedAbs : roundedAbs,
      currency: targetCurrency,
    );
  }

  /// Returns (numerator, denominator) representing 1 major unit of [from] in major units of [to].
  (BigInt, BigInt)? _resolveScaledRate(String from, String to) {
    final direct = _directOrInverse(from, to);
    if (direct != null) return direct;

    for (final pivot in const ['USD', 'RUB', 'EUR']) {
      if (pivot == from || pivot == to) continue;
      final leg1 = _directOrInverse(from, pivot);
      final leg2 = _directOrInverse(pivot, to);
      if (leg1 != null && leg2 != null) {
        return (leg1.$1 * leg2.$1, leg1.$2 * leg2.$2);
      }
    }
    return null;
  }

  (BigInt, BigInt)? _directOrInverse(String from, String to) {
    final scaleBig = BigInt.from(ExchangeRate.scaleFactor);
    final direct = _ratesByPair['${from}_$to'];
    final inverse = _ratesByPair['${to}_$from'];

    final hasDirect = direct != null && direct.rateScaled > 0;
    final hasInverse = inverse != null && inverse.rateScaled > 0;

    if (hasDirect && hasInverse) {
      // Prefer whichever rate was updated more recently (e.g., manual override vs seed).
      if (inverse.updatedAt.isAfter(direct.updatedAt)) {
        return (scaleBig, BigInt.from(inverse.rateScaled));
      }
      return (BigInt.from(direct.rateScaled), scaleBig);
    }
    if (hasDirect) return (BigInt.from(direct.rateScaled), scaleBig);
    if (hasInverse) return (scaleBig, BigInt.from(inverse.rateScaled));
    return null;
  }

  /// Human-readable preview rate: 1 [from] = X [to].
  String describeRate(Currency from, Currency to) {
    if (from.code == to.code) return '1 ${from.code} = 1 ${to.code}';
    final oneUnit = Money(minorUnits: from.minorFactor, currency: from);
    final converted = convert(oneUnit, to);
    return '1 ${from.code} ≈ ${converted.format()}';
  }
}
