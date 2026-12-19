import 'package:equatable/equatable.dart';

/// ISO 4217 (and digital asset) currency metadata.
class Currency extends Equatable {
  const Currency({
    required this.code,
    required this.symbol,
    required this.nameRu,
    required this.nameEn,
    this.scale = 2,
    this.symbolBefore = false,
  });

  final String code;
  final String symbol;
  final String nameRu;
  final String nameEn;
  final int scale;
  final bool symbolBefore;

  int get minorFactor {
    var factor = 1;
    for (var i = 0; i < scale; i++) {
      factor *= 10;
    }
    return factor;
  }

  String localizedName(String languageCode) =>
      languageCode.startsWith('ru') ? nameRu : nameEn;

  @override
  List<Object?> get props => [code, symbol, scale];
}

/// Built-in multi-currency catalog selectable by the user at any time.
abstract final class CurrencyCatalog {
  static const rub = Currency(
    code: 'RUB',
    symbol: '₽',
    nameRu: 'Российский рубль',
    nameEn: 'Russian Ruble',
  );

  static const usd = Currency(
    code: 'USD',
    symbol: r'$',
    nameRu: 'Доллар США',
    nameEn: 'US Dollar',
    symbolBefore: true,
  );

  static const eur = Currency(
    code: 'EUR',
    symbol: '€',
    nameRu: 'Евро',
    nameEn: 'Euro',
  );

  static const cny = Currency(
    code: 'CNY',
    symbol: '¥',
    nameRu: 'Китайский юань',
    nameEn: 'Chinese Yuan',
  );

  static const kzt = Currency(
    code: 'KZT',
    symbol: '₸',
    nameRu: 'Казахстанский тенге',
    nameEn: 'Kazakhstani Tenge',
  );

  static const gbp = Currency(
    code: 'GBP',
    symbol: '£',
    nameRu: 'Британский фунт',
    nameEn: 'British Pound',
    symbolBefore: true,
  );

  static const aed = Currency(
    code: 'AED',
    symbol: 'AED',
    nameRu: 'Дирхам ОАЭ',
    nameEn: 'UAE Dirham',
  );

  static const tryCurrency = Currency(
    code: 'TRY',
    symbol: '₺',
    nameRu: 'Турецкая лира',
    nameEn: 'Turkish Lira',
  );

  static const usdt = Currency(
    code: 'USDT',
    symbol: '₮',
    nameRu: 'Tether USDT',
    nameEn: 'Tether USDT',
  );

  static const List<Currency> supported = [
    rub,
    usd,
    eur,
    cny,
    kzt,
    gbp,
    aed,
    tryCurrency,
    usdt,
  ];

  static final Map<String, Currency> _byCode = {
    for (final c in supported) c.code: c,
  };

  static Currency byCode(String code) {
    final normalized = code.trim().toUpperCase();
    return _byCode[normalized] ??
        Currency(
          code: normalized,
          symbol: normalized,
          nameRu: normalized,
          nameEn: normalized,
        );
  }
}
