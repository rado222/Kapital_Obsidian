import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/app/theme/card_skins.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/daily_task.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/domain/models/quick_note.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/apple_time_picker.dart';
import 'package:kapital/ui/core/currency_switcher_sheet.dart';
import 'package:kapital/ui/core/kapital_logo.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:kapital/ui/core/transaction_tile.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';
import 'package:kapital/ui/features/dashboard/widgets/account_purpose_summary_card.dart';
import 'package:kapital/ui/features/dashboard/widgets/hero_skin_picker_sheet.dart';
import 'package:kapital/ui/features/dashboard/widgets/quick_notes_card.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String? _selectedWalletFilterId;

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(analyticsSummaryProvider);
    final baseCurrency =
        ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final allAccounts =
        ref.watch(allAccountsProvider).value ?? const <Account>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final recentTx = ref.watch(periodTransactionsProvider).value ??
        const <FinancialTransaction>[];
    final allTx = ref.watch(allTransactionsForClientsProvider).value ??
        const <FinancialTransaction>[];
    final todayAppts = ref.watch(todayAppointmentsProvider).value ??
        const <ClientAppointment>[];
    final upcomingAll = ref.watch(upcomingAppointmentsProvider);
    final unpaidPast = ref.watch(unpaidPastAppointmentsProvider);
    final clientsList = ref.watch(clientsProvider).value ?? const <Client>[];
    final todayTasks =
        ref.watch(todayTasksProvider).value ?? const <DailyTask>[];
    final quickNotes =
        ref.watch(quickNotesProvider).value ?? const <QuickNote>[];
    final selectedMonth = ref.watch(selectedMonthProvider);
    final prevTotals = ref.watch(previousMonthTotalsProvider);
    final rateTable = ref.watch(exchangeRateTableProvider);
    final privacyHidden = ref.watch(privacyModeProvider);
    final accountSkins =
        ref.watch(accountSkinsProvider).value ?? const <String, String>{};
    final accountPurposes =
        ref.watch(accountPurposesProvider).value ?? const <String, AccountPurpose>{};
    final heroSkinRaw = accountSkins[CardSkinCatalog.heroSkinKey];
    final theme = Theme.of(context);

    final accountsMap = {for (final a in allAccounts) a.id: a};
    final categoriesMap = {for (final c in categories) c.id: c};
    final clientsMap = {for (final c in clientsList) c.id: c};
    final dateLoc = context.dateLocale;
    final monthLabel = DateFormat.yMMMM(dateLoc).format(selectedMonth);
    final activeWalletFilter = _selectedWalletFilterId != null &&
            accounts.any((a) => a.id == _selectedWalletFilterId)
        ? _selectedWalletFilterId
        : null;
    final filteredRecentTx = activeWalletFilter == null
        ? recentTx
        : recentTx
            .where(
              (tx) =>
                  tx.accountId == activeWalletFilter ||
                  tx.destinationAccountId == activeWalletFilter,
            )
            .toList();
    final pendingTasksCount = todayTasks.where((t) => !t.isCompleted).length;
    final upcomingTodayAppts = todayAppts
        .where((a) => a.status == AppointmentStatus.scheduled)
        .length;
    final nextUpcomingAppt = upcomingAll.firstOrNull;
    final nextUpcomingText = nextUpcomingAppt == null
        ? null
        : '${clientsMap[nextUpcomingAppt.clientId]?.name ?? context.tr('Клиент', 'Client')} • ${FriendlyTime.formatDateTime(context, nextUpcomingAppt.scheduledAt)}';

    var personalBalance = Money.zero(baseCurrency);
    var businessBalance = Money.zero(baseCurrency);
    for (final account in accounts) {
      if (!account.includeInTotal) continue;
      final converted = rateTable.convert(account.balance, baseCurrency);
      if ((accountPurposes[account.id] ?? AccountPurpose.personal) ==
          AccountPurpose.business) {
        businessBalance += converted;
      } else {
        personalBalance += converted;
      }
    }

    var personalIncome = Money.zero(baseCurrency);
    var personalExpense = Money.zero(baseCurrency);
    var businessIncome = Money.zero(baseCurrency);
    var businessExpense = Money.zero(baseCurrency);
    for (final transaction in recentTx) {
      if (transaction.kind == TransactionKind.transfer) continue;
      final converted = rateTable.convert(transaction.amount, baseCurrency);
      final isBusiness =
          (accountPurposes[transaction.accountId] ?? AccountPurpose.personal) ==
              AccountPurpose.business;
      if (isBusiness) {
        if (transaction.kind == TransactionKind.income) {
          businessIncome += converted;
        } else {
          businessExpense += converted;
        }
      } else {
        if (transaction.kind == TransactionKind.income) {
          personalIncome += converted;
        } else {
          personalExpense += converted;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const KapitalPrismLogo(size: 28),
            const SizedBox(width: 9),
            Text(
              context.l10n.appTitle,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: context.tr('Заметки', 'Notes'),
            onPressed: () {
              HapticFeedback.selectionClick();
              context.push('/notes');
            },
            icon: const Icon(Icons.edit_note_rounded, size: 21),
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
            error: (err, _) => Center(
              child: Text('${context.tr('Ошибка загрузки', 'Load error')}: $err'),
            ),
            data: (summary) {
              return ListView(
                physics: AppTheme.scrollPhysics,
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 104),
                children: [
                  NetWorthHeroCard(
                    baseCurrency: baseCurrency,
                    summary: summary,
                    privacyHidden: privacyHidden,
                    skin: CardSkinCatalog.byId(heroSkinRaw),
                    customSkinPath: CardSkinCatalog.customFilePath(heroSkinRaw),
                    onCustomizeSkin: () => showHeroSkinPickerSheet(
                      context,
                      baseCurrency: baseCurrency,
                      summary: summary,
                      privacyHidden: privacyHidden,
                      currentSkinId: heroSkinRaw,
                    ),
                    onTogglePrivacy: () =>
                        ref.read(privacyModeProvider.notifier).toggle(),
                  ),
                  if (unpaidPast.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    UnpaidVisitsBanner(
                      unpaidPast: unpaidPast,
                      clientsMap: clientsMap,
                    ),
                  ],
                  if (accounts.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 6),
                      child: Text(
                        context.tr('Кошельки и банки', 'Wallets & Banks'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    WalletStripCarousel(
                      accounts: accounts,
                      baseCurrency: baseCurrency,
                      rateTable: rateTable,
                      privacyHidden: privacyHidden,
                      accountSkins: accountSkins,
                    ),
                  ],
                  const SizedBox(height: 10),
                  AccountPurposeSummaryCard(
                    monthLabel: monthLabel,
                    personalBalance: personalBalance,
                    businessBalance: businessBalance,
                    personalIncome: personalIncome,
                    personalExpense: personalExpense,
                    businessIncome: businessIncome,
                    businessExpense: businessExpense,
                    privacyHidden: privacyHidden,
                  ),
                  const SizedBox(height: 8),
                  PeriodCashflowCard(
                    monthLabel: monthLabel,
                    selectedMonth: selectedMonth,
                    summary: summary,
                    prevIncome: prevTotals.income,
                    prevExpense: prevTotals.expense,
                    privacyHidden: privacyHidden,
                    onTapAnalytics: () => context.go('/analytics'),
                    onPrevMonth: () {
                      HapticFeedback.selectionClick();
                      ref.read(selectedMonthProvider.notifier).previousMonth();
                    },
                    onResetMonth: () =>
                        ref.read(selectedMonthProvider.notifier).resetToCurrent(),
                    onNextMonth: () {
                      HapticFeedback.selectionClick();
                      ref.read(selectedMonthProvider.notifier).nextMonth();
                    },
                  ),
                  const SizedBox(height: 8),
                  TodayPlanSummaryCard(
                    nextUpcomingText: nextUpcomingText,
                    upcomingCount: upcomingAll.length,
                    upcomingTodayAppts: upcomingTodayAppts,
                    pendingTasksCount: pendingTasksCount,
                  ),
                  const SizedBox(height: 8),
                  QuickNotesOverviewCard(notes: quickNotes),
                  if (allTx.isEmpty && clientsList.isEmpty) ...[
                    const SizedBox(height: 8),
                    QuickStartCard(accounts: accounts),
                  ],
                  const SizedBox(height: 12),
                  if (accounts.length > 1) ...[
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            selected: activeWalletFilter == null,
                            label: Text(context.tr('Все карты', 'All wallets')),
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedWalletFilterId = null);
                            },
                          ),
                          for (final acc in accounts) ...[
                            const SizedBox(width: 8),
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              selected: activeWalletFilter == acc.id,
                              avatar: CircleAvatar(
                                backgroundColor: Color(acc.colorArgb),
                                radius: 6,
                              ),
                              label: Text(acc.name),
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setState(
                                  () => _selectedWalletFilterId =
                                      activeWalletFilter == acc.id
                                          ? null
                                          : acc.id,
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  InsetGroupedSection(
                    header: activeWalletFilter == null
                        ? '${context.l10n.navTransactions} ($monthLabel)'
                        : '${accountsMap[activeWalletFilter]?.name ?? ''} • $monthLabel',
                    trailing: TextButton(
                      onPressed: () => context.push(
                        activeWalletFilter == null
                            ? '/overview/transactions'
                            : '/overview/transactions?accountId=$activeWalletFilter',
                      ),
                      child: Text('${context.tr('Все', 'All')} →'),
                    ),
                    children: filteredRecentTx.isEmpty
                        ? [
                            Padding(
                              padding: const EdgeInsets.all(18),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.insights_rounded,
                                    size: 26,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      activeWalletFilter == null
                                          ? context.tr(
                                              'Операций за период нет — нажмите «Расход» или «+» для добавления.',
                                              'No entries for this period — tap Expense or + to add one.',
                                            )
                                          : context.tr(
                                              'По этой карте за месяц операций пока нет.',
                                              'No transactions on this wallet this month.',
                                            ),
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ]
                        : [
                            for (final tx in filteredRecentTx.take(10))
                              TransactionTile(
                                transaction: tx,
                                accountsMap: accountsMap,
                                categoriesMap: categoriesMap,
                                baseCurrency: baseCurrency,
                              ),
                          ],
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
