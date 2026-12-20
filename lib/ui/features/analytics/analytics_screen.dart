import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/currency_switcher_sheet.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:kapital/ui/features/analytics/widgets/account_flow_card.dart';
import 'package:kapital/ui/features/analytics/widgets/analytics_drilldown_sheets.dart';
import 'package:kapital/ui/features/analytics/widgets/analytics_kpi_card.dart';
import 'package:kapital/ui/features/analytics/widgets/budget_limits_card.dart';
import 'package:kapital/ui/features/analytics/widgets/business_tax_card.dart';
import 'package:kapital/ui/features/analytics/widgets/cashflow_charts_card.dart';
import 'package:kapital/ui/features/analytics/widgets/category_breakdown_card.dart';
import 'package:kapital/ui/features/analytics/widgets/client_income_card.dart';

enum _AnalyticsPurposeFilter { all, personal, business }

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int _selectedSlice = -1;
  bool _showIncomeBreakdown = false;
  bool _clientPeriodAllTime = false;
  bool _showAllIncomeFeed = false;
  _AnalyticsPurposeFilter _selectedPurposeFilter =
      _AnalyticsPurposeFilter.all;

  AccountPurpose? get _selectedPurpose => switch (_selectedPurposeFilter) {
        _AnalyticsPurposeFilter.all => null,
        _AnalyticsPurposeFilter.personal => AccountPurpose.personal,
        _AnalyticsPurposeFilter.business => AccountPurpose.business,
      };

  @override
  Widget build(BuildContext context) {
    final summaryAsync = _selectedPurpose == null
        ? ref.watch(analyticsSummaryProvider)
        : ref.watch(analyticsSummaryForPurposeProvider(_selectedPurpose!));
    final allTimeClients = ref.watch(allTimeClientIncomeProvider);
    final selectedAllTimeClients = _selectedPurpose == null
        ? allTimeClients
        : ref.watch(allTimeClientIncomeForPurposeProvider(_selectedPurpose!));
    final periodScheduled = ref.watch(periodScheduledRevenueProvider);
    final allTimeScheduled = ref.watch(allTimeScheduledRevenueProvider);
    final prevTotals = ref.watch(previousMonthTotalsProvider);
    final allTransactions =
        ref.watch(allTransactionsForClientsProvider).value ??
            const <FinancialTransaction>[];
    final accountPurposes =
        ref.watch(accountPurposesProvider).value ??
            const <String, AccountPurpose>{};
    final allAccounts =
        ref.watch(allAccountsProvider).value ?? const <Account>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final clients = ref.watch(clientsProvider).value ?? const <Client>[];
    final baseCurrency =
        ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
    final selectedMonth = ref.watch(selectedMonthProvider);
    final privacyHidden = ref.watch(privacyModeProvider);
    final businessTaxSummary = ref.watch(businessTaxSummaryProvider);
    final monthLabel = DateFormat.yMMMM(context.dateLocale).format(selectedMonth);

    var previousIncome = prevTotals.income;
    var previousExpense = prevTotals.expense;
    if (_selectedPurpose != null) {
      final previousStart =
          DateTime(selectedMonth.year, selectedMonth.month - 1, 1);
      final currentStart =
          DateTime(selectedMonth.year, selectedMonth.month, 1);
      previousIncome = Money.zero(baseCurrency);
      previousExpense = Money.zero(baseCurrency);
      final rateTable = ref.watch(exchangeRateTableProvider);
      for (final transaction in allTransactions) {
        if (transaction.occurredAt.isBefore(previousStart) ||
            !transaction.occurredAt.isBefore(currentStart)) {
          continue;
        }
        if ((accountPurposes[transaction.accountId] ??
                AccountPurpose.personal) !=
            _selectedPurpose) {
          continue;
        }
        if (transaction.kind == TransactionKind.income) {
          previousIncome += rateTable.convert(transaction.amount, baseCurrency);
        } else if (transaction.kind == TransactionKind.expense) {
          previousExpense +=
              rateTable.convert(transaction.amount, baseCurrency);
        }
      }
    }

    final accountsMap = {for (final a in allAccounts) a.id: a};
    final categoriesMap = {for (final c in categories) c.id: c};
    final clientsMap = {for (final c in clients) c.id: c};

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.navAnalytics,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('Бюджеты', 'Budgets'),
            onPressed: () {
              HapticFeedback.selectionClick();
              context.push('/analytics/budgets');
            },
            icon: const Icon(Icons.track_changes_rounded, size: 20),
          ),
          SettingsActionButton(onTap: () => context.push('/settings')),
          CompactCurrencyChip(
            currency: baseCurrency,
            onTap: () => showCurrencySwitcherSheet(context),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: summaryAsync.when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: Text(
                '${context.tr('Ошибка аналитики', 'Analytics error')}: $e',
              ),
            ),
            data: (summary) {
              final shares = _showIncomeBreakdown
                  ? summary.incomeByCategory
                  : summary.expenseByCategory;
              final activeTotal = _showIncomeBreakdown
                  ? summary.periodIncome
                  : summary.periodExpense;
              final useAllTimeClients = _clientPeriodAllTime;
              final activeClientShares = useAllTimeClients
                  ? selectedAllTimeClients.clients
                  : summary.incomeByClient;
              final activeClientTotal = useAllTimeClients
                  ? selectedAllTimeClients.clientTotal
                  : summary.clientIncomeTotal;
              final activeOtherIncome = useAllTimeClients
                  ? selectedAllTimeClients.otherTotal
                  : summary.otherIncomeTotal;
              final activeTotalIncome = useAllTimeClients
                  ? selectedAllTimeClients.totalIncome
                  : summary.periodIncome;
              final activeIncomeTxs = useAllTimeClients
                  ? selectedAllTimeClients.incomeTransactions
                  : summary.periodIncomeTransactions;
              final activeScheduled = useAllTimeClients
                  ? allTimeScheduled
                  : periodScheduled;
              final nonClientIncomeTxs = activeIncomeTxs
                  .where((tx) => tx.clientId == null || tx.clientId!.isEmpty)
                  .toList();
              Money? overallBudgetLimit;
              for (final b in summary.budgetStatuses) {
                if (b.budget.categoryId == null) {
                  overallBudgetLimit = b.limitInBase;
                  break;
                }
              }
              final projectedMonthExpense = Money(
                minorUnits: summary.averageDailyExpense.minorUnits *
                    summary.dailyCashflow.length,
                currency: baseCurrency,
              );

              return ListView(
                physics: AppTheme.scrollPhysics,
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 112),
                children: [
                  SegmentedButton<_AnalyticsPurposeFilter>(
                    segments: [
                      ButtonSegment(
                        value: _AnalyticsPurposeFilter.all,
                        label: Text(context.tr('Все', 'All')),
                      ),
                      ButtonSegment(
                        value: _AnalyticsPurposeFilter.personal,
                        label: Text(context.tr('Личное', 'Personal')),
                        icon: const Icon(Icons.person_outline_rounded, size: 16),
                      ),
                      ButtonSegment(
                        value: _AnalyticsPurposeFilter.business,
                        label: Text(context.tr('Бизнес', 'Business')),
                        icon: const Icon(Icons.business_center_outlined, size: 16),
                      ),
                    ],
                    selected: {_selectedPurposeFilter},
                    onSelectionChanged: (selection) => setState(() {
                      _selectedPurposeFilter = selection.first;
                      _clientPeriodAllTime = false;
                      _selectedSlice = -1;
                    }),
                  ),
                  const SizedBox(height: 10),
                  AnalyticsKpiCard(
                    monthLabel: monthLabel,
                    summary: summary,
                    prevIncome: previousIncome,
                    prevExpense: previousExpense,
                    privacyHidden: privacyHidden,
                    onPrevMonth: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedSlice = -1);
                      ref.read(selectedMonthProvider.notifier).previousMonth();
                    },
                    onResetMonth: () {
                      setState(() => _selectedSlice = -1);
                      ref.read(selectedMonthProvider.notifier).resetToCurrent();
                    },
                    onNextMonth: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedSlice = -1);
                      ref.read(selectedMonthProvider.notifier).nextMonth();
                    },
                  ),
                  if (businessTaxSummary != null &&
                      (_selectedPurpose == AccountPurpose.business ||
                          (_selectedPurpose == null &&
                              (businessTaxSummary.grossRevenue.minorUnits > 0 ||
                                  businessTaxSummary
                                          .businessExpenses.minorUnits >
                                      0)))) ...[
                    const SizedBox(height: 12),
                    BusinessTaxCard(
                      summary: businessTaxSummary,
                      privacyHidden: privacyHidden,
                      onSelectTaxRateBps: (bps) => ref
                          .read(ledgerRepositoryProvider)
                          .setBusinessTaxRateBps(bps),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (_selectedPurpose != AccountPurpose.personal) ...[
                    ClientIncomeCard(
                      baseCurrency: baseCurrency,
                      allTimeMode: _clientPeriodAllTime,
                      clientShares: activeClientShares,
                      clientTotal: activeClientTotal,
                      otherIncome: activeOtherIncome,
                      totalIncome: activeTotalIncome,
                      nonClientIncomeTxs: nonClientIncomeTxs,
                      expectedScheduledTotal: activeScheduled.expectedTotal,
                      expectedScheduledCount: activeScheduled.count,
                      privacyHidden: privacyHidden,
                      onToggleAllTime: (v) =>
                          setState(() => _clientPeriodAllTime = v),
                      onTapClient: (share) {
                        if (_selectedPurpose != null) {
                          showTransactionsDrilldownSheet(
                            context,
                            title: share.client.name,
                            total: share.amountInBase,
                            transactions: share.transactions,
                            accountsMap: accountsMap,
                            categoriesMap: categoriesMap,
                            baseCurrency: baseCurrency,
                          );
                        } else {
                          showClientPaymentsSheet(
                            context,
                            ref,
                            share: share,
                            allTimeMode: _clientPeriodAllTime,
                            accountsMap: accountsMap,
                            baseCurrency: baseCurrency,
                          );
                        }
                      },
                      onTapOtherIncome: () =>
                          showTransactionsDrilldownSheet(
                        context,
                        title: context.tr(
                          'Прочие доходы (без клиента)',
                          'Other Income (no client)',
                        ),
                        total: activeOtherIncome,
                        transactions: nonClientIncomeTxs,
                        accountsMap: accountsMap,
                        categoriesMap: categoriesMap,
                        baseCurrency: baseCurrency,
                      ),
                    ),
                  ],
                  if (activeIncomeTxs.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    IncomeSourceLedgerCard(
                      incomeTransactions: activeIncomeTxs,
                      showAll: _showAllIncomeFeed,
                      clientsMap: clientsMap,
                      accountsMap: accountsMap,
                      categoriesMap: categoriesMap,
                      privacyHidden: privacyHidden,
                      onToggleShowAll: () => setState(
                        () => _showAllIncomeFeed = !_showAllIncomeFeed,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  CategoryBreakdownCard(
                    showIncomeBreakdown: _showIncomeBreakdown,
                    selectedSlice: _selectedSlice,
                    shares: shares,
                    activeTotal: activeTotal,
                    privacyHidden: privacyHidden,
                    onToggleIncome: (val) => setState(() {
                      _showIncomeBreakdown = val;
                      _selectedSlice = -1;
                    }),
                    onSelectSlice: (idx) =>
                        setState(() => _selectedSlice = idx),
                    onInspectShare: (share) => showTransactionsDrilldownSheet(
                      context,
                      title: localizedCategoryName(context, share.category),
                      total: share.amountInBase,
                      transactions: share.transactions,
                      accountsMap: accountsMap,
                      categoriesMap: categoriesMap,
                      baseCurrency: baseCurrency,
                    ),
                  ),
                  if (summary.flowByAccount.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    AccountFlowCard(
                      accountFlows: summary.flowByAccount,
                      privacyHidden: privacyHidden,
                      onInspectAccount: (flow) =>
                          showTransactionsDrilldownSheet(
                        context,
                        title: flow.account.name,
                        total: flow.netInBase,
                        transactions: flow.transactions,
                        accountsMap: accountsMap,
                        categoriesMap: categoriesMap,
                        baseCurrency: baseCurrency,
                      ),
                    ),
                  ],
                  if (_selectedPurpose == null ||
                      summary.budgetStatuses.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    BudgetLimitsCard(
                      budgetStatuses: summary.budgetStatuses,
                      projectedMonthExpense: projectedMonthExpense,
                      privacyHidden: privacyHidden,
                      onManageBudgets: () {
                        HapticFeedback.selectionClick();
                        context.push('/analytics/budgets');
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  CashflowChartsSection(
                    dailyCashflow: summary.dailyCashflow,
                    baseCurrency: baseCurrency,
                    averageDailyExpense: summary.averageDailyExpense,
                    overallBudgetLimit: overallBudgetLimit,
                    privacyHidden: privacyHidden,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
