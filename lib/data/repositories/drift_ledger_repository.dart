import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/exchange_rate.dart';
import 'package:kapital/data/local/app_database.dart';
import 'package:kapital/data/repositories/drift_account_store.dart';
import 'package:kapital/data/repositories/drift_crm_store.dart';
import 'package:kapital/data/repositories/drift_notes_store.dart';
import 'package:kapital/data/repositories/drift_settings_store.dart';
import 'package:kapital/data/repositories/drift_transaction_store.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/backup_preview.dart';
import 'package:kapital/domain/models/budget.dart';
import 'package:kapital/domain/models/business_tax_summary.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/daily_task.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/domain/models/quick_note.dart';
import 'package:kapital/domain/models/work_schedule.dart';
import 'package:kapital/domain/repositories/ledger_repository.dart';

/// Offline-first repository coordinating atomic Drift stores for accounts,
/// transactions, CRM appointments, notes, and settings.
class DriftLedgerRepository implements LedgerRepository {
  DriftLedgerRepository(AppDatabase db)
      : _accounts = DriftAccountStore(db),
        _transactions = DriftTransactionStore(db),
        _notes = DriftNotesStore(db),
        _settings = DriftSettingsStore(db) {
    _crm = DriftCrmStore(db, _transactions);
  }

  final DriftAccountStore _accounts;
  final DriftTransactionStore _transactions;
  final DriftNotesStore _notes;
  final DriftSettingsStore _settings;
  late final DriftCrmStore _crm;

  @override
  Stream<List<Account>> watchAccounts({bool includeArchived = false}) =>
      _accounts.watchAccounts(includeArchived: includeArchived);

  @override
  Stream<List<Category>> watchCategories({CategoryKind? kind}) =>
      _accounts.watchCategories(kind: kind);

  @override
  Stream<List<FinancialTransaction>> watchTransactions({
    DateTime? from,
    DateTime? toExclusive,
    String? accountId,
    String? clientId,
    int? limit,
  }) =>
      _transactions.watchTransactions(
        from: from,
        toExclusive: toExclusive,
        accountId: accountId,
        clientId: clientId,
        limit: limit,
      );

  @override
  Stream<List<Budget>> watchBudgets() => _accounts.watchBudgets();

  @override
  Stream<List<Client>> watchClients() => _crm.watchClients();

  @override
  Stream<List<ClientAppointment>> watchAppointments({
    DateTime? from,
    DateTime? toExclusive,
    String? clientId,
  }) =>
      _crm.watchAppointments(
        from: from,
        toExclusive: toExclusive,
        clientId: clientId,
      );

  @override
  Stream<List<ServiceOffering>> watchServices() => _settings.watchServices();

  @override
  Stream<Map<String, AccountPurpose>> watchAccountPurposes() =>
      _settings.watchAccountPurposes();

  @override
  Stream<Map<String, BudgetScope>> watchBudgetScopes() =>
      _settings.watchBudgetScopes();

  @override
  Stream<int> watchBusinessTaxRateBps() => _settings.watchBusinessTaxRateBps();

  @override
  Stream<int> watchAppointmentReminderMinutes() =>
      _settings.watchAppointmentReminderMinutes();

  @override
  Stream<List<DailyTask>> watchDailyTasks({
    DateTime? from,
    DateTime? toExclusive,
  }) =>
      _crm.watchDailyTasks(from: from, toExclusive: toExclusive);

  @override
  Stream<List<QuickNote>> watchQuickNotes() => _notes.watchQuickNotes();

  @override
  Stream<List<ExchangeRate>> watchExchangeRates() =>
      _settings.watchExchangeRates();

  @override
  Stream<Currency> watchBaseCurrency() => _settings.watchBaseCurrency();

  @override
  Stream<String> watchLocaleCode() => _settings.watchLocaleCode();

  @override
  Stream<String> watchThemeModeCode() => _settings.watchThemeModeCode();

  @override
  Stream<String> watchThemePresetCode() => _settings.watchThemePresetCode();

  @override
  Stream<bool> watchPrivacyMode() => _settings.watchPrivacyMode();

  @override
  Stream<bool> watchAppLockEnabled() => _settings.watchAppLockEnabled();

  @override
  Stream<Map<String, String>> watchAccountSkins() =>
      _settings.watchAccountSkins();

  @override
  Stream<bool> watchOnboardingSeen() => _settings.watchOnboardingSeen();

  @override
  Stream<WorkScheduleConfig> watchWorkSchedule() =>
      _settings.watchWorkSchedule();

  @override
  Stream<int> watchPendingSyncCount() => _settings.watchPendingSyncCount();

  @override
  Future<Account> createAccount({
    required String name,
    required AccountType type,
    required Currency currency,
    required int initialBalanceMinor,
    required String iconKey,
    required int colorArgb,
    bool includeInTotal = true,
  }) =>
      _accounts.createAccount(
        name: name,
        type: type,
        currency: currency,
        initialBalanceMinor: initialBalanceMinor,
        iconKey: iconKey,
        colorArgb: colorArgb,
        includeInTotal: includeInTotal,
      );

  @override
  Future<void> updateAccount({
    required String accountId,
    required String name,
    required AccountType type,
    required int newBalanceMinor,
    required String iconKey,
    required int colorArgb,
    required bool includeInTotal,
  }) =>
      _accounts.updateAccount(
        accountId: accountId,
        name: name,
        type: type,
        newBalanceMinor: newBalanceMinor,
        iconKey: iconKey,
        colorArgb: colorArgb,
        includeInTotal: includeInTotal,
      );

  @override
  Future<void> setAccountArchived(String accountId, {required bool archived}) =>
      _accounts.setAccountArchived(accountId, archived: archived);

  @override
  Future<void> setAccountPurpose(String accountId, AccountPurpose purpose) =>
      _settings.setAccountPurpose(accountId, purpose);

  @override
  Future<void> setBudgetScope(String budgetId, BudgetScope scope) =>
      _settings.setBudgetScope(budgetId, scope);

  @override
  Future<void> setBusinessTaxRateBps(int rateBps) =>
      _settings.setBusinessTaxRateBps(rateBps);

  @override
  Future<void> setAppointmentReminderMinutes(int minutes) =>
      _settings.setAppointmentReminderMinutes(minutes);

  @override
  Future<Category> createCategory({
    required String name,
    required CategoryKind kind,
    required String iconKey,
    required int colorArgb,
  }) =>
      _accounts.createCategory(
        name: name,
        kind: kind,
        iconKey: iconKey,
        colorArgb: colorArgb,
      );

  @override
  Future<FinancialTransaction> recordExpenseOrIncome({
    required TransactionKind kind,
    required String accountId,
    required String categoryId,
    required int amountMinor,
    required DateTime occurredAt,
    String? clientId,
    String? note,
  }) =>
      _transactions.recordExpenseOrIncome(
        kind: kind,
        accountId: accountId,
        categoryId: categoryId,
        amountMinor: amountMinor,
        occurredAt: occurredAt,
        clientId: clientId,
        note: note,
      );

  @override
  Future<FinancialTransaction> recordTransfer({
    required String sourceAccountId,
    required String destinationAccountId,
    required int sourceAmountMinor,
    required int destinationAmountMinor,
    required DateTime occurredAt,
    String? note,
  }) =>
      _transactions.recordTransfer(
        sourceAccountId: sourceAccountId,
        destinationAccountId: destinationAccountId,
        sourceAmountMinor: sourceAmountMinor,
        destinationAmountMinor: destinationAmountMinor,
        occurredAt: occurredAt,
        note: note,
      );

  @override
  Future<void> replaceTransaction({
    required String existingTransactionId,
    required TransactionKind kind,
    required String accountId,
    required int amountMinor,
    required DateTime occurredAt,
    String? categoryId,
    String? clientId,
    bool updateClientId = false,
    String? destinationAccountId,
    int? destinationAmountMinor,
    String? note,
  }) =>
      _transactions.replaceTransaction(
        existingTransactionId: existingTransactionId,
        kind: kind,
        accountId: accountId,
        amountMinor: amountMinor,
        occurredAt: occurredAt,
        categoryId: categoryId,
        clientId: clientId,
        updateClientId: updateClientId,
        destinationAccountId: destinationAccountId,
        destinationAmountMinor: destinationAmountMinor,
        note: note,
      );

  @override
  Future<void> deleteTransaction(String transactionId) =>
      _transactions.deleteTransaction(transactionId);

  @override
  Future<Client> upsertClient({
    String? id,
    required String name,
    required int colorArgb,
    String? phone,
    String? note,
  }) =>
      _crm.upsertClient(
        id: id,
        name: name,
        colorArgb: colorArgb,
        phone: phone,
        note: note,
      );

  @override
  Future<void> deleteClient(String clientId) => _crm.deleteClient(clientId);

  @override
  Future<void> upsertService(ServiceOffering service) =>
      _settings.upsertService(service);

  @override
  Future<void> deleteService(String serviceId) =>
      _settings.deleteService(serviceId);

  @override
  Future<ClientAppointment> scheduleAppointment({
    required String clientId,
    required String serviceTitle,
    required DateTime scheduledAt,
    required int priceMinor,
    required Currency currency,
    int durationMinutes = 60,
    String? note,
  }) =>
      _crm.scheduleAppointment(
        clientId: clientId,
        serviceTitle: serviceTitle,
        scheduledAt: scheduledAt,
        priceMinor: priceMinor,
        currency: currency,
        durationMinutes: durationMinutes,
        note: note,
      );

  @override
  Future<void> completeAppointmentWithPayment({
    required String appointmentId,
    required String accountId,
    required int finalAmountMinor,
  }) =>
      _crm.completeAppointmentWithPayment(
        appointmentId: appointmentId,
        accountId: accountId,
        finalAmountMinor: finalAmountMinor,
      );

  @override
  Future<void> deleteAppointment(String appointmentId) =>
      _crm.deleteAppointment(appointmentId);

  @override
  Future<DailyTask> createDailyTask({
    required String title,
    required DateTime scheduledAt,
    int durationMinutes = 30,
    int priority = 0,
    int colorArgb = 0xFF0F766E,
    String? note,
  }) =>
      _crm.createDailyTask(
        title: title,
        scheduledAt: scheduledAt,
        durationMinutes: durationMinutes,
        priority: priority,
        colorArgb: colorArgb,
        note: note,
      );

  @override
  Future<void> toggleDailyTask(String taskId, {required bool isCompleted}) =>
      _crm.toggleDailyTask(taskId, isCompleted: isCompleted);

  @override
  Future<void> deleteDailyTask(String taskId) => _crm.deleteDailyTask(taskId);

  @override
  Future<QuickNote> upsertQuickNote({
    String? id,
    required String title,
    required String content,
    String? drawingJson,
    bool isPinned = false,
    int colorArgb = 0,
  }) =>
      _notes.upsertQuickNote(
        id: id,
        title: title,
        content: content,
        drawingJson: drawingJson,
        isPinned: isPinned,
        colorArgb: colorArgb,
      );

  @override
  Future<void> toggleNotePinned(String noteId, {required bool isPinned}) =>
      _notes.toggleNotePinned(noteId, isPinned: isPinned);

  @override
  Future<void> deleteQuickNote(String noteId) =>
      _notes.deleteQuickNote(noteId);

  @override
  Future<Budget> upsertBudget({
    required int limitAmountMinor,
    required Currency currency,
    String? categoryId,
    bool carryOver = false,
  }) =>
      _accounts.upsertBudget(
        limitAmountMinor: limitAmountMinor,
        currency: currency,
        categoryId: categoryId,
        carryOver: carryOver,
      );

  @override
  Future<void> deleteBudget(String budgetId) =>
      _accounts.deleteBudget(budgetId);

  @override
  Future<void> upsertExchangeRate(ExchangeRate rate) =>
      _settings.upsertExchangeRate(rate);

  @override
  Future<void> setBaseCurrency(Currency currency) =>
      _settings.setBaseCurrency(currency);

  @override
  Future<void> setLocaleCode(String localeCode) =>
      _settings.setLocaleCode(localeCode);

  @override
  Future<void> setThemeModeCode(String mode) =>
      _settings.setThemeModeCode(mode);

  @override
  Future<void> setThemePresetCode(String presetCode) =>
      _settings.setThemePresetCode(presetCode);

  @override
  Future<void> setPrivacyMode({required bool hidden}) =>
      _settings.setPrivacyMode(hidden: hidden);

  @override
  Future<void> setAppLockEnabled({required bool enabled}) =>
      _settings.setAppLockEnabled(enabled: enabled);

  @override
  Future<void> setAccountSkin(String accountId, String? skinId) =>
      _settings.setAccountSkin(accountId, skinId);

  @override
  Future<void> setOnboardingSeen({required bool seen}) =>
      _settings.setOnboardingSeen(seen: seen);

  @override
  Future<void> saveWorkSchedule(WorkScheduleConfig config) =>
      _settings.saveWorkSchedule(config);

  @override
  Future<void> resetAllData() => _settings.resetAllData();

  @override
  Future<String> exportLedgerJson() => _settings.exportLedgerJson();

  @override
  BackupPreview inspectLedgerJson(String jsonString) =>
      _settings.inspectLedgerJson(jsonString);

  @override
  Future<void> importLedgerJson(String jsonString) =>
      _settings.importLedgerJson(jsonString);

  @override
  Future<void> clearPendingSyncOutbox() => _settings.clearPendingSyncOutbox();
}
