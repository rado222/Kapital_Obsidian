import 'package:equatable/equatable.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';

class Budget extends Equatable {
  const Budget({
    required this.id,
    required this.limitAmountMinor,
    required this.currency,
    required this.carryOver,
    required this.updatedAt,
    this.categoryId,
  });

  final String id;
  final String? categoryId; // null = total monthly expense cap
  final int limitAmountMinor;
  final Currency currency;
  final bool carryOver;
  final DateTime updatedAt;

  Money get limit => Money(minorUnits: limitAmountMinor, currency: currency);

  @override
  List<Object?> get props => [
        id,
        categoryId,
        limitAmountMinor,
        currency.code,
        carryOver,
      ];
}
