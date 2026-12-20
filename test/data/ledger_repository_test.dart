import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/data/local/app_database.dart';
import 'package:kapital/data/repositories/drift_ledger_repository.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/business_tax_summary.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/domain/models/quick_note.dart';
import 'package:kapital/domain/models/work_schedule.dart';

void main() {
  late AppDatabase db;
  late DriftLedgerRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftLedgerRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('records, edits, archives/restores, and exports multi-currency ledger atomically',
      () async {
    final rubAcc = await repo.createAccount(
      name: 'Т-Банк RUB',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 1000000, // 10 000.00 ₽
      iconKey: 'card',
      colorArgb: 0xFF1E3A8A,
    );

    final usdAcc = await repo.createAccount(
      name: 'Накопления USD',
      type: AccountType.savings,
      currency: CurrencyCatalog.usd,
      initialBalanceMinor: 0,
      iconKey: 'savings',
      colorArgb: 0xFF0F766E,
    );

    // Record expense of 1 500.00 ₽
    final expTx = await repo.recordExpenseOrIncome(
      kind: TransactionKind.expense,
      accountId: rubAcc.id,
      categoryId: 'cat_exp_1',
      amountMinor: 150000,
      occurredAt: DateTime.utc(2026, 11, 30, 23, 59, 59),
      note: 'Супермаркет',
    );

    // Edit expense from 1 500.00 ₽ to 2 000.00 ₽ -> balance should become 8 000.00 ₽
    await repo.replaceTransaction(
      existingTransactionId: expTx.id,
      kind: TransactionKind.expense,
      accountId: rubAcc.id,
      categoryId: 'cat_exp_1',
      amountMinor: 200000,
      occurredAt: DateTime.utc(2026, 11, 30, 23, 59, 59),
      note: 'Супермаркет (обновлено)',
    );

    // Cross-currency transfer: 4 625.00 ₽ -> $50.00
    await repo.recordTransfer(
      sourceAccountId: rubAcc.id,
      destinationAccountId: usdAcc.id,
      sourceAmountMinor: 462500,
      destinationAmountMinor: 5000,
      occurredAt: DateTime.utc(2026, 11, 30, 13),
      note: 'Покупка валюты',
    );

    final accountsAfter = await repo.watchAccounts().first;
    final rubUpdated = accountsAfter.firstWhere((a) => a.id == rubAcc.id);
    final usdUpdated = accountsAfter.firstWhere((a) => a.id == usdAcc.id);

    // 10 000 - 2 000 - 4 625 = 3 375.00 ₽
    expect(rubUpdated.cachedBalanceMinor, 337500);
    expect(usdUpdated.cachedBalanceMinor, 5000);

    // Reconcile USD account balance directly to $150.00
    await repo.updateAccount(
      accountId: usdAcc.id,
      name: 'Накопления USD',
      type: AccountType.savings,
      newBalanceMinor: 15000,
      iconKey: 'savings',
      colorArgb: 0xFF0F766E,
      includeInTotal: true,
    );

    // Archive & restore account
    await repo.setAccountArchived(usdAcc.id, archived: true);
    expect((await repo.watchAccounts().first).any((a) => a.id == usdAcc.id), isFalse);
    expect(
      (await repo.watchAccounts(includeArchived: true).first)
          .any((a) => a.id == usdAcc.id),
      isTrue,
    );
    await repo.setAccountArchived(usdAcc.id, archived: false);
    final restoredUsd =
        (await repo.watchAccounts().first).firstWhere((a) => a.id == usdAcc.id);
    expect(restoredUsd.cachedBalanceMinor, 15000);

    // Half-open [from, toExclusive) boundary includes 23:59:59 of Nov 30
    final novTx = await repo
        .watchTransactions(
          from: DateTime.utc(2026, 11, 1),
          toExclusive: DateTime.utc(2026, 12, 1),
        )
        .first;
    expect(novTx.length, 2);

    // JSON export contains valid snapshot
    final exported = jsonDecode(await repo.exportLedgerJson()) as Map<String, dynamic>;
    expect(exported['app'], 'Kapital');
    expect((exported['transactions'] as List<dynamic>).length, 2);

    // Client + Calendar Appointment + Atomic Wallet Payment + Daily Task
    final customBank = await repo.createAccount(
      name: 'Альфа-Банк Бизнес',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 500000, // 5 000.00 ₽
      iconKey: 'card',
      colorArgb: 0xFFB91C1C,
    );

    final client = await repo.upsertClient(
      name: 'Алексей Смирнов',
      phone: '+7 999 123-45-67',
      colorArgb: 0xFF0F766E,
    );

    final appt = await repo.scheduleAppointment(
      clientId: client.id,
      serviceTitle: 'Индивидуальный заказ',
      scheduledAt: DateTime.utc(2026, 11, 30, 15, 0),
      priceMinor: 750000, // 7 500.00 ₽
      currency: CurrencyCatalog.rub,
    );

    await repo.completeAppointmentWithPayment(
      appointmentId: appt.id,
      accountId: customBank.id,
      finalAmountMinor: 750000,
    );

    final updatedBank = (await repo.watchAccounts().first)
        .firstWhere((a) => a.id == customBank.id);
    // 5 000 + 7 500 = 12 500.00 ₽
    expect(updatedBank.cachedBalanceMinor, 1250000);

    final clientTx =
        await repo.watchTransactions(clientId: client.id).first;
    expect(clientTx.length, 1);
    expect(clientTx.first.amountMinor, 750000);

    // Daily schedule task create & complete
    final task = await repo.createDailyTask(
      title: 'Утренняя планёрка',
      scheduledAt: DateTime.utc(2026, 11, 30, 9, 0),
      priority: 2,
    );
    await repo.toggleDailyTask(task.id, isCompleted: true);
    final tasks = await repo.watchDailyTasks().first;
    expect(tasks.single.isCompleted, isTrue);

    // Work schedule persistence
    final sched = WorkScheduleConfig(
      enabled: true,
      workDays: 3,
      offDays: 1,
      anchorDate: DateTime(2026, 11, 1),
      presetName: '3/1',
    );
    await repo.saveWorkSchedule(sched);
    final loadedSched = await repo.watchWorkSchedule().first;
    expect(loadedSched, sched);
  });

  test('persists locale and resets all data atomically while preserving locale',
      () async {
    await repo.setLocaleCode('en');
    expect(await repo.watchLocaleCode().first, 'en');
    expect(await repo.watchOnboardingSeen().first, isFalse);
    await repo.setOnboardingSeen(seen: true);
    expect(await repo.watchOnboardingSeen().first, isTrue);

    final acc = await repo.createAccount(
      name: 'Work Wallet',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 500000,
      iconKey: 'card',
      colorArgb: 0xFF1E3A8A,
    );
    final client = await repo.upsertClient(
      name: 'Client One',
      colorArgb: 0xFF0F766E,
    );
    final appt = await repo.scheduleAppointment(
      clientId: client.id,
      serviceTitle: 'Service',
      scheduledAt: DateTime.utc(2026, 11, 30, 12, 0),
      priceMinor: 250000,
      currency: CurrencyCatalog.rub,
    );
    await repo.completeAppointmentWithPayment(
      appointmentId: appt.id,
      accountId: acc.id,
      finalAmountMinor: 250000,
    );
    await repo.upsertBudget(
      limitAmountMinor: 1000000,
      currency: CurrencyCatalog.rub,
    );
    await repo.upsertQuickNote(
      title: 'Test note',
      content: 'Body',
    );

    expect((await repo.watchTransactions().first).length, 1);
    expect((await repo.watchClients().first).length, 1);
    expect((await repo.watchQuickNotes().first).length, 1);
    expect(await repo.watchPendingSyncCount().first, greaterThan(0));

    await repo.resetAllData();

    expect(await repo.watchTransactions().first, isEmpty);
    expect(await repo.watchClients().first, isEmpty);
    expect(await repo.watchAppointments().first, isEmpty);
    expect(await repo.watchDailyTasks().first, isEmpty);
    expect(await repo.watchQuickNotes().first, isEmpty);
    expect(await repo.watchBudgets().first, isEmpty);
    expect(await repo.watchPendingSyncCount().first, 0);

    expect(await repo.watchAccounts().first, isEmpty);
    expect(await repo.watchCategories().first, isNotEmpty);
    expect(await repo.watchLocaleCode().first, 'en');
    expect(await repo.watchOnboardingSeen().first, isTrue);
  });

  test(
      'replaceTransaction relinks client & appointment and deleteAppointment reverts balance atomically',
      () async {
    final bank = await repo.createAccount(
      name: 'Сбербанк',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 500000,
      iconKey: 'card',
      colorArgb: 0xFF0F766E,
    );
    final clientA = await repo.upsertClient(
      name: 'Мария',
      colorArgb: 0xFF2563EB,
    );
    final clientB = await repo.upsertClient(
      name: 'Олег',
      colorArgb: 0xFF7C3AED,
    );

    final appt = await repo.scheduleAppointment(
      clientId: clientA.id,
      serviceTitle: 'Консультация',
      scheduledAt: DateTime.utc(2026, 12, 1, 10, 0),
      priceMinor: 400000,
      currency: CurrencyCatalog.rub,
    );

    await repo.completeAppointmentWithPayment(
      appointmentId: appt.id,
      accountId: bank.id,
      finalAmountMinor: 400000,
    );
    final payTx = (await repo.watchTransactions(clientId: clientA.id).first).single;

    expect(
      (await repo.watchAccounts().first)
          .firstWhere((a) => a.id == bank.id)
          .cachedBalanceMinor,
      900000,
    );

    await repo.replaceTransaction(
      existingTransactionId: payTx.id,
      kind: TransactionKind.income,
      accountId: bank.id,
      categoryId: 'cat_inc_clients',
      clientId: clientB.id,
      updateClientId: true,
      amountMinor: 600000,
      occurredAt: DateTime.utc(2026, 12, 1, 11, 0),
      note: 'Переоценка оплаты',
    );

    final bankAfterEdit = (await repo.watchAccounts().first)
        .firstWhere((a) => a.id == bank.id);
    expect(bankAfterEdit.cachedBalanceMinor, 1100000);

    expect(await repo.watchTransactions(clientId: clientA.id).first, isEmpty);
    final clientBTxs = await repo.watchTransactions(clientId: clientB.id).first;
    expect(clientBTxs.length, 1);
    expect(clientBTxs.single.amountMinor, 600000);

    final updatedAppt = (await repo.watchAppointments().first)
        .firstWhere((a) => a.id == appt.id);
    expect(updatedAppt.transactionId, clientBTxs.single.id);
    expect(updatedAppt.priceMinor, 600000);

    await repo.deleteAppointment(appt.id);

    expect(await repo.watchAppointments().first, isEmpty);
    expect(await repo.watchTransactions(clientId: clientB.id).first, isEmpty);
    final bankAfterDelete = (await repo.watchAccounts().first)
        .firstWhere((a) => a.id == bank.id);
    expect(bankAfterDelete.cachedBalanceMinor, 500000);
  });

  test('persists, pins, updates drawing strokes, and soft-deletes quick notes',
      () async {
    final drawing = encodeNoteStrokes(const [
      NoteStroke(
        colorArgb: 0xFF1C1917,
        strokeWidth: 4.5,
        points: [NoteStrokePoint(0.2, 0.2), NoteStrokePoint(0.8, 0.8)],
      ),
    ]);

    final note1 = await repo.upsertQuickNote(
      title: 'Работа',
      content: '14 декабря 11 00 ирина',
      drawingJson: drawing,
      colorArgb: 0xFFD97706,
    );
    final note2 = await repo.upsertQuickNote(
      title: 'Закреп',
      content: 'Ксюша 2500',
      isPinned: true,
    );

    final notes = await repo.watchQuickNotes().first;
    expect(notes.length, 2);
    expect(notes.first.id, note2.id); // Pinned comes first

    await repo.toggleNotePinned(note1.id, isPinned: true);
    final afterPin = await repo.watchQuickNotes().first;
    expect(afterPin.every((n) => n.isPinned), isTrue);

    await repo.deleteQuickNote(note2.id);
    final remaining = await repo.watchQuickNotes().first;
    expect(remaining.length, 1);
    expect(remaining.single.hasDrawing, isTrue);
    expect(remaining.single.strokes.single.points.length, 2);
  });

  test(
      'deleting or converting payment transaction reverts linked appointment and updates currency on account switch',
      () async {
    final rubAcc = await repo.createAccount(
      name: 'Т-Банк RUB',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 0,
      iconKey: 'card',
      colorArgb: 0xFF1E3A8A,
    );
    final usdAcc = await repo.createAccount(
      name: 'USD Кошелёк',
      type: AccountType.card,
      currency: CurrencyCatalog.usd,
      initialBalanceMinor: 0,
      iconKey: 'card',
      colorArgb: 0xFF0F766E,
    );
    final client = await repo.upsertClient(
      name: 'Анна',
      colorArgb: 0xFF2563EB,
    );
    final appt = await repo.scheduleAppointment(
      clientId: client.id,
      serviceTitle: 'Консультация',
      scheduledAt: DateTime.utc(2026, 12, 20, 14, 0),
      priceMinor: 500000,
      currency: CurrencyCatalog.rub,
    );

    await repo.completeAppointmentWithPayment(
      appointmentId: appt.id,
      accountId: rubAcc.id,
      finalAmountMinor: 500000,
    );
    final tx1 = (await repo.watchTransactions(clientId: client.id).first).single;

    // Move payment to USD account -> appointment currency must update to USD
    await repo.replaceTransaction(
      existingTransactionId: tx1.id,
      kind: TransactionKind.income,
      accountId: usdAcc.id,
      categoryId: 'cat_inc_clients',
      amountMinor: 5500,
      occurredAt: DateTime.utc(2026, 12, 20, 15, 0),
    );
    final apptAfterCurrencySwitch = (await repo.watchAppointments().first)
        .firstWhere((a) => a.id == appt.id);
    expect(apptAfterCurrencySwitch.currency.code, 'USD');
    expect(apptAfterCurrencySwitch.priceMinor, 5500);
    expect(apptAfterCurrencySwitch.accountId, usdAcc.id);

    // Delete the payment transaction -> appointment reverts back to scheduled & unlinked
    await repo.deleteTransaction(apptAfterCurrencySwitch.transactionId!);
    final apptAfterDelete = (await repo.watchAppointments().first)
        .firstWhere((a) => a.id == appt.id);
    expect(apptAfterDelete.status, AppointmentStatus.scheduled);
    expect(apptAfterDelete.transactionId, isNull);
    expect(apptAfterDelete.accountId, isNull);
    final usdAfterDelete = (await repo.watchAccounts().first)
        .firstWhere((a) => a.id == usdAcc.id);
    expect(usdAfterDelete.cachedBalanceMinor, 0);
  });

  test(
      'deleteClient removes unpaid scheduled appointments while keeping completed payment history',
      () async {
    final bank = await repo.createAccount(
      name: 'Карта',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 0,
      iconKey: 'card',
      colorArgb: 0xFF1E3A8A,
    );
    final client = await repo.upsertClient(
      name: 'Иван',
      colorArgb: 0xFF7C3AED,
    );
    final completedAppt = await repo.scheduleAppointment(
      clientId: client.id,
      serviceTitle: 'Прошлый визит',
      scheduledAt: DateTime.utc(2026, 12, 10, 10, 0),
      priceMinor: 300000,
      currency: CurrencyCatalog.rub,
    );
    await repo.completeAppointmentWithPayment(
      appointmentId: completedAppt.id,
      accountId: bank.id,
      finalAmountMinor: 300000,
    );
    await repo.scheduleAppointment(
      clientId: client.id,
      serviceTitle: 'Будущий визит',
      scheduledAt: DateTime.utc(2026, 12, 25, 12, 0),
      priceMinor: 350000,
      currency: CurrencyCatalog.rub,
    );

    await repo.deleteClient(client.id);

    expect(await repo.watchClients().first, isEmpty);
    final remainingAppts = await repo.watchAppointments().first;
    expect(remainingAppts.length, 1);
    expect(remainingAppts.single.id, completedAppt.id);
    expect(remainingAppts.single.status, AppointmentStatus.completed);
  });

  test(
      'persists theme mode and privacy mode and round-trips full JSON backup atomically',
      () async {
    await repo.setThemeModeCode('dark');
    await repo.setPrivacyMode(hidden: true);
    expect(await repo.watchThemeModeCode().first, 'dark');
    expect(await repo.watchPrivacyMode().first, isTrue);

    final rubAcc = await repo.createAccount(
      name: 'Основной RUB',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 1000000,
      iconKey: 'card',
      colorArgb: 0xFF1E3A8A,
    );
    await repo.setAccountSkin(rubAcc.id, 'naruto_kurama');
    expect((await repo.watchAccountSkins().first)[rubAcc.id], 'naruto_kurama');
    final usdAcc = await repo.createAccount(
      name: 'Резерв USD',
      type: AccountType.savings,
      currency: CurrencyCatalog.usd,
      initialBalanceMinor: 0,
      iconKey: 'savings',
      colorArgb: 0xFF0F766E,
    );
    await repo.recordTransfer(
      sourceAccountId: rubAcc.id,
      destinationAccountId: usdAcc.id,
      sourceAmountMinor: 92500,
      destinationAmountMinor: 1000,
      occurredAt: DateTime.utc(2026, 12, 15, 10, 0),
      note: 'Обмен валюты',
    );
    final client = await repo.upsertClient(
      name: 'Елена',
      phone: '+7 900 111-22-33',
      colorArgb: 0xFF0D9488,
    );
    await repo.scheduleAppointment(
      clientId: client.id,
      serviceTitle: 'Сессия',
      scheduledAt: DateTime.utc(2026, 12, 22, 16, 0),
      priceMinor: 450000,
      currency: CurrencyCatalog.rub,
    );
    await repo.createDailyTask(
      title: 'Проверить счета',
      scheduledAt: DateTime.utc(2026, 12, 22, 9, 0),
    );
    await repo.upsertBudget(
      limitAmountMinor: 2500000,
      currency: CurrencyCatalog.rub,
      categoryId: 'cat_exp_1',
    );
    await repo.upsertQuickNote(
      title: 'План',
      content: '22 декабря 16:00 Елена',
      isPinned: true,
    );

    final backupJson = await repo.exportLedgerJson();
    await repo.resetAllData();

    // Theme & privacy survived reset; data was wiped
    expect(await repo.watchThemeModeCode().first, 'dark');
    expect(await repo.watchPrivacyMode().first, isTrue);
    expect(await repo.watchAccounts().first, isEmpty);
    expect(await repo.watchClients().first, isEmpty);

    await repo.importLedgerJson(backupJson);

    final accounts = await repo.watchAccounts().first;
    expect(accounts.length, 2);
    expect(
      accounts.firstWhere((a) => a.id == rubAcc.id).cachedBalanceMinor,
      907500,
    );
    expect(
      accounts.firstWhere((a) => a.id == usdAcc.id).cachedBalanceMinor,
      1000,
    );
    final txs = await repo.watchTransactions().first;
    expect(txs.length, 1);
    expect(txs.single.kind, TransactionKind.transfer);
    expect(txs.single.destinationAccountId, usdAcc.id);
    expect(txs.single.destinationAmountMinor, 1000);
    expect((await repo.watchClients().first).single.name, 'Елена');
    expect((await repo.watchAppointments().first).length, 1);
    expect((await repo.watchDailyTasks().first).length, 1);
    expect((await repo.watchBudgets().first).length, 1);
    expect((await repo.watchQuickNotes().first).single.title, 'План');
    expect((await repo.watchAccountSkins().first)[rubAcc.id], 'naruto_kurama');
  });

  test('rejects incomplete or malformed backups without replacing current data',
      () async {
    final account = await repo.createAccount(
      name: 'Существующий счёт',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 123450,
      iconKey: 'card',
      colorArgb: 0xFF1E3A8A,
    );

    final incomplete =
        jsonDecode(await repo.exportLedgerJson()) as Map<String, dynamic>;
    incomplete.remove('quick_notes');
    await expectLater(
      repo.importLedgerJson(jsonEncode(incomplete)),
      throwsFormatException,
    );

    final malformed =
        jsonDecode(await repo.exportLedgerJson()) as Map<String, dynamic>;
    final accounts = malformed['accounts'] as List<dynamic>;
    (accounts.single as Map<String, dynamic>)['cached_balance_minor'] =
        'not-an-integer';
    await expectLater(
      repo.importLedgerJson(jsonEncode(malformed)),
      throwsFormatException,
    );

    final remaining = await repo.watchAccounts().first;
    expect(remaining.length, 1);
    expect(remaining.single.id, account.id);
    expect(remaining.single.cachedBalanceMinor, 123450);
  });

  test('rejects backups with duplicate account identifiers', () async {
    await repo.createAccount(
      name: 'Счёт',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 1000,
      iconKey: 'card',
      colorArgb: 0xFF1E3A8A,
    );
    final backup =
        jsonDecode(await repo.exportLedgerJson()) as Map<String, dynamic>;
    final accounts = backup['accounts'] as List<dynamic>;
    accounts.add(Map<String, dynamic>.from(accounts.single as Map));
    await expectLater(
      repo.importLedgerJson(jsonEncode(backup)),
      throwsFormatException,
    );
    expect((await repo.watchAccounts().first).length, 1);
  });
 
  test('service catalog survives backup restore and appointments keep price snapshots',
      () async {
    const service = ServiceOffering(
      id: 'service_consult',
      name: 'Консультация',
      priceMinor: 350000,
      currency: CurrencyCatalog.rub,
      durationMinutes: 45,
      description: 'Первичная встреча',
    );
    await repo.upsertService(service);
    expect((await repo.watchServices().first).single.priceMinor, 350000);

    final client = await repo.upsertClient(
      name: 'Клиент для услуги',
      colorArgb: 0xFF0F766E,
    );
    await repo.scheduleAppointment(
      clientId: client.id,
      serviceTitle: service.name,
      scheduledAt: DateTime.utc(2026, 12, 21, 12),
      priceMinor: service.priceMinor,
      currency: service.currency,
      durationMinutes: service.durationMinutes,
    );

    await repo.upsertService(
      ServiceOffering(
        id: service.id,
        name: service.name,
        priceMinor: 500000,
        currency: CurrencyCatalog.rub,
        durationMinutes: 60,
      ),
    );

    final appointmentSnapshot = (await repo.watchAppointments().first).single;
    expect(appointmentSnapshot.priceMinor, 350000);
    expect(appointmentSnapshot.durationMinutes, 45);

    final backup = await repo.exportLedgerJson();
    await repo.resetAllData();
    expect(await repo.watchServices().first, isEmpty);
    await repo.importLedgerJson(backup);

    final restoredService = (await repo.watchServices().first).single;
    expect(restoredService.priceMinor, 500000);
    expect(restoredService.durationMinutes, 60);
    final restoredAppointment = (await repo.watchAppointments().first).single;
    expect(restoredAppointment.priceMinor, 350000);
    expect(restoredAppointment.durationMinutes, 45);
  });
 
  test('keeps personal and business account purposes separate through backup restore',
      () async {
    final personal = await repo.createAccount(
      name: 'Личная карта',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 125000,
      iconKey: 'card',
      colorArgb: 0xFF1E3A8A,
    );
    final business = await repo.createAccount(
      name: 'Рабочий счёт',
      type: AccountType.card,
      currency: CurrencyCatalog.eur,
      initialBalanceMinor: 45000,
      iconKey: 'card',
      colorArgb: 0xFF0F766E,
    );

    await repo.setAccountPurpose(business.id, AccountPurpose.business);
    final purposesBefore = await repo.watchAccountPurposes().first;
    expect(purposesBefore[personal.id], isNull);
    expect(purposesBefore[business.id], AccountPurpose.business);

    final backup = await repo.exportLedgerJson();
    await repo.resetAllData();
    await repo.importLedgerJson(backup);

    final purposesAfter = await repo.watchAccountPurposes().first;
    expect(purposesAfter[business.id], AccountPurpose.business);
    expect(purposesAfter[personal.id], isNull);
  });

  test('inspects backup preview, rejects orphaned accounts, and normalizes legacy skin paths',
      () async {
    final acc = await repo.createAccount(
      name: 'Основная',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 500000,
      iconKey: 'card',
      colorArgb: 0xFF1E3A8A,
    );
    await repo.setAccountSkin(
      acc.id,
      'file:/var/mobile/Containers/Data/Application/OLD/Documents/card_skins/custom_1.jpg',
    );
    await repo.recordExpenseOrIncome(
      kind: TransactionKind.expense,
      accountId: acc.id,
      categoryId: 'cat_exp_1',
      amountMinor: 10000,
      occurredAt: DateTime.utc(2026, 12, 20, 10),
    );

    final exportedRaw = await repo.exportLedgerJson();
    final preview = repo.inspectLedgerJson(exportedRaw);
    expect(preview.backupVersion, 2);
    expect(preview.accountsCount, 1);
    expect(preview.transactionsCount, 1);
    expect(preview.exportedAt, isNotNull);
    expect(preview.warnings, isEmpty);

    // Export normalizes legacy absolute custom skin paths to portable relative form
    final exportedJson = jsonDecode(exportedRaw) as Map<String, dynamic>;
    final settings = exportedJson['settings'] as List<dynamic>;
    final skinsEntry = settings.cast<Map<String, dynamic>>().firstWhere(
          (s) => s['key'] == 'account_skins',
        );
    final skinsMap =
        jsonDecode(skinsEntry['value'] as String) as Map<String, dynamic>;
    expect(skinsMap[acc.id], 'file:card_skins/custom_1.jpg');

    // Orphaned transaction account_id must be rejected
    final orphanTxBackup = jsonDecode(exportedRaw) as Map<String, dynamic>;
    final txs = orphanTxBackup['transactions'] as List<dynamic>;
    (txs.first as Map<String, dynamic>)['account_id'] = 'missing_account_id';
    expect(
      () => repo.inspectLedgerJson(jsonEncode(orphanTxBackup)),
      throwsFormatException,
    );
  });

  test('coalesces repeated sync_outbox updates for the same entity and supports clearing',
      () async {
    final note = await repo.upsertQuickNote(
      title: 'Черновик 1',
      content: 'Первая версия',
    );
    final countAfterCreate = await repo.watchPendingSyncCount().first;

    // Editing the same note 4 more times must not add duplicate outbox rows
    for (var i = 2; i <= 5; i++) {
      await repo.upsertQuickNote(
        id: note.id,
        title: 'Черновик $i',
        content: 'Версия $i',
      );
    }
    expect(await repo.watchPendingSyncCount().first, countAfterCreate);

    await repo.clearPendingSyncOutbox();
    expect(await repo.watchPendingSyncCount().first, 0);
  });

  test('persists budget scopes, tax rate, and reminder minutes across backup restore',
      () async {
    final budget = await repo.upsertBudget(
      limitAmountMinor: 250000,
      currency: CurrencyCatalog.rub,
    );
    await repo.setBudgetScope(budget.id, BudgetScope.business);
    await repo.setBusinessTaxRateBps(600);
    await repo.setAppointmentReminderMinutes(60);
    await repo.setThemePresetCode('amoled');

    expect((await repo.watchBudgetScopes().first)[budget.id], BudgetScope.business);
    expect(await repo.watchBusinessTaxRateBps().first, 600);
    expect(await repo.watchAppointmentReminderMinutes().first, 60);
    expect(await repo.watchThemePresetCode().first, 'amoled');

    final backup = await repo.exportLedgerJson();
    await repo.resetAllData();
    expect(await repo.watchBusinessTaxRateBps().first, 400);
    expect(await repo.watchAppointmentReminderMinutes().first, 0);
    expect(await repo.watchThemePresetCode().first, 'obsidian');

    await repo.importLedgerJson(backup);
    expect((await repo.watchBudgetScopes().first)[budget.id], BudgetScope.business);
    expect(await repo.watchBusinessTaxRateBps().first, 600);
    expect(await repo.watchAppointmentReminderMinutes().first, 60);
    expect(await repo.watchThemePresetCode().first, 'amoled');
  });
}
