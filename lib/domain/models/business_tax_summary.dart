import 'package:equatable/equatable.dart';
import 'package:kapital/core/money/money.dart';

/// Immutable business net-profit and self-employed tax estimate using integer
/// basis points (`400` = 4%, `600` = 6%) and `Money` minor units.
class BusinessTaxSummary extends Equatable {
  const BusinessTaxSummary({
    required this.grossRevenue,
    required this.businessExpenses,
    required this.taxRateBps,
    required this.estimatedTax,
    required this.netProfitBeforeTax,
    required this.netProfitAfterTax,
  });

  final Money grossRevenue;
  final Money businessExpenses;

  /// Tax rate in basis points (e.g., `0` = 0%, `400` = 4%, `600` = 6%).
  final int taxRateBps;
  final Money estimatedTax;
  final Money netProfitBeforeTax;
  final Money netProfitAfterTax;

  String get formattedRatePercent {
    if (taxRateBps % 100 == 0) {
      return '${taxRateBps ~/ 100}%';
    }
    final whole = taxRateBps ~/ 100;
    final frac = (taxRateBps % 100).toString().padLeft(2, '0');
    return '$whole.$frac%';
  }

  @override
  List<Object?> get props => [
        grossRevenue,
        businessExpenses,
        taxRateBps,
        estimatedTax,
        netProfitBeforeTax,
        netProfitAfterTax,
      ];
}

/// Scope of a monthly spending budget (all accounts, personal only, or business only).
enum BudgetScope {
  all('all'),
  personal('personal'),
  business('business');

  const BudgetScope(this.storageKey);

  final String storageKey;

  static BudgetScope fromKey(String? key) {
    return switch (key) {
      'personal' => BudgetScope.personal,
      'business' => BudgetScope.business,
      _ => BudgetScope.all,
    };
  }
}

/// Computes integer-exact business net profit and tax reserve from business totals.
class ComputeBusinessTaxUseCase {
  const ComputeBusinessTaxUseCase();

  /// Supported preset self-employed tax rates in basis points.
  static const List<int> presetRatesBps = [0, 400, 600, 1300];

  BusinessTaxSummary execute({
    required Money grossRevenue,
    required Money businessExpenses,
    required int taxRateBps,
  }) {
    final safeRateBps = taxRateBps.clamp(0, 5000);
    final taxableMinor = grossRevenue.minorUnits > 0 ? grossRevenue.minorUnits : 0;
    // Half-up integer rounding in basis points (10 000 bps = 100%).
    final taxMinor = (taxableMinor * safeRateBps + 5000) ~/ 10000;
    final estimatedTax = Money(
      minorUnits: taxMinor,
      currency: grossRevenue.currency,
    );
    final netBeforeTax = grossRevenue - businessExpenses;
    final netAfterTax = netBeforeTax - estimatedTax;

    return BusinessTaxSummary(
      grossRevenue: grossRevenue,
      businessExpenses: businessExpenses,
      taxRateBps: safeRateBps,
      estimatedTax: estimatedTax,
      netProfitBeforeTax: netBeforeTax,
      netProfitAfterTax: netAfterTax,
    );
  }
}
