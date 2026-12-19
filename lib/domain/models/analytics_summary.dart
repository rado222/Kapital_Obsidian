import 'package:equatable/equatable.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/budget.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';

class CategorySpendShare extends Equatable {
  const CategorySpendShare({
    required this.category,
    required this.amountInBase,
    required this.percentage,
    required this.transactionCount,
    this.transactions = const [],
  });

  final Category category;
  final Money amountInBase;
  final double percentage; // 0..100 for UI chart rendering only
  final int transactionCount;
  final List<FinancialTransaction> transactions;

  @override
  List<Object?> get props => [
        category.id,
        amountInBase,
        percentage,
        transactionCount,
        transactions,
      ];
}

class ClientIncomeShare extends Equatable {
  const ClientIncomeShare({
    required this.client,
    required this.amountInBase,
    required this.percentage,
    required this.paymentCount,
    required this.averageCheckInBase,
    this.transactions = const [],
    this.lastPaymentAt,
  });

  final Client client;
  final Money amountInBase;
  final double percentage; // 0..100 share of total income for UI charts
  final int paymentCount;
  final Money averageCheckInBase;
  final List<FinancialTransaction> transactions;
  final DateTime? lastPaymentAt;

  @override
  List<Object?> get props => [
        client.id,
        client.name,
        amountInBase,
        percentage,
        paymentCount,
        averageCheckInBase,
        transactions,
        lastPaymentAt,
      ];
}

class DailyCashflowPoint extends Equatable {
  const DailyCashflowPoint({
    required this.day,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final DateTime day;
  final int incomeMinor;
  final int expenseMinor;

  @override
  List<Object?> get props => [day, incomeMinor, expenseMinor];
}

class BudgetProgress extends Equatable {
  const BudgetProgress({
    required this.budget,
    required this.limitInBase,
    required this.spentInBase,
    required this.remainingInBase,
    required this.utilization,
    this.category,
  });

  final Budget budget;
  final Category? category;
  final Money limitInBase;
  final Money spentInBase;
  final Money remainingInBase;
  final double utilization; // 0.0 .. 1.0+

  bool get isExceeded => spentInBase.minorUnits > limitInBase.minorUnits;

  @override
  List<Object?> get props => [
        budget.id,
        limitInBase,
        spentInBase,
        remainingInBase,
        utilization,
      ];
}

class AccountFlowSummary extends Equatable {
  const AccountFlowSummary({
    required this.account,
    required this.incomeInBase,
    required this.expenseInBase,
    required this.netInBase,
    required this.incomeSharePercent,
    required this.transactionCount,
    this.transactions = const [],
  });

  final Account account;
  final Money incomeInBase;
  final Money expenseInBase;
  final Money netInBase;
  final double incomeSharePercent; // 0..100 share of period income
  final int transactionCount;
  final List<FinancialTransaction> transactions;

  @override
  List<Object?> get props => [
        account.id,
        incomeInBase,
        expenseInBase,
        netInBase,
        incomeSharePercent,
        transactionCount,
        transactions,
      ];
}

class AnalyticsSummary extends Equatable {
  const AnalyticsSummary({
    required this.totalNetWorth,
    required this.periodIncome,
    required this.periodExpense,
    required this.periodNetFlow,
    required this.averageDailyExpense,
    required this.savingsRatePercent,
    required this.expenseByCategory,
    required this.incomeByCategory,
    required this.dailyCashflow,
    required this.budgetStatuses,
    required this.pendingSyncCount,
    this.incomeByClient = const [],
    this.periodClientIncome,
    this.periodOtherIncome,
    this.periodIncomeTransactions = const [],
    this.flowByAccount = const [],
  });

  final Money totalNetWorth;
  final Money periodIncome;
  final Money periodExpense;
  final Money periodNetFlow;
  final Money averageDailyExpense;
  final double savingsRatePercent;
  final List<CategorySpendShare> expenseByCategory;
  final List<CategorySpendShare> incomeByCategory;
  final List<ClientIncomeShare> incomeByClient;
  final Money? periodClientIncome;
  final Money? periodOtherIncome;
  final List<FinancialTransaction> periodIncomeTransactions;
  final List<DailyCashflowPoint> dailyCashflow;
  final List<BudgetProgress> budgetStatuses;
  final List<AccountFlowSummary> flowByAccount;
  final int pendingSyncCount;

  Money get clientIncomeTotal =>
      periodClientIncome ?? Money.zero(periodIncome.currency);

  Money get otherIncomeTotal =>
      periodOtherIncome ?? (periodIncome - clientIncomeTotal);

  @override
  List<Object?> get props => [
        totalNetWorth,
        periodIncome,
        periodExpense,
        periodNetFlow,
        averageDailyExpense,
        savingsRatePercent,
        expenseByCategory,
        incomeByCategory,
        incomeByClient,
        periodClientIncome,
        periodOtherIncome,
        periodIncomeTransactions,
        dailyCashflow,
        budgetStatuses,
        flowByAccount,
        pendingSyncCount,
      ];
}
