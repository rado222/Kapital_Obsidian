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
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/currency_switcher_sheet.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:kapital/ui/features/analytics/widgets/account_flow_card.dart';
import 'package:kapital/ui/features/analytics/widgets/analytics_drilldown_sheets.dart';
import 'package:kapital/ui/features/analytics/widgets/analytics_kpi_card.dart';
import 'package:kapital/ui/features/analytics/widgets/budget_limits_card.dart';
import 'package:kapital/ui/features/analytics/widgets/cashflow_charts_card.dart';
import 'package:kapital/ui/features/analytics/widgets/category_breakdown_card.dart';
import 'package:kapital/ui/features/analytics/widgets/client_income_card.dart';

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

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(analyticsSummaryProvider);
    final allTimeClients = ref.watch(allTimeClientIncomeProvider);
    final periodScheduled = ref.watch(periodScheduledRevenueProvider);
    final allTimeScheduled = ref.watch(allTimeScheduledRevenueProvider);
    final prevTotals = ref.watch(previousMonthTotalsProvider);
    final allAccounts =
        ref.watch(allAccountsProvider).value ?? const <Account>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final clients = ref.watch(clientsProvider).value ?? const <Client>[];
    final baseCurrency =
        ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
    final selectedMonth = ref.watch(selectedMonthProvider);
    final privacyHidden = ref.watch(privacyModeProvider);
    final monthLabel = DateFormat.yMMMM(context.dateLocale).format(selectedMonth);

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
              final activeClientShares = _clientPeriodAllTime
                  ? allTimeClients.clients
                  : summary.incomeByClient;
              final activeClientTotal = _clientPeriodAllTime
                  ? allTimeClients.clientTotal
                  : summary.clientIncomeTotal;
              final activeOtherIncome = _clientPeriodAllTime
                  ? allTimeClients.otherTotal
                  : summary.otherIncomeTotal;
              final activeTotalIncome = _clientPeriodAllTime
                  ? allTimeClients.totalIncome
                  : summary.periodIncome;
              final activeIncomeTxs = _clientPeriodAllTime
                  ? allTimeClients.incomeTransactions
                  : summary.periodIncomeTransactions;
              final activeScheduled =
                  _clientPeriodAllTime ? allTimeScheduled : periodScheduled;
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
                  AnalyticsKpiCard(
                    monthLabel: monthLabel,
                    summary: summary,
                    prevIncome: prevTotals.income,
                    prevExpense: prevTotals.expense,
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
                  const SizedBox(height: 12),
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
                    onTapClient: (share) => showClientPaymentsSheet(
                      context,
                      ref,
                      share: share,
                      allTimeMode: _clientPeriodAllTime,
                      accountsMap: accountsMap,
                      baseCurrency: baseCurrency,
                    ),
                    onTapOtherIncome: () => showTransactionsDrilldownSheet(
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
