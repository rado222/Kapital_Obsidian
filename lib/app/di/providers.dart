import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/exchange_rate.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/data/local/app_database.dart';
import 'package:kapital/data/local/app_lock_service.dart';
import 'package:kapital/data/local/appointment_reminder_service.dart';
import 'package:kapital/data/local/backup_file_service.dart';
import 'package:kapital/data/local/tax_report_export_service.dart';
import 'package:kapital/data/remote/cloud_sync_service.dart';
import 'package:kapital/data/repositories/drift_ledger_repository.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/analytics_summary.dart';
import 'package:kapital/domain/models/backup_preview.dart';
import 'package:kapital/domain/models/budget.dart';
import 'package:kapital/domain/models/business_tax_summary.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/cloud_sync_state.dart';
import 'package:kapital/domain/models/daily_task.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/domain/models/quick_note.dart';
import 'package:kapital/domain/models/work_schedule.dart';
import 'package:kapital/domain/repositories/ledger_repository.dart';
import 'package:kapital/domain/use_cases/compute_analytics_use_case.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final ledgerRepositoryProvider = Provider<LedgerRepository>((ref) {
  return DriftLedgerRepository(ref.watch(appDatabaseProvider));
});

final backupFileServiceProvider = Provider<BackupFileService>((ref) {
  return BackupFileService();
});

final taxReportExportServiceProvider = Provider<TaxReportExportService>((ref) {
  return TaxReportExportService();
});

final appointmentReminderServiceProvider =
    Provider<AppointmentReminderService>((ref) {
  return AppointmentReminderService();
});

final appLockServiceProvider = Provider<AppLockService>((ref) {
  return AppLockService();
});

final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  return CloudSyncService(
    repository: ref.watch(ledgerRepositoryProvider),
    backupFileService: ref.watch(backupFileServiceProvider),
  );
});

final preRestoreBackupInfoProvider =
    FutureProvider<PreRestoreBackupInfo?>((ref) {
  return ref.watch(backupFileServiceProvider).getPreRestoreBackupInfo();
});

final baseCurrencyProvider = StreamProvider<Currency>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchBaseCurrency();
});

final localeCodeProvider = StreamProvider<String>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchLocaleCode();
});

final themeModeCodeProvider = StreamProvider<String>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchThemeModeCode();
});

final themePresetCodeProvider = StreamProvider<String>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchThemePresetCode();
});

final themePresetProvider = Provider<AppThemePreset>((ref) {
  return AppThemePreset.fromKey(ref.watch(themePresetCodeProvider).value);
});

final privacyModeSettingProvider = StreamProvider<bool>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchPrivacyMode();
});

final appLockEnabledProvider = StreamProvider<bool>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchAppLockEnabled();
});

final accountSkinsProvider = StreamProvider<Map<String, String>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchAccountSkins();
});

final accountPurposesProvider =
    StreamProvider<Map<String, AccountPurpose>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchAccountPurposes();
});

final budgetScopesProvider = StreamProvider<Map<String, BudgetScope>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchBudgetScopes();
});

final businessTaxRateBpsProvider = StreamProvider<int>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchBusinessTaxRateBps();
});

final appointmentReminderMinutesProvider = StreamProvider<int>((ref) {
  return ref
      .watch(ledgerRepositoryProvider)
      .watchAppointmentReminderMinutes();
});

final onboardingSeenProvider = StreamProvider<bool>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchOnboardingSeen();
});

final appLocaleProvider = Provider<Locale>((ref) {
  final code = ref.watch(localeCodeProvider).value ?? 'ru';
  return Locale(code == 'en' ? 'en' : 'ru');
});

final workScheduleProvider = StreamProvider<WorkScheduleConfig>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchWorkSchedule();
});

final exchangeRatesProvider = StreamProvider<List<ExchangeRate>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchExchangeRates();
});

final exchangeRateTableProvider = Provider<ExchangeRateTable>((ref) {
  final rates = ref.watch(exchangeRatesProvider).value ?? const <ExchangeRate>[];
  return ExchangeRateTable(rates);
});

final accountsProvider = StreamProvider<List<Account>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchAccounts();
});

final allAccountsProvider = StreamProvider<List<Account>>((ref) {
  return ref
      .watch(ledgerRepositoryProvider)
      .watchAccounts(includeArchived: true);
});

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchCategories();
});

final budgetsProvider = StreamProvider<List<Budget>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchBudgets();
});

final clientsProvider = StreamProvider<List<Client>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchClients();
});

final servicesProvider = StreamProvider<List<ServiceOffering>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchServices();
});

final quickNotesProvider = StreamProvider<List<QuickNote>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchQuickNotes();
});

final allAppointmentsProvider =
    StreamProvider<List<ClientAppointment>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchAppointments();
});

class CurrentDayNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Refreshes today's date boundary when the app resumes after midnight.
  void refreshIfChanged() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (today != state) {
      state = today;
    }
  }
}

final currentDayProvider = NotifierProvider<CurrentDayNotifier, DateTime>(
  CurrentDayNotifier.new,
);

/// Chronological feed of all active scheduled appointments (from start of today onward).
final upcomingAppointmentsProvider = Provider<List<ClientAppointment>>((ref) {
  final all = ref.watch(allAppointmentsProvider).value ?? const <ClientAppointment>[];
  final todayStart = ref.watch(currentDayProvider);
  final list = all
      .where(
        (a) =>
            a.status == AppointmentStatus.scheduled &&
            !a.scheduledAt.isBefore(todayStart),
      )
      .toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  return list;
});

final allTransactionsForClientsProvider =
    StreamProvider<List<FinancialTransaction>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchTransactions();
});

final pendingSyncCountProvider = StreamProvider<int>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchPendingSyncCount();
});

class SelectedMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  void previousMonth() {
    state = DateTime(state.year, state.month - 1);
  }

  void nextMonth() {
    state = DateTime(state.year, state.month + 1);
  }

  void resetToCurrent() {
    final now = DateTime.now();
    state = DateTime(now.year, now.month);
  }
}

final selectedMonthProvider =
    NotifierProvider<SelectedMonthNotifier, DateTime>(
  SelectedMonthNotifier.new,
);

class SelectedPlannerDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void selectDay(DateTime day) {
    state = DateTime(day.year, day.month, day.day);
  }
}

final selectedPlannerDateProvider =
    NotifierProvider<SelectedPlannerDateNotifier, DateTime>(
  SelectedPlannerDateNotifier.new,
);

final plannerDayAppointmentsProvider =
    StreamProvider<List<ClientAppointment>>((ref) {
  final day = ref.watch(selectedPlannerDateProvider);
  final start = DateTime(day.year, day.month, day.day);
  final next = DateTime(day.year, day.month, day.day + 1);
  return ref.watch(ledgerRepositoryProvider).watchAppointments(
        from: start,
        toExclusive: next,
      );
});

final plannerDayTasksProvider = StreamProvider<List<DailyTask>>((ref) {
  final day = ref.watch(selectedPlannerDateProvider);
  final start = DateTime(day.year, day.month, day.day);
  final next = DateTime(day.year, day.month, day.day + 1);
  return ref.watch(ledgerRepositoryProvider).watchDailyTasks(
        from: start,
        toExclusive: next,
      );
});

final plannerMonthAppointmentsProvider =
    StreamProvider<List<ClientAppointment>>((ref) {
  final day = ref.watch(selectedPlannerDateProvider);
  final start = DateTime(day.year, day.month, 1);
  final next = DateTime(day.year, day.month + 1, 1);
  return ref.watch(ledgerRepositoryProvider).watchAppointments(
        from: start,
        toExclusive: next,
      );
});

final plannerMonthTasksProvider = StreamProvider<List<DailyTask>>((ref) {
  final day = ref.watch(selectedPlannerDateProvider);
  final start = DateTime(day.year, day.month, 1);
  final next = DateTime(day.year, day.month + 1, 1);
  return ref.watch(ledgerRepositoryProvider).watchDailyTasks(
        from: start,
        toExclusive: next,
      );
});

final todayAppointmentsProvider =
    StreamProvider<List<ClientAppointment>>((ref) {
  final today = ref.watch(currentDayProvider);
  final next = DateTime(today.year, today.month, today.day + 1);
  return ref.watch(ledgerRepositoryProvider).watchAppointments(
        from: today,
        toExclusive: next,
      );
});

final todayTasksProvider = StreamProvider<List<DailyTask>>((ref) {
  final today = ref.watch(currentDayProvider);
  final next = DateTime(today.year, today.month, today.day + 1);
  return ref.watch(ledgerRepositoryProvider).watchDailyTasks(
        from: today,
        toExclusive: next,
      );
});

/// Computes lifetime revenue & visit metrics per client in the active [baseCurrency].
final clientRevenueStatsProvider = Provider<List<ClientRevenueStat>>((ref) {
  final clients = ref.watch(clientsProvider).value ?? const <Client>[];
  final appointments =
      ref.watch(allAppointmentsProvider).value ?? const <ClientAppointment>[];
  final txs = ref.watch(allTransactionsForClientsProvider).value ??
      const <FinancialTransaction>[];
  final baseCurrency =
      ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
  final rateTable = ref.watch(exchangeRateTableProvider);

  // Sum all income transactions attributed to each clientId
  final revenueMinorByClient = <String, int>{};
  final incomeTxByClient = <String, List<FinancialTransaction>>{};
  for (final tx in txs) {
    if (tx.kind == TransactionKind.income && tx.clientId != null) {
      final converted = rateTable.convert(tx.amount, baseCurrency);
      revenueMinorByClient[tx.clientId!] =
          (revenueMinorByClient[tx.clientId!] ?? 0) + converted.minorUnits;
      (incomeTxByClient[tx.clientId!] ??= []).add(tx);
    }
  }

  final completedByClient = <String, int>{};
  final upcomingByClient = <String, List<ClientAppointment>>{};
  final allByClient = <String, List<ClientAppointment>>{};
  final lastVisitByClient = <String, DateTime>{};
  final todayStart = ref.watch(currentDayProvider);

  for (final appt in appointments) {
    (allByClient[appt.clientId] ??= []).add(appt);
    if (appt.status == AppointmentStatus.completed) {
      completedByClient[appt.clientId] =
          (completedByClient[appt.clientId] ?? 0) + 1;
      final prev = lastVisitByClient[appt.clientId];
      if (prev == null || appt.scheduledAt.isAfter(prev)) {
        lastVisitByClient[appt.clientId] = appt.scheduledAt;
      }
    } else if (appt.status == AppointmentStatus.scheduled &&
        !appt.scheduledAt.isBefore(todayStart)) {
      (upcomingByClient[appt.clientId] ??= []).add(appt);
    }
  }

  final stats = clients.map((c) {
    final revMinor = revenueMinorByClient[c.id] ?? 0;
    final upcoming = [...?upcomingByClient[c.id]]
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final allAppts = [...?allByClient[c.id]]
      ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    final clientIncomeTxs = [...?incomeTxByClient[c.id]]
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return ClientRevenueStat(
      client: c,
      totalRevenueInBase: Money(minorUnits: revMinor, currency: baseCurrency),
      completedVisitsCount: completedByClient[c.id] ?? 0,
      upcomingCount: upcoming.length,
      upcomingAppointments: upcoming,
      allAppointments: allAppts,
      incomeTransactions: clientIncomeTxs,
      lastVisitAt: lastVisitByClient[c.id],
    );
  }).toList()
    ..sort((a, b) {
      // Clients with nearest upcoming visits or higher revenue float to top cleanly
      final revCmp = b.totalRevenueInBase.minorUnits
          .compareTo(a.totalRevenueInBase.minorUnits);
      if (revCmp != 0) return revCmp;
      return b.upcomingCount.compareTo(a.upcomingCount);
    });

  return stats;
});

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final code = ref.watch(themeModeCodeProvider).value;
    return switch (code) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  void setMode(ThemeMode mode) {
    state = mode;
    final code = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    unawaited(ref.read(ledgerRepositoryProvider).setThemeModeCode(code));
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Masks monetary amounts on screen when user wants privacy around clients.
class PrivacyModeNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(privacyModeSettingProvider).value ?? false;

  void toggle() => setHidden(!state);

  void setHidden(bool hidden) {
    state = hidden;
    unawaited(
      ref.read(ledgerRepositoryProvider).setPrivacyMode(hidden: hidden),
    );
  }
}

final privacyModeProvider = NotifierProvider<PrivacyModeNotifier, bool>(
  PrivacyModeNotifier.new,
);

/// Scheduled appointments that are still marked unpaid even though their time has passed.
final unpaidPastAppointmentsProvider = Provider<List<ClientAppointment>>((ref) {
  ref.watch(currentDayProvider);
  final all = ref.watch(allAppointmentsProvider).value ?? const <ClientAppointment>[];
  final now = DateTime.now();
  final pastUnpaid = all
      .where(
        (a) =>
            a.status == AppointmentStatus.scheduled &&
            a.scheduledAt.isBefore(now),
      )
      .toList()
    ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
  return pastUnpaid;
});

final periodTransactionsProvider =
    StreamProvider<List<FinancialTransaction>>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final start = DateTime(month.year, month.month, 1);
  final nextMonthStart = DateTime(month.year, month.month + 1, 1);
  return ref.watch(ledgerRepositoryProvider).watchTransactions(
        from: start,
        toExclusive: nextMonthStart,
      );
});

final previousMonthTotalsProvider =
    Provider<({Money income, Money expense})>((ref) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
  final rateTable = ref.watch(exchangeRateTableProvider);
  final month = ref.watch(selectedMonthProvider);
  final allTx = ref.watch(allTransactionsForClientsProvider).value ??
      const <FinancialTransaction>[];

  final prevStart = DateTime(month.year, month.month - 1, 1);
  final prevEnd = DateTime(month.year, month.month, 1);

  var inc = Money.zero(baseCurrency);
  var exp = Money.zero(baseCurrency);
  for (final tx in allTx) {
    if (tx.occurredAt.isBefore(prevStart) || !tx.occurredAt.isBefore(prevEnd)) {
      continue;
    }
    if (tx.kind == TransactionKind.income) {
      inc += rateTable.convert(tx.amount, baseCurrency);
    } else if (tx.kind == TransactionKind.expense) {
      exp += rateTable.convert(tx.amount, baseCurrency);
    }
  }
  return (income: inc, expense: exp);
});

final recentTransactionsProvider =
    StreamProvider<List<FinancialTransaction>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchTransactions(limit: 250);
});

const _computeAnalytics = ComputeAnalyticsUseCase();

final analyticsSummaryProvider = Provider<AsyncValue<AnalyticsSummary>>((ref) {
  final baseCurrAsync = ref.watch(baseCurrencyProvider);
  final accountsAsync = ref.watch(accountsProvider);
  final categoriesAsync = ref.watch(categoriesProvider);
  final periodTxAsync = ref.watch(periodTransactionsProvider);
  final budgetsAsync = ref.watch(budgetsProvider);
  final clientsAsync = ref.watch(clientsProvider);
  final purposesAsync = ref.watch(accountPurposesProvider);
  final budgetScopesAsync = ref.watch(budgetScopesProvider);
  final syncCountAsync = ref.watch(pendingSyncCountProvider);
  final rateTable = ref.watch(exchangeRateTableProvider);
  final month = ref.watch(selectedMonthProvider);

  if (baseCurrAsync.hasError) {
    return AsyncValue.error(baseCurrAsync.error!, baseCurrAsync.stackTrace!);
  }
  if (accountsAsync.hasError) {
    return AsyncValue.error(accountsAsync.error!, accountsAsync.stackTrace!);
  }
  if (periodTxAsync.hasError) {
    return AsyncValue.error(periodTxAsync.error!, periodTxAsync.stackTrace!);
  }

  final baseCurrency = baseCurrAsync.value;
  final accounts = accountsAsync.value;
  final categories = categoriesAsync.value;
  final periodTx = periodTxAsync.value;
  final budgets = budgetsAsync.value;
  final clients = clientsAsync.value ?? const <Client>[];

  if (baseCurrency == null ||
      accounts == null ||
      categories == null ||
      periodTx == null ||
      budgets == null) {
    return const AsyncValue.loading();
  }

  final start = DateTime(month.year, month.month, 1);
  final end = DateTime(month.year, month.month + 1, 0);

  final summary = _computeAnalytics.execute(
    baseCurrency: baseCurrency,
    rateTable: rateTable,
    accounts: accounts,
    categories: categories,
    periodTransactions: periodTx,
    budgets: budgets,
    periodStart: start,
    periodEnd: end,
    pendingSyncCount: syncCountAsync.value ?? 0,
    clients: clients,
    accountPurposes: purposesAsync.value ?? const <String, AccountPurpose>{},
    budgetScopes: budgetScopesAsync.value ?? const <String, BudgetScope>{},
  );

  return AsyncValue.data(summary);
});

/// Recomputes analytics for only the accounts assigned to one purpose.
final analyticsSummaryForPurposeProvider =
    Provider.family<AsyncValue<AnalyticsSummary>, AccountPurpose>((ref, purpose) {
  final baseCurrAsync = ref.watch(baseCurrencyProvider);
  final accountsAsync = ref.watch(allAccountsProvider);
  final categoriesAsync = ref.watch(categoriesProvider);
  final periodTxAsync = ref.watch(periodTransactionsProvider);
  final purposesAsync = ref.watch(accountPurposesProvider);
  final budgetsAsync = ref.watch(budgetsProvider);
  final budgetScopesAsync = ref.watch(budgetScopesProvider);
  final clientsAsync = ref.watch(clientsProvider);
  final syncCountAsync = ref.watch(pendingSyncCountProvider);
  final rateTable = ref.watch(exchangeRateTableProvider);
  final month = ref.watch(selectedMonthProvider);

  if (baseCurrAsync.hasError) {
    return AsyncValue.error(baseCurrAsync.error!, baseCurrAsync.stackTrace!);
  }
  if (accountsAsync.hasError) {
    return AsyncValue.error(accountsAsync.error!, accountsAsync.stackTrace!);
  }
  if (categoriesAsync.hasError) {
    return AsyncValue.error(categoriesAsync.error!, categoriesAsync.stackTrace!);
  }
  if (periodTxAsync.hasError) {
    return AsyncValue.error(periodTxAsync.error!, periodTxAsync.stackTrace!);
  }
  if (purposesAsync.hasError) {
    return AsyncValue.error(purposesAsync.error!, purposesAsync.stackTrace!);
  }
  if (budgetsAsync.hasError) {
    return AsyncValue.error(budgetsAsync.error!, budgetsAsync.stackTrace!);
  }

  final baseCurrency = baseCurrAsync.value;
  final accounts = accountsAsync.value;
  final categories = categoriesAsync.value;
  final periodTx = periodTxAsync.value;
  final purposes = purposesAsync.value;
  if (baseCurrency == null ||
      accounts == null ||
      categories == null ||
      periodTx == null ||
      purposes == null) {
    return const AsyncValue.loading();
  }

  final scopedAccounts = accounts.where((account) {
    return (purposes[account.id] ?? AccountPurpose.personal) == purpose;
  }).toList();
  final scopedIds = scopedAccounts.map((account) => account.id).toSet();
  final scopedTransactions = periodTx.where((transaction) {
    if (transaction.kind == TransactionKind.transfer) {
      final destinationId = transaction.destinationAccountId;
      return destinationId != null &&
          scopedIds.contains(transaction.accountId) &&
          scopedIds.contains(destinationId);
    }
    return scopedIds.contains(transaction.accountId);
  }).toList();

  final start = DateTime(month.year, month.month, 1);
  final end = DateTime(month.year, month.month + 1, 0);
  final allBudgets = budgetsAsync.value ?? const <Budget>[];
  final budgetScopes =
      budgetScopesAsync.value ?? const <String, BudgetScope>{};
  final targetScope = purpose == AccountPurpose.business
      ? BudgetScope.business
      : BudgetScope.personal;
  final scopedBudgets = allBudgets.where((b) {
    return (budgetScopes[b.id] ?? BudgetScope.all) == targetScope;
  }).toList();
  final summary = _computeAnalytics.execute(
    baseCurrency: baseCurrency,
    rateTable: rateTable,
    accounts: scopedAccounts,
    categories: categories,
    periodTransactions: scopedTransactions,
    budgets: scopedBudgets,
    periodStart: start,
    periodEnd: end,
    pendingSyncCount: syncCountAsync.value ?? 0,
    clients: clientsAsync.value ?? const <Client>[],
    accountPurposes: purposes,
    budgetScopes: budgetScopes,
  );

  return AsyncValue.data(summary);
});

const _computeBusinessTax = ComputeBusinessTaxUseCase();

/// Computes net business profit and self-employed tax reserve for the active month.
final businessTaxSummaryProvider = Provider<BusinessTaxSummary?>((ref) {
  final businessSummary =
      ref.watch(analyticsSummaryForPurposeProvider(AccountPurpose.business)).value;
  if (businessSummary == null) return null;
  final taxRateBps = ref.watch(businessTaxRateBpsProvider).value ?? 400;
  return _computeBusinessTax.execute(
    grossRevenue: businessSummary.periodIncome,
    businessExpenses: businessSummary.periodExpense,
    taxRateBps: taxRateBps,
  );
});

final allTimeClientIncomeProvider = Provider<ClientIncomeBreakdown>((ref) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
  final rateTable = ref.watch(exchangeRateTableProvider);
  final txs = ref.watch(allTransactionsForClientsProvider).value ??
      const <FinancialTransaction>[];
  final clients = ref.watch(clientsProvider).value ?? const <Client>[];

  return _computeAnalytics.computeClientIncomeBreakdown(
    baseCurrency: baseCurrency,
    rateTable: rateTable,
    transactions: txs,
    clients: clients,
  );
});

final allTimeClientIncomeForPurposeProvider =
    Provider.family<ClientIncomeBreakdown, AccountPurpose>((ref, purpose) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
  final rateTable = ref.watch(exchangeRateTableProvider);
  final transactions =
      ref.watch(allTransactionsForClientsProvider).value ??
          const <FinancialTransaction>[];
  final clients = ref.watch(clientsProvider).value ?? const <Client>[];
  final purposes =
      ref.watch(accountPurposesProvider).value ??
          const <String, AccountPurpose>{};
  final scopedTransactions = transactions.where((transaction) {
    return (purposes[transaction.accountId] ?? AccountPurpose.personal) ==
        purpose;
  }).toList();

  return _computeAnalytics.computeClientIncomeBreakdown(
    baseCurrency: baseCurrency,
    rateTable: rateTable,
    transactions: scopedTransactions,
    clients: clients,
  );
});

/// Expected unpaid revenue from scheduled appointments in the selected month.
final periodScheduledRevenueProvider =
    Provider<({Money expectedTotal, int count})>((ref) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
  final rateTable = ref.watch(exchangeRateTableProvider);
  final month = ref.watch(selectedMonthProvider);
  final appointments =
      ref.watch(allAppointmentsProvider).value ?? const <ClientAppointment>[];

  final start = DateTime(month.year, month.month, 1);
  final end = DateTime(month.year, month.month + 1, 1);
  var minor = 0;
  var count = 0;
  for (final a in appointments) {
    if (a.status != AppointmentStatus.scheduled) continue;
    if (a.scheduledAt.isBefore(start) || !a.scheduledAt.isBefore(end)) {
      continue;
    }
    minor += rateTable.convert(a.price, baseCurrency).minorUnits;
    count++;
  }
  return (
    expectedTotal: Money(minorUnits: minor, currency: baseCurrency),
    count: count,
  );
});

/// Expected unpaid revenue from all active scheduled appointments (from today onward).
final allTimeScheduledRevenueProvider =
    Provider<({Money expectedTotal, int count})>((ref) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
  final rateTable = ref.watch(exchangeRateTableProvider);
  final upcoming = ref.watch(upcomingAppointmentsProvider);

  var minor = 0;
  for (final a in upcoming) {
    minor += rateTable.convert(a.price, baseCurrency).minorUnits;
  }
  return (
    expectedTotal: Money(minorUnits: minor, currency: baseCurrency),
    count: upcoming.length,
  );
});

class CloudSyncNotifier extends Notifier<CloudSyncState> {
  Timer? _debounceTimer;
  bool _busy = false;

  @override
  CloudSyncState build() {
    ref.onDispose(() {
      _debounceTimer?.cancel();
    });
    unawaited(Future<void>.microtask(_restoreSession));
    return const CloudSyncState.disconnected();
  }

  Future<void> _restoreSession() async {
    try {
      final session = await ref.read(cloudSyncServiceProvider).loadSession();
      if (session == null) return;
      state = CloudSyncState(status: CloudSyncStatus.idle, session: session);
    } catch (_) {
      // Ignore secure-storage unavailability in headless test environments.
    }
  }

  Future<String?> connect({
    required String supabaseUrl,
    required String anonKey,
    required String email,
    required String password,
    required bool createAccount,
    String? deviceName,
  }) async {
    if (_busy) return null;
    _busy = true;
    state = state.copyWith(status: CloudSyncStatus.syncing, clearError: true);
    try {
      final service = ref.read(cloudSyncServiceProvider);
      final session = await service.connect(
        supabaseUrl: supabaseUrl,
        anonKey: anonKey,
        email: email,
        password: password,
        createAccount: createAccount,
        deviceName: deviceName,
      );
      state = CloudSyncState(status: CloudSyncStatus.syncing, session: session);
      final synced = await service.syncNow();
      state = synced;
      ref.invalidate(preRestoreBackupInfoProvider);
      return synced.status == CloudSyncStatus.error
          ? synced.errorMessage
          : null;
    } on CloudSyncException catch (e) {
      state = state.copyWith(
        status: state.isConnected
            ? CloudSyncStatus.error
            : CloudSyncStatus.disconnected,
        errorMessage: e.message,
      );
      return e.message;
    } catch (e) {
      state = state.copyWith(
        status: state.isConnected
            ? CloudSyncStatus.error
            : CloudSyncStatus.disconnected,
        errorMessage: e.toString(),
      );
      return e.toString();
    } finally {
      _busy = false;
    }
  }

  Future<void> syncNow({CloudSyncResolution? resolution}) async {
    if (_busy || !state.isConnected) return;
    _busy = true;
    state = state.copyWith(
      status: CloudSyncStatus.syncing,
      clearError: true,
      clearConflict: resolution != null,
    );
    try {
      final result = await ref
          .read(cloudSyncServiceProvider)
          .syncNow(resolution: resolution);
      state = result;
      ref.invalidate(preRestoreBackupInfoProvider);
    } finally {
      _busy = false;
    }
  }

  void scheduleAutoSync() {
    final session = state.session;
    if (session == null ||
        !session.autoSyncEnabled ||
        state.status == CloudSyncStatus.conflict) {
      return;
    }
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(seconds: 4), () {
      unawaited(syncNow());
    });
  }

  Future<void> setAutoSyncEnabled({required bool enabled}) async {
    final updated = await ref
        .read(cloudSyncServiceProvider)
        .setAutoSyncEnabled(enabled: enabled);
    if (updated != null) {
      state = state.copyWith(session: updated);
    }
  }

  Future<void> disconnect() async {
    _debounceTimer?.cancel();
    await ref.read(cloudSyncServiceProvider).disconnect();
    state = const CloudSyncState.disconnected();
  }
}

final cloudSyncControllerProvider =
    NotifierProvider<CloudSyncNotifier, CloudSyncState>(
  CloudSyncNotifier.new,
);
