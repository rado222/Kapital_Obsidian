import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/router/app_router.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/exchange_rate.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/budget.dart';
import 'package:kapital/domain/models/business_tax_summary.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/daily_task.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/domain/models/quick_note.dart';
import 'package:kapital/domain/models/work_schedule.dart';
import 'package:kapital/domain/repositories/ledger_repository.dart';
import 'package:kapital/main.dart';
import 'package:kapital/ui/features/analytics/widgets/category_breakdown_card.dart';

class _FakeSettingsRepo implements LedgerRepository {
  final _localeCtrl = StreamController<String>.broadcast();
  final _themeCtrl = StreamController<String>.broadcast();
  final _privacyCtrl = StreamController<bool>.broadcast();
  final _skinsCtrl = StreamController<Map<String, String>>.broadcast();
  final _notesCtrl = StreamController<List<QuickNote>>.broadcast();
  final _onboardingCtrl = StreamController<bool>.broadcast();
  final List<QuickNote> notes = [];
  final Map<String, String> accountSkins = {};
  String currentLocale = 'ru';
  String currentThemeMode = 'system';
  bool privacyHidden = false;
  bool onboardingSeen = false;
  int resetCount = 0;

  @override
  Stream<String> watchLocaleCode() async* {
    yield currentLocale;
    yield* _localeCtrl.stream;
  }

  @override
  Future<void> setLocaleCode(String localeCode) async {
    currentLocale = localeCode.startsWith('en') ? 'en' : 'ru';
    _localeCtrl.add(currentLocale);
  }

  @override
  Stream<String> watchThemeModeCode() async* {
    yield currentThemeMode;
    yield* _themeCtrl.stream;
  }

  @override
  Future<void> setThemeModeCode(String mode) async {
    currentThemeMode = (mode == 'light' || mode == 'dark') ? mode : 'system';
    _themeCtrl.add(currentThemeMode);
  }

  @override
  Stream<bool> watchPrivacyMode() async* {
    yield privacyHidden;
    yield* _privacyCtrl.stream;
  }

  @override
  Future<void> setPrivacyMode({required bool hidden}) async {
    privacyHidden = hidden;
    _privacyCtrl.add(privacyHidden);
  }

  @override
  Stream<Map<String, String>> watchAccountSkins() async* {
    yield Map.unmodifiable(accountSkins);
    yield* _skinsCtrl.stream;
  }
  @override
  Stream<Map<String, AccountPurpose>> watchAccountPurposes() async* {
    yield const <String, AccountPurpose>{};
  }


  @override
  Future<void> setAccountSkin(String accountId, String? skinId) async {
    if (skinId == null || skinId.isEmpty) {
      accountSkins.remove(accountId);
    } else {
      accountSkins[accountId] = skinId;
    }
    _skinsCtrl.add(Map.unmodifiable(accountSkins));
  }

  @override
  Stream<bool> watchOnboardingSeen() async* {
    yield onboardingSeen;
    yield* _onboardingCtrl.stream;
  }

  @override
  Future<void> setOnboardingSeen({required bool seen}) async {
    onboardingSeen = seen;
    _onboardingCtrl.add(onboardingSeen);
  }

  @override
  Stream<List<QuickNote>> watchQuickNotes() async* {
    yield List.unmodifiable(notes);
    yield* _notesCtrl.stream;
  }

  @override
  Stream<List<ServiceOffering>> watchServices() async* {
    yield const <ServiceOffering>[];
  }

  @override
  Future<QuickNote> upsertQuickNote({
    String? id,
    required String title,
    required String content,
    String? drawingJson,
    bool isPinned = false,
    int colorArgb = 0,
  }) async {
    final now = DateTime.now();
    final note = QuickNote(
      id: id ?? 'note_${notes.length + 1}',
      title: title.trim(),
      content: content,
      drawingJson: drawingJson,
      isPinned: isPinned,
      colorArgb: colorArgb,
      createdAt: now,
      updatedAt: now,
    );
    notes.removeWhere((n) => n.id == note.id);
    notes.insert(0, note);
    _notesCtrl.add(List.unmodifiable(notes));
    return note;
  }

  @override
  Future<void> toggleNotePinned(String noteId, {required bool isPinned}) async {}

  @override
  Future<void> deleteQuickNote(String noteId) async {
    notes.removeWhere((n) => n.id == noteId);
    _notesCtrl.add(List.unmodifiable(notes));
  }

  @override
  Future<void> resetAllData() async {
    resetCount += 1;
  }

  @override
  Future<String> exportLedgerJson() async => '{"app":"Kapital"}';

  @override
  Future<void> importLedgerJson(String jsonString) async {}

  @override
  Stream<Map<String, BudgetScope>> watchBudgetScopes() =>
      Stream.value(const <String, BudgetScope>{});

  @override
  Stream<int> watchBusinessTaxRateBps() => Stream.value(400);

  @override
  Stream<int> watchAppointmentReminderMinutes() => Stream.value(0);

  @override
  Stream<bool> watchAppLockEnabled() => Stream.value(false);

  @override
  Stream<String> watchThemePresetCode() => Stream.value('obsidian');

  @override
  Future<void> setBudgetScope(String budgetId, BudgetScope scope) async {}

  @override
  Future<void> setBusinessTaxRateBps(int rateBps) async {}

  @override
  Future<void> setAppointmentReminderMinutes(int minutes) async {}

  @override
  Future<void> setAppLockEnabled({required bool enabled}) async {}

  @override
  Future<void> setThemePresetCode(String presetCode) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    appRouter.go('/overview');
  });

  testWidgets(
      'Kapital renders compact tabs, client income analytics, planner schedule, and fresh new-client booking',
      (tester) async {
    await initializeDateFormatting('ru_RU');
    await initializeDateFormatting('en_US');
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final tomorrow11 = DateTime(now.year, now.month, now.day + 1, 11, 0);
    final in3Days15 = DateTime(now.year, now.month, now.day + 3, 15, 30);

    final sampleClient = Client(
      id: 'cli_1',
      name: 'Старый Клиент',
      colorArgb: 0xFF1E3A8A,
      createdAt: now,
      updatedAt: now,
    );

    final sampleTx = [
      FinancialTransaction(
        id: 'tx_1',
        kind: TransactionKind.income,
        accountId: 'acc_1',
        currency: CurrencyCatalog.rub,
        amountMinor: 450000,
        categoryId: 'cat_inc_clients',
        clientId: 'cli_1',
        note: 'Старый Клиент — Премиум сессия',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    final sampleAppointments = [
      ClientAppointment(
        id: 'appt_1',
        clientId: 'cli_1',
        serviceTitle: 'Консультация',
        scheduledAt: tomorrow11,
        durationMinutes: 60,
        priceMinor: 350000,
        currency: CurrencyCatalog.rub,
        status: AppointmentStatus.scheduled,
        createdAt: now,
        updatedAt: now,
      ),
      ClientAppointment(
        id: 'appt_2',
        clientId: 'cli_1',
        serviceTitle: 'Сессия',
        scheduledAt: in3Days15,
        durationMinutes: 60,
        priceMinor: 500000,
        currency: CurrencyCatalog.rub,
        status: AppointmentStatus.scheduled,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    final fakeRepo = _FakeSettingsRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(fakeRepo),
          localeCodeProvider.overrideWith((_) => Stream.value('ru')),
          themeModeCodeProvider.overrideWith((_) => Stream.value('system')),
          privacyModeSettingProvider.overrideWith((_) => Stream.value(false)),
          accountSkinsProvider.overrideWith(
            (_) => Stream.value(const <String, String>{}),
          ),
          onboardingSeenProvider.overrideWith((_) => Stream.value(true)),
          baseCurrencyProvider
              .overrideWith((_) => Stream.value(CurrencyCatalog.rub)),
          workScheduleProvider.overrideWith(
            (_) => Stream.value(
              WorkScheduleConfig(
                enabled: true,
                workDays: 2,
                offDays: 2,
                anchorDate: DateTime(2026, 11, 2),
              ),
            ),
          ),
          exchangeRatesProvider
              .overrideWith((_) => Stream.value(const <ExchangeRate>[])),
          accountsProvider.overrideWith(
            (_) => Stream.value([
              Account(
                id: 'acc_1',
                name: 'Т-Банк',
                type: AccountType.card,
                currency: CurrencyCatalog.rub,
                initialBalanceMinor: 15000000,
                cachedBalanceMinor: 15000000,
                iconKey: 'card',
                colorArgb: 0xFF1E3A8A,
                includeInTotal: true,
                isArchived: false,
                sortOrder: 0,
                createdAt: now,
                updatedAt: now,
              ),
            ]),
          ),
          allAccountsProvider
              .overrideWith((_) => Stream.value(const <Account>[])),
          categoriesProvider
              .overrideWith((_) => Stream.value(const <Category>[])),
          budgetsProvider.overrideWith((_) => Stream.value(const <Budget>[])),
          clientsProvider.overrideWith((_) => Stream.value([sampleClient])),
          quickNotesProvider
              .overrideWith((_) => Stream.value(const <QuickNote>[])),
          allAppointmentsProvider.overrideWith(
            (_) => Stream.value(sampleAppointments),
          ),
          allTransactionsForClientsProvider.overrideWith(
            (_) => Stream.value(sampleTx),
          ),
          periodTransactionsProvider.overrideWith(
            (_) => Stream.value(sampleTx),
          ),
          recentTransactionsProvider.overrideWith(
            (_) => Stream.value(sampleTx),
          ),
          todayAppointmentsProvider.overrideWith(
            (_) => Stream.value(const <ClientAppointment>[]),
          ),
          todayTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          plannerDayAppointmentsProvider.overrideWith(
            (_) => Stream.value(const <ClientAppointment>[]),
          ),
          plannerDayTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          plannerMonthAppointmentsProvider.overrideWith(
            (_) => Stream.value(const <ClientAppointment>[]),
          ),
          plannerMonthTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          pendingSyncCountProvider.overrideWith((_) => Stream.value(2)),
        ],
        child: const KapitalApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Капитал'), findsWidgets);
    expect(find.textContaining('Общий капитал (RUB)'), findsOneWidget);
    expect(find.textContaining('Ближайший: Старый Клиент'), findsOneWidget);
    expect(find.textContaining('всего: 2'), findsOneWidget);

    // Navigate to Clients tab, verify upcoming visit date chips & fresh "Новый клиент" booking
    await tester.tap(find.text('Клиенты'));
    await tester.pumpAndSettle();
    expect(find.textContaining('11:00 • Консультация'), findsOneWidget);
    expect(find.textContaining('15:30 • Сессия'), findsOneWidget);
    await tester.tap(find.text('Записать'));
    await tester.pumpAndSettle();
    expect(find.text('Имя нового клиента'), findsOneWidget);
    expect(find.text('14:00 • день'), findsOneWidget);
    expect(find.text('Завтра'), findsOneWidget);

    // Quick time chip and Apple time drum wheel interaction
    await tester.tap(find.text('11:00'));
    await tester.pumpAndSettle();
    expect(find.text('11:00 • утро'), findsOneWidget);

    await tester.tap(find.text('11:00 • утро'));
    await tester.pumpAndSettle();
    expect(find.text('Выберите время'), findsOneWidget);
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();
    expect(find.text('Выберите время'), findsNothing);

    // Dismiss sheet & navigate to Planner (shows configured 2/2 shift & Ближайшие (2) chronological agenda)
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('План дня'));
    await tester.pumpAndSettle();
    expect(find.text('График 2/2'), findsOneWidget);
    expect(find.text('Ближайшие (2)'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.textContaining('Консультация'), findsOneWidget);
    expect(find.textContaining('Сессия'), findsOneWidget);

    // Navigate to Analytics and verify per-client income analytics card
    await tester.tap(find.text('Аналитика'));
    await tester.pumpAndSettle();
    expect(find.text('Доходы по клиентам'), findsOneWidget);
    expect(find.text('Старый Клиент'), findsWidgets);
    expect(find.textContaining('1 опл.'), findsOneWidget);

    // Resize window to Desktop (>1024px) and verify NavigationRail appears
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets(
      'Settings screen switches language to English and invokes atomic reset',
      (tester) async {
    await initializeDateFormatting('ru_RU');
    await initializeDateFormatting('en_US');
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fakeRepo = _FakeSettingsRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(fakeRepo),
          localeCodeProvider.overrideWith((_) => fakeRepo.watchLocaleCode()),
          onboardingSeenProvider.overrideWith((_) => Stream.value(true)),
          baseCurrencyProvider
              .overrideWith((_) => Stream.value(CurrencyCatalog.rub)),
          workScheduleProvider
              .overrideWith((_) => Stream.value(WorkScheduleConfig.disabled())),
          exchangeRatesProvider
              .overrideWith((_) => Stream.value(const <ExchangeRate>[])),
          accountsProvider
              .overrideWith((_) => Stream.value(const <Account>[])),
          allAccountsProvider
              .overrideWith((_) => Stream.value(const <Account>[])),
          categoriesProvider
              .overrideWith((_) => Stream.value(const <Category>[])),
          budgetsProvider.overrideWith((_) => Stream.value(const <Budget>[])),
          clientsProvider.overrideWith((_) => Stream.value(const <Client>[])),
          quickNotesProvider
              .overrideWith((_) => Stream.value(const <QuickNote>[])),
          allAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          allTransactionsForClientsProvider.overrideWith(
            (_) => Stream.value(const <FinancialTransaction>[]),
          ),
          periodTransactionsProvider.overrideWith(
            (_) => Stream.value(const <FinancialTransaction>[]),
          ),
          recentTransactionsProvider.overrideWith(
            (_) => Stream.value(const <FinancialTransaction>[]),
          ),
          todayAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          todayTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          plannerDayAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          plannerDayTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          plannerMonthAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          plannerMonthTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          pendingSyncCountProvider.overrideWith((_) => Stream.value(0)),
        ],
        child: const KapitalApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Overview does not show pre-seeded default cards when no wallets exist
    expect(find.text('Кошельки и банки'), findsNothing);
    expect(find.text('Основная карта'), findsNothing);
    expect(find.text('Валютный счёт'), findsNothing);

    // Open Settings from Overview AppBar
    await tester.tap(find.byIcon(Icons.settings_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('Настройки'), findsOneWidget);
    expect(find.text('Язык интерфейса'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Сбросить все данные'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Сбросить все данные'), findsOneWidget);

    // Scroll back up to switch language to English
    await tester.scrollUntilVisible(
      find.text('English'),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('App Language'), findsOneWidget);

    // Scroll to Reset All button, tap, and confirm dialog
    await tester.scrollUntilVisible(
      find.text('Reset All Data'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Reset All Data'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -180));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset All'));
    await tester.pumpAndSettle();
    expect(find.text('Reset all data?'), findsOneWidget);

    await tester.tap(find.text('Yes, reset all'));
    await tester.pumpAndSettle();

    expect(fakeRepo.resetCount, 1);
    expect(find.text('All data has been reset to a clean state'), findsOneWidget);
  });

  testWidgets(
      'Apple UI upgrades: privacy mode, unpaid banner, dormant client filter, analytics, wallets, and budgets',
      (tester) async {
    await initializeDateFormatting('ru_RU');
    await initializeDateFormatting('en_US');
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final activeClient = Client(
      id: 'cli_active',
      name: 'Активный Клиент',
      colorArgb: 0xFF0F766E,
      createdAt: now,
      updatedAt: now,
    );
    final dormantClient = Client(
      id: 'cli_dormant',
      name: 'Давний Клиент',
      colorArgb: 0xFFB91C1C,
      createdAt: now.subtract(const Duration(days: 60)),
      updatedAt: now,
    );

    final appointments = [
      // Past unpaid visit triggers UnpaidVisitsBanner on Overview
      ClientAppointment(
        id: 'appt_unpaid',
        clientId: activeClient.id,
        serviceTitle: 'Консультация',
        scheduledAt: now.subtract(const Duration(hours: 3)),
        durationMinutes: 60,
        priceMinor: 350000,
        currency: CurrencyCatalog.rub,
        status: AppointmentStatus.scheduled,
        createdAt: now,
        updatedAt: now,
      ),
      // Completed visit today -> active client
      ClientAppointment(
        id: 'appt_recent',
        clientId: activeClient.id,
        serviceTitle: 'Экспресс-разбор',
        scheduledAt: now.subtract(const Duration(hours: 6)),
        durationMinutes: 45,
        priceMinor: 250000,
        currency: CurrencyCatalog.rub,
        status: AppointmentStatus.completed,
        createdAt: now,
        updatedAt: now,
      ),
      // Completed visit 30 days ago -> dormant (21d+) client
      ClientAppointment(
        id: 'appt_old',
        clientId: dormantClient.id,
        serviceTitle: 'Первичный аудит',
        scheduledAt: now.subtract(const Duration(days: 30)),
        durationMinutes: 60,
        priceMinor: 400000,
        currency: CurrencyCatalog.rub,
        status: AppointmentStatus.completed,
        createdAt: now.subtract(const Duration(days: 30)),
        updatedAt: now,
      ),
    ];

    const categories = [
      Category(
        id: 'cat_inc_clients',
        name: 'Услуги клиентам',
        kind: CategoryKind.income,
        iconKey: 'work',
        colorArgb: 0xFF16A34A,
        isSystem: true,
        isArchived: false,
        sortOrder: 0,
      ),
      Category(
        id: 'cat_exp_food',
        name: 'Продукты',
        kind: CategoryKind.expense,
        iconKey: 'food',
        colorArgb: 0xFFDC2626,
        isSystem: true,
        isArchived: false,
        sortOrder: 1,
      ),
    ];

    final txs = [
      FinancialTransaction(
        id: 'tx_inc',
        kind: TransactionKind.income,
        accountId: 'acc_1',
        currency: CurrencyCatalog.rub,
        amountMinor: 650000,
        categoryId: 'cat_inc_clients',
        clientId: activeClient.id,
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
      FinancialTransaction(
        id: 'tx_exp',
        kind: TransactionKind.expense,
        accountId: 'acc_1',
        currency: CurrencyCatalog.rub,
        amountMinor: 120000,
        categoryId: 'cat_exp_food',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
      FinancialTransaction(
        id: 'tx_sber',
        kind: TransactionKind.expense,
        accountId: 'acc_2',
        currency: CurrencyCatalog.rub,
        amountMinor: 75000,
        categoryId: 'cat_exp_food',
        note: 'Кофе со Сбера',
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    ];

    final sampleAccount = Account(
      id: 'acc_1',
      name: 'Т-Банк',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 15000000,
      cachedBalanceMinor: 15000000,
      iconKey: 'card',
      colorArgb: 0xFF1E3A8A,
      includeInTotal: true,
      isArchived: false,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    );
    final sberAccount = Account(
      id: 'acc_2',
      name: 'Сбер',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 500000,
      cachedBalanceMinor: 500000,
      iconKey: 'card',
      colorArgb: 0xFF16A34A,
      includeInTotal: true,
      isArchived: false,
      sortOrder: 1,
      createdAt: now,
      updatedAt: now,
    );

    final fakeRepo = _FakeSettingsRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(fakeRepo),
          localeCodeProvider.overrideWith((_) => fakeRepo.watchLocaleCode()),
          onboardingSeenProvider.overrideWith((_) => Stream.value(true)),
          baseCurrencyProvider
              .overrideWith((_) => Stream.value(CurrencyCatalog.rub)),
          workScheduleProvider
              .overrideWith((_) => Stream.value(WorkScheduleConfig.disabled())),
          exchangeRatesProvider
              .overrideWith((_) => Stream.value(const <ExchangeRate>[])),
          accountsProvider
              .overrideWith((_) => Stream.value([sampleAccount, sberAccount])),
          allAccountsProvider
              .overrideWith((_) => Stream.value([sampleAccount, sberAccount])),
          categoriesProvider.overrideWith((_) => Stream.value(categories)),
          budgetsProvider.overrideWith((_) => Stream.value(const <Budget>[])),
          clientsProvider
              .overrideWith((_) => Stream.value([activeClient, dormantClient])),
          quickNotesProvider
              .overrideWith((_) => Stream.value(const <QuickNote>[])),
          allAppointmentsProvider
              .overrideWith((_) => Stream.value(appointments)),
          allTransactionsForClientsProvider
              .overrideWith((_) => Stream.value(txs)),
          periodTransactionsProvider.overrideWith((_) => Stream.value(txs)),
          recentTransactionsProvider.overrideWith((_) => Stream.value(txs)),
          todayAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          todayTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          plannerDayAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          plannerDayTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          plannerMonthAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          plannerMonthTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          pendingSyncCountProvider.overrideWith((_) => Stream.value(0)),
        ],
        child: const KapitalApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Unpaid past visit banner & Privacy Mode toggle
    expect(find.textContaining('Ждёт оплаты: Активный Клиент'), findsOneWidget);
    expect(find.textContaining('150'), findsWidgets);

    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('••••• ₽'), findsWidgets);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('••••• ₽'), findsNothing);

    // 1b. Per-card history filter on Overview when multiple wallets exist
    await tester.scrollUntilVisible(
      find.text('Все карты'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Кофе со Сбера'), findsOneWidget);
    await tester.tap(find.text('Сбер').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Кофе со Сбера'), findsOneWidget);
    expect(find.textContaining('Услуги клиентам'), findsNothing);
    await tester.tap(find.text('Все карты'));
    await tester.pumpAndSettle();

    // 2. Clients screen dormant filter (21d+ away)
    await tester.tap(find.text('Клиенты'));
    await tester.pumpAndSettle();
    expect(find.text('Активный Клиент'), findsOneWidget);
    expect(find.text('Давний Клиент'), findsOneWidget);

    await tester.tap(find.textContaining('Давно не были'));
    await tester.pumpAndSettle();
    expect(find.text('Давний Клиент'), findsOneWidget);
    expect(find.text('Активный Клиент'), findsNothing);

    // 3. Analytics -> CategoryBreakdownCard -> BudgetsScreen
    await tester.tap(find.text('Аналитика'));
    await tester.pumpAndSettle();
    expect(find.byType(CategoryBreakdownCard), findsOneWidget);
    expect(find.text('Доходы по клиентам'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.track_changes_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Бюджеты и настройки'), findsOneWidget);
    expect(find.text('Оформление приложения'), findsOneWidget);

    // Return from BudgetsScreen via BackButton and check Wallets tab
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Кошельки'));
    await tester.pumpAndSettle();
    expect(find.text('Кошельки и банки'), findsOneWidget);
    expect(find.text('Т-Банк').hitTestable(), findsWidgets);
    expect(find.text('Сбер').hitTestable(), findsWidgets);

    // Tap "Сбер" card -> opens per-card history sheet -> tap Расход -> pre-selects Сбер
    await tester.tap(find.text('Сбер').hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.text('История по счёту «Сбер»'), findsOneWidget);
    expect(find.textContaining('Кофе со Сбера'), findsWidgets);

    await tester.tap(find.text('Расход').hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.text('Сохранить операцию'), findsOneWidget);
    final sberChipFinder = find.ancestor(
      of: find.textContaining('Сбер • 5'),
      matching: find.byType(ChoiceChip),
    );
    expect(tester.widget<ChoiceChip>(sberChipFinder).selected, isTrue);
  });

  testWidgets(
      'Quick notes allow immediate typing, freehand drawing, schedule parsing, and saving',
      (tester) async {
    await initializeDateFormatting('ru_RU');
    await initializeDateFormatting('en_US');
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fakeRepo = _FakeSettingsRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(fakeRepo),
          localeCodeProvider.overrideWith((_) => fakeRepo.watchLocaleCode()),
          onboardingSeenProvider.overrideWith((_) => Stream.value(true)),
          quickNotesProvider.overrideWith((_) => fakeRepo.watchQuickNotes()),
          baseCurrencyProvider
              .overrideWith((_) => Stream.value(CurrencyCatalog.rub)),
          workScheduleProvider
              .overrideWith((_) => Stream.value(WorkScheduleConfig.disabled())),
          exchangeRatesProvider
              .overrideWith((_) => Stream.value(const <ExchangeRate>[])),
          accountsProvider
              .overrideWith((_) => Stream.value(const <Account>[])),
          allAccountsProvider
              .overrideWith((_) => Stream.value(const <Account>[])),
          categoriesProvider
              .overrideWith((_) => Stream.value(const <Category>[])),
          budgetsProvider.overrideWith((_) => Stream.value(const <Budget>[])),
          clientsProvider.overrideWith((_) => Stream.value(const <Client>[])),
          allAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          allTransactionsForClientsProvider.overrideWith(
            (_) => Stream.value(const <FinancialTransaction>[]),
          ),
          periodTransactionsProvider.overrideWith(
            (_) => Stream.value(const <FinancialTransaction>[]),
          ),
          recentTransactionsProvider.overrideWith(
            (_) => Stream.value(const <FinancialTransaction>[]),
          ),
          todayAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          todayTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          plannerDayAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          plannerDayTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          plannerMonthAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          plannerMonthTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          pendingSyncCountProvider.overrideWith((_) => Stream.value(0)),
        ],
        child: const KapitalApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Заметки'), findsOneWidget);
    expect(find.text('Записать текстом'), findsOneWidget);
    expect(find.text('От руки'), findsOneWidget);

    // Tap "Записать текстом" -> immediately enters editor
    await tester.tap(find.text('Записать текстом'));
    await tester.pumpAndSettle();
    expect(find.text('Новая заметка'), findsOneWidget);

    // Type freehand schedule text
    await tester.enterText(
      find.byType(TextField).at(1),
      '15 дек 14:00 Марина',
    );
    await tester.pumpAndSettle();
    expect(find.text('В записи (1)'), findsOneWidget);

    // Switch to Handwriting mode and draw a stroke
    await tester.tap(find.text('От руки').last);
    await tester.pumpAndSettle();
    expect(find.text('Пишите или рисуйте прямо пальцем'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('handwriting_canvas')),
      const Offset(80, 60),
    );
    await tester.pumpAndSettle();
    expect(find.text('От руки (1)'), findsOneWidget);

    // Save note
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();

    expect(fakeRepo.notes.length, 1);
    expect(fakeRepo.notes.single.hasDrawing, isTrue);

    // Open full Notes list from Overview card
    await tester.tap(find.text('Заметки').first);
    await tester.pumpAndSettle();
    expect(find.text('15 дек 14:00 Марина'), findsWidgets);
  });

  testWidgets(
      'Startup onboarding guide shows 5 illustrated slides and transitions to Overview',
      (tester) async {
    await initializeDateFormatting('ru_RU');
    await initializeDateFormatting('en_US');
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fakeRepo = _FakeSettingsRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(fakeRepo),
          localeCodeProvider.overrideWith((_) => fakeRepo.watchLocaleCode()),
          onboardingSeenProvider.overrideWith((_) => fakeRepo.watchOnboardingSeen()),
          quickNotesProvider.overrideWith((_) => fakeRepo.watchQuickNotes()),
          baseCurrencyProvider
              .overrideWith((_) => Stream.value(CurrencyCatalog.rub)),
          workScheduleProvider
              .overrideWith((_) => Stream.value(WorkScheduleConfig.disabled())),
          exchangeRatesProvider
              .overrideWith((_) => Stream.value(const <ExchangeRate>[])),
          accountsProvider
              .overrideWith((_) => Stream.value(const <Account>[])),
          allAccountsProvider
              .overrideWith((_) => Stream.value(const <Account>[])),
          categoriesProvider
              .overrideWith((_) => Stream.value(const <Category>[])),
          budgetsProvider.overrideWith((_) => Stream.value(const <Budget>[])),
          clientsProvider.overrideWith((_) => Stream.value(const <Client>[])),
          allAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          allTransactionsForClientsProvider.overrideWith(
            (_) => Stream.value(const <FinancialTransaction>[]),
          ),
          periodTransactionsProvider.overrideWith(
            (_) => Stream.value(const <FinancialTransaction>[]),
          ),
          recentTransactionsProvider.overrideWith(
            (_) => Stream.value(const <FinancialTransaction>[]),
          ),
          todayAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          todayTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          plannerDayAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          plannerDayTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          plannerMonthAppointmentsProvider
              .overrideWith((_) => Stream.value(const <ClientAppointment>[])),
          plannerMonthTasksProvider
              .overrideWith((_) => Stream.value(const <DailyTask>[])),
          pendingSyncCountProvider.overrideWith((_) => Stream.value(0)),
        ],
        child: const KapitalApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Гид по Капиталу · 1/5'), findsOneWidget);
    expect(find.text('Кошельки и раздельные счета'), findsOneWidget);

    await tester.tap(find.text('Далее'));
    await tester.pumpAndSettle();
    expect(find.text('План дня и график смен'), findsOneWidget);

    await tester.tap(find.text('Далее'));
    await tester.pumpAndSettle();
    expect(find.text('Клиенты и оплата в 1 нажатие'), findsOneWidget);

    await tester.tap(find.text('Далее'));
    await tester.pumpAndSettle();
    expect(find.text('Заметки текстом и от руки'), findsOneWidget);

    await tester.tap(find.text('Далее'));
    await tester.pumpAndSettle();
    expect(find.text('Аналитика, бюджеты и приватность'), findsOneWidget);
    expect(find.text('Начать работу'), findsOneWidget);

    await tester.tap(find.text('Начать работу'));
    await tester.pumpAndSettle();

    expect(fakeRepo.onboardingSeen, isTrue);
    expect(find.textContaining('Общий капитал (RUB)'), findsOneWidget);

    // Also verify it can be reopened anytime from Settings
    await tester.tap(find.byIcon(Icons.settings_outlined).first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Инструкция по приложению'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Инструкция по приложению'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Инструкция по приложению'));
    await tester.pumpAndSettle();
    expect(find.text('Гид по Капиталу · 1/5'), findsOneWidget);
    expect(find.text('Закрыть'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();
    expect(find.text('Настройки'), findsOneWidget);
  });
}
