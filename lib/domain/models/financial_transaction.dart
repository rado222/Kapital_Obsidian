import 'package:equatable/equatable.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';

enum TransactionKind {
  expense('expense', 'Расход', 'Expense'),
  income('income', 'Доход', 'Income'),
  transfer('transfer', 'Перевод', 'Transfer');

  const TransactionKind(this.storageKey, this.labelRu, this.labelEn);
  final String storageKey;
  final String labelRu;
  final String labelEn;

  String label(bool isEn) => isEn ? labelEn : labelRu;

  static TransactionKind fromKey(String key) {
    return TransactionKind.values.firstWhere(
      (e) => e.storageKey == key,
      orElse: () => TransactionKind.expense,
    );
  }
}

class FinancialTransaction extends Equatable {
  const FinancialTransaction({
    required this.id,
    required this.kind,
    required this.accountId,
    required this.currency,
    required this.amountMinor,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
    this.destinationAccountId,
    this.destinationCurrency,
    this.destinationAmountMinor,
    this.categoryId,
    this.clientId,
    this.note,
  });

  final String id;
  final TransactionKind kind;
  final String accountId;
  final Currency currency;
  final int amountMinor; // Strictly positive minor units in source currency
  final String? destinationAccountId;
  final Currency? destinationCurrency;
  final int? destinationAmountMinor;
  final String? categoryId;
  final String? clientId;
  final String? note;
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  Money get amount => Money(minorUnits: amountMinor, currency: currency);

  Money? get destinationAmount {
    final destCurr = destinationCurrency;
    final destMinor = destinationAmountMinor;
    if (destCurr == null || destMinor == null) return null;
    return Money(minorUnits: destMinor, currency: destCurr);
  }

  @override
  List<Object?> get props => [
        id,
        kind,
        accountId,
        currency.code,
        amountMinor,
        destinationAccountId,
        destinationCurrency?.code,
        destinationAmountMinor,
        categoryId,
        clientId,
        note,
        occurredAt,
      ];
}
