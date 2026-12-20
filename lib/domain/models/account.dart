import 'package:equatable/equatable.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';

enum AccountPurpose {
  personal('personal', 'Личный', 'Personal'),
  business('business', 'Бизнес', 'Business');

  const AccountPurpose(this.storageKey, this.labelRu, this.labelEn);
  final String storageKey;
  final String labelRu;
  final String labelEn;

  String label(bool isEn) => isEn ? labelEn : labelRu;

  static AccountPurpose fromKey(String? key) {
    return AccountPurpose.values.firstWhere(
      (purpose) => purpose.storageKey == key,
      orElse: () => AccountPurpose.personal,
    );
  }
}

enum AccountType {
  cash('cash', 'Наличные', 'Cash'),
  card('card', 'Банковская карта', 'Bank Card'),
  savings('savings', 'Накопительный счёт', 'Savings'),
  investment('investment', 'Инвестиции', 'Investments'),
  credit('credit', 'Кредитный счёт', 'Credit');

  const AccountType(this.storageKey, this.labelRu, this.labelEn);
  final String storageKey;
  final String labelRu;
  final String labelEn;

  String label(bool isEn) => isEn ? labelEn : labelRu;

  static AccountType fromKey(String key) {
    return AccountType.values.firstWhere(
      (e) => e.storageKey == key,
      orElse: () => AccountType.card,
    );
  }
}

class Account extends Equatable {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.currency,
    required this.initialBalanceMinor,
    required this.cachedBalanceMinor,
    required this.iconKey,
    required this.colorArgb,
    required this.includeInTotal,
    required this.isArchived,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final AccountType type;
  final Currency currency;
  final int initialBalanceMinor;
  final int cachedBalanceMinor;
  final String iconKey;
  final int colorArgb;
  final bool includeInTotal;
  final bool isArchived;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  Money get balance => Money(minorUnits: cachedBalanceMinor, currency: currency);

  @override
  List<Object?> get props => [
        id,
        name,
        type,
        currency.code,
        initialBalanceMinor,
        cachedBalanceMinor,
        iconKey,
        colorArgb,
        includeInTotal,
        isArchived,
        sortOrder,
      ];
}
