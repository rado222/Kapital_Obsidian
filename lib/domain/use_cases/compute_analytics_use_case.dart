import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/exchange_rate.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/analytics_summary.dart';
import 'package:kapital/domain/models/budget.dart';
import 'package:kapital/domain/models/business_tax_summary.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';

typedef ClientIncomeBreakdown = ({
  List<ClientIncomeShare> clients,
  Money clientTotal,
  Money otherTotal,
  Money totalIncome,
  List<FinancialTransaction> incomeTransactions,
});

/// Pure domain calculator aggregating multi-currency accounts, transactions, clients,
/// and budgets into the user's chosen [baseCurrency] using exact [ExchangeRateTable] conversions.
class ComputeAnalyticsUseCase {
  const ComputeAnalyticsUseCase();

  /// Computes per-client income attribution and non-client income across [transactions].
  ClientIncomeBreakdown computeClientIncomeBreakdown({
    required Currency baseCurrency,
    required ExchangeRateTable rateTable,
    required List<FinancialTransaction> transactions,
    required List<Client> clients,
  }) {
    final clientMap = {for (final c in clients) c.id: c};
    final minorByClient = <String, int>{};
    final txByClient = <String, List<FinancialTransaction>>{};
    final incomeTxs = <FinancialTransaction>[];
    var totalIncomeMinor = 0;
    var clientTotalMinor = 0;

    for (final tx in transactions) {
      if (tx.kind != TransactionKind.income) continue;
      incomeTxs.add(tx);
      final convertedMinor = rateTable.convert(tx.amount, baseCurrency).minorUnits;
      totalIncomeMinor += convertedMinor;

      final cid = tx.clientId;
      if (cid != null && cid.isNotEmpty) {
        clientTotalMinor += convertedMinor;
        minorByClient[cid] = (minorByClient[cid] ?? 0) + convertedMinor;
        (txByClient[cid] ??= []).add(tx);
      }
    }

    incomeTxs.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

    final shares = minorByClient.entries.map((entry) {
      final clientTxs = [...?txByClient[entry.key]]
        ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
      final existingClient = clientMap[entry.key];
      final resolvedClient = existingClient ??
          _fallbackClient(entry.key, clientTxs.firstOrNull);
      final count = clientTxs.length;
      final pct = totalIncomeMinor > 0
          ? (entry.value / totalIncomeMinor) * 100.0
          : 0.0;

      return ClientIncomeShare(
        client: resolvedClient,
        amountInBase: Money(minorUnits: entry.value, currency: baseCurrency),
        percentage: pct,
        paymentCount: count,
        averageCheckInBase: Money(
          minorUnits: count > 0 ? entry.value ~/ count : 0,
          currency: baseCurrency,
        ),
        transactions: clientTxs,
        lastPaymentAt: clientTxs.firstOrNull?.occurredAt,
      );
    }).toList()
      ..sort(
        (a, b) =>
            b.amountInBase.minorUnits.compareTo(a.amountInBase.minorUnits),
      );

    final totalMoney = Money(minorUnits: totalIncomeMinor, currency: baseCurrency);
    final clientMoney = Money(minorUnits: clientTotalMinor, currency: baseCurrency);
    final otherMoney =
        Money(minorUnits: totalIncomeMinor - clientTotalMinor, currency: baseCurrency);

    return (
      clients: shares,
      clientTotal: clientMoney,
      otherTotal: otherMoney,
      totalIncome: totalMoney,
      incomeTransactions: incomeTxs,
    );
  }

  Client _fallbackClient(String id, FinancialTransaction? sampleTx) {
    final note = sampleTx?.note?.trim();
    final inferredName = (note != null && note.contains('—'))
        ? note.split('—').first.trim()
        : null;
    final stamp = sampleTx?.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return Client(
      id: id,
      name: (inferredName != null && inferredName.isNotEmpty)
          ? inferredName
          : 'Клиент',
      colorArgb: 0xFF0D9488,
      createdAt: stamp,
      updatedAt: stamp,
    );
  }

  AnalyticsSummary execute({
    required Currency baseCurrency,
    required ExchangeRateTable rateTable,
    required List<Account> accounts,
    required List<Category> categories,
    required List<FinancialTransaction> periodTransactions,
    required List<Budget> budgets,
    required DateTime periodStart,
    required DateTime periodEnd,
    required int pendingSyncCount,
    List<Client> clients = const [],
    Map<String, AccountPurpose> accountPurposes = const {},
    Map<String, BudgetScope> budgetScopes = const {},
  }) {
    var totalNetWorth = Money.zero(baseCurrency);
    for (final account in accounts) {
      if (!account.isArchived && account.includeInTotal) {
        totalNetWorth += rateTable.convert(account.balance, baseCurrency);
      }
    }

    final categoryMap = {for (final c in categories) c.id: c};
    final accountMap = {for (final a in accounts) a.id: a};
    var periodIncome = Money.zero(baseCurrency);
    var periodExpense = Money.zero(baseCurrency);

    final spendByCatMinor = <String, int>{};
    final personalSpendByCatMinor = <String, int>{};
    final businessSpendByCatMinor = <String, int>{};
    var personalTotalExpenseMinor = 0;
    var businessTotalExpenseMinor = 0;
    final expTxByCat = <String, List<FinancialTransaction>>{};
    final incomeByCatMinor = <String, int>{};
    final incTxByCat = <String, List<FinancialTransaction>>{};
    final incomeByAccMinor = <String, int>{};
    final expenseByAccMinor = <String, int>{};
    final txByAcc = <String, List<FinancialTransaction>>{};
    final dailyIncome = <DateTime, int>{};
    final dailyExpense = <DateTime, int>{};

    for (final tx in periodTransactions) {
      if (tx.kind == TransactionKind.transfer) {
        continue;
      }

      final converted = rateTable.convert(tx.amount, baseCurrency);
      final dayKey = DateTime(
        tx.occurredAt.year,
        tx.occurredAt.month,
        tx.occurredAt.day,
      );
      final catId = tx.categoryId ?? 'uncategorized';
      (txByAcc[tx.accountId] ??= []).add(tx);

      if (tx.kind == TransactionKind.income) {
        periodIncome += converted;
        dailyIncome[dayKey] = (dailyIncome[dayKey] ?? 0) + converted.minorUnits;
        incomeByCatMinor[catId] =
            (incomeByCatMinor[catId] ?? 0) + converted.minorUnits;
        (incTxByCat[catId] ??= []).add(tx);
        incomeByAccMinor[tx.accountId] =
            (incomeByAccMinor[tx.accountId] ?? 0) + converted.minorUnits;
      } else if (tx.kind == TransactionKind.expense) {
        periodExpense += converted;
        dailyExpense[dayKey] =
            (dailyExpense[dayKey] ?? 0) + converted.minorUnits;
        spendByCatMinor[catId] =
            (spendByCatMinor[catId] ?? 0) + converted.minorUnits;
        final purpose = accountPurposes[tx.accountId] ?? AccountPurpose.personal;
        if (purpose == AccountPurpose.business) {
          businessTotalExpenseMinor += converted.minorUnits;
          businessSpendByCatMinor[catId] =
              (businessSpendByCatMinor[catId] ?? 0) + converted.minorUnits;
        } else {
          personalTotalExpenseMinor += converted.minorUnits;
          personalSpendByCatMinor[catId] =
              (personalSpendByCatMinor[catId] ?? 0) + converted.minorUnits;
        }
        (expTxByCat[catId] ??= []).add(tx);
        expenseByAccMinor[tx.accountId] =
            (expenseByAccMinor[tx.accountId] ?? 0) + converted.minorUnits;
      }
    }

    final periodNetFlow = periodIncome - periodExpense;
    final savingsRatePercent = periodIncome.minorUnits > 0
        ? ((periodNetFlow.minorUnits / periodIncome.minorUnits) * 100.0)
            .clamp(-999.0, 100.0)
        : 0.0;

    final startDay = DateTime(
      periodStart.year,
      periodStart.month,
      periodStart.day,
    );
    final endDay = DateTime(periodEnd.year, periodEnd.month, periodEnd.day);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final effectiveEnd = today.isBefore(endDay) && !today.isBefore(startDay)
        ? today
        : endDay;
    final elapsedDays =
        (effectiveEnd.difference(startDay).inDays + 1).clamp(1, 366);
    final averageDailyExpense = Money(
      minorUnits: periodExpense.minorUnits ~/ elapsedDays,
      currency: baseCurrency,
    );

    const fallbackExpenseCat = Category(
      id: 'uncategorized',
      name: 'Прочее',
      kind: CategoryKind.expense,
      iconKey: 'more',
      colorArgb: 0xFF78909C,
      isSystem: true,
      isArchived: false,
      sortOrder: 999,
    );

    const fallbackIncomeCat = Category(
      id: 'uncategorized_inc',
      name: 'Прочие доходы',
      kind: CategoryKind.income,
      iconKey: 'business',
      colorArgb: 0xFF0D9488,
      isSystem: true,
      isArchived: false,
      sortOrder: 999,
    );

    List<CategorySpendShare> buildCategoryShares(
      Map<String, int> totals,
      Map<String, List<FinancialTransaction>> txMap,
      int grandTotalMinor,
      Category fallback,
    ) {
      return totals.entries.map((entry) {
        final cat = categoryMap[entry.key] ?? fallback;
        final txs = [...?txMap[entry.key]]
          ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
        final pct =
            grandTotalMinor > 0 ? (entry.value / grandTotalMinor) * 100.0 : 0.0;
        return CategorySpendShare(
          category: cat,
          amountInBase: Money(minorUnits: entry.value, currency: baseCurrency),
          percentage: pct,
          transactionCount: txs.length,
          transactions: txs,
        );
      }).toList()
        ..sort(
          (a, b) =>
              b.amountInBase.minorUnits.compareTo(a.amountInBase.minorUnits),
        );
    }

    final totalExpenseMinor = periodExpense.minorUnits;
    final expenseShares = buildCategoryShares(
      spendByCatMinor,
      expTxByCat,
      totalExpenseMinor,
      fallbackExpenseCat,
    );

    final totalIncomeMinor = periodIncome.minorUnits;
    final incomeShares = buildCategoryShares(
      incomeByCatMinor,
      incTxByCat,
      totalIncomeMinor,
      fallbackIncomeCat,
    );

    final clientBreakdown = computeClientIncomeBreakdown(
      baseCurrency: baseCurrency,
      rateTable: rateTable,
      transactions: periodTransactions,
      clients: clients,
    );

    final dailyPoints = <DailyCashflowPoint>[];
    var cursor = startDay;
    while (!cursor.isAfter(endDay)) {
      dailyPoints.add(
        DailyCashflowPoint(
          day: cursor,
          incomeMinor: dailyIncome[cursor] ?? 0,
          expenseMinor: dailyExpense[cursor] ?? 0,
        ),
      );
      cursor = DateTime(cursor.year, cursor.month, cursor.day + 1);
    }

    final budgetStatuses = budgets.map((budget) {
      final limitInBase = rateTable.convert(budget.limit, baseCurrency);
      final scope = budgetScopes[budget.id] ?? BudgetScope.all;
      final int spentMinor;
      switch (scope) {
        case BudgetScope.all:
          spentMinor = budget.categoryId == null
              ? totalExpenseMinor
              : (spendByCatMinor[budget.categoryId] ?? 0);
        case BudgetScope.personal:
          spentMinor = budget.categoryId == null
              ? personalTotalExpenseMinor
              : (personalSpendByCatMinor[budget.categoryId] ?? 0);
        case BudgetScope.business:
          spentMinor = budget.categoryId == null
              ? businessTotalExpenseMinor
              : (businessSpendByCatMinor[budget.categoryId] ?? 0);
      }
      final spentInBase = Money(minorUnits: spentMinor, currency: baseCurrency);
      final remainingInBase = limitInBase - spentInBase;
      final utilization = limitInBase.minorUnits > 0
          ? spentInBase.minorUnits / limitInBase.minorUnits
          : 0.0;

      return BudgetProgress(
        budget: budget,
        category:
            budget.categoryId == null ? null : categoryMap[budget.categoryId],
        limitInBase: limitInBase,
        spentInBase: spentInBase,
        remainingInBase: remainingInBase,
        utilization: utilization,
      );
    }).toList()
      ..sort((a, b) => b.utilization.compareTo(a.utilization));

    final flowByAccount = <AccountFlowSummary>[];
    for (final entry in txByAcc.entries) {
      final acc = accountMap[entry.key];
      if (acc == null) continue;
      final accInc = incomeByAccMinor[entry.key] ?? 0;
      final accExp = expenseByAccMinor[entry.key] ?? 0;
      final accTxs = [...entry.value]
        ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
      final sharePct = totalIncomeMinor > 0
          ? (accInc / totalIncomeMinor) * 100.0
          : 0.0;
      flowByAccount.add(
        AccountFlowSummary(
          account: acc,
          incomeInBase: Money(minorUnits: accInc, currency: baseCurrency),
          expenseInBase: Money(minorUnits: accExp, currency: baseCurrency),
          netInBase: Money(minorUnits: accInc - accExp, currency: baseCurrency),
          incomeSharePercent: sharePct,
          transactionCount: accTxs.length,
          transactions: accTxs,
        ),
      );
    }
    flowByAccount.sort((a, b) {
      final turnA = a.incomeInBase.minorUnits + a.expenseInBase.minorUnits;
      final turnB = b.incomeInBase.minorUnits + b.expenseInBase.minorUnits;
      return turnB.compareTo(turnA);
    });

    return AnalyticsSummary(
      totalNetWorth: totalNetWorth,
      periodIncome: periodIncome,
      periodExpense: periodExpense,
      periodNetFlow: periodNetFlow,
      averageDailyExpense: averageDailyExpense,
      savingsRatePercent: savingsRatePercent,
      expenseByCategory: expenseShares,
      incomeByCategory: incomeShares,
      incomeByClient: clientBreakdown.clients,
      periodClientIncome: clientBreakdown.clientTotal,
      periodOtherIncome: clientBreakdown.otherTotal,
      periodIncomeTransactions: clientBreakdown.incomeTransactions,
      dailyCashflow: dailyPoints,
      budgetStatuses: budgetStatuses,
      flowByAccount: flowByAccount,
      pendingSyncCount: pendingSyncCount,
    );
  }
}
