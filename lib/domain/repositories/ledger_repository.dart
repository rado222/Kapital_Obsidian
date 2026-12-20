import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/exchange_rate.dart';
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

abstract interface class LedgerRepository {
  Stream<List<Account>> watchAccounts({bool includeArchived = false});
  Stream<List<Category>> watchCategories({CategoryKind? kind});
  Stream<List<FinancialTransaction>> watchTransactions({
    DateTime? from,
    DateTime? toExclusive,
    String? accountId,
    String? clientId,
    int? limit,
  });
  Stream<List<Budget>> watchBudgets();
  Stream<List<Client>> watchClients();
  Stream<List<ClientAppointment>> watchAppointments({
    DateTime? from,
    DateTime? toExclusive,
    String? clientId,
  });
  Stream<List<ServiceOffering>> watchServices();
  Stream<Map<String, AccountPurpose>> watchAccountPurposes();
  Stream<Map<String, BudgetScope>> watchBudgetScopes();
  Stream<int> watchBusinessTaxRateBps();
  Stream<int> watchAppointmentReminderMinutes();
  Stream<List<DailyTask>> watchDailyTasks({
    DateTime? from,
    DateTime? toExclusive,
  });
  Stream<List<QuickNote>> watchQuickNotes();
  Stream<List<ExchangeRate>> watchExchangeRates();
  Stream<Currency> watchBaseCurrency();
  Stream<String> watchLocaleCode();
  Stream<String> watchThemeModeCode();
  Stream<String> watchThemePresetCode();
  Stream<bool> watchPrivacyMode();
  Stream<bool> watchAppLockEnabled();
  Stream<Map<String, String>> watchAccountSkins();
  Stream<bool> watchOnboardingSeen();
  Stream<WorkScheduleConfig> watchWorkSchedule();
  Stream<int> watchPendingSyncCount();

  Future<Account> createAccount({
    required String name,
    required AccountType type,
    required Currency currency,
    required int initialBalanceMinor,
    required String iconKey,
    required int colorArgb,
    bool includeInTotal = true,
  });

  Future<void> updateAccount({
    required String accountId,
    required String name,
    required AccountType type,
    required int newBalanceMinor,
    required String iconKey,
    required int colorArgb,
    required bool includeInTotal,
  });

  Future<void> setAccountArchived(String accountId, {required bool archived});
  Future<void> setAccountPurpose(String accountId, AccountPurpose purpose);
  Future<void> setBudgetScope(String budgetId, BudgetScope scope);
  Future<void> setBusinessTaxRateBps(int rateBps);
  Future<void> setAppointmentReminderMinutes(int minutes);

  Future<Category> createCategory({
    required String name,
    required CategoryKind kind,
    required String iconKey,
    required int colorArgb,
  });

  Future<FinancialTransaction> recordExpenseOrIncome({
    required TransactionKind kind,
    required String accountId,
    required String categoryId,
    required int amountMinor,
    required DateTime occurredAt,
    String? clientId,
    String? note,
  });

  Future<FinancialTransaction> recordTransfer({
    required String sourceAccountId,
    required String destinationAccountId,
    required int sourceAmountMinor,
    required int destinationAmountMinor,
    required DateTime occurredAt,
    String? note,
  });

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
  });

  Future<void> deleteTransaction(String transactionId);

  Future<Client> upsertClient({
    String? id,
    required String name,
    required int colorArgb,
    String? phone,
    String? note,
  });

  Future<void> deleteClient(String clientId);

  Future<void> upsertService(ServiceOffering service);

  Future<void> deleteService(String serviceId);

  Future<ClientAppointment> scheduleAppointment({
    required String clientId,
    required String serviceTitle,
    required DateTime scheduledAt,
    required int priceMinor,
    required Currency currency,
    int durationMinutes = 60,
    String? note,
  });

  Future<void> completeAppointmentWithPayment({
    required String appointmentId,
    required String accountId,
    required int finalAmountMinor,
  });

  Future<void> deleteAppointment(String appointmentId);

  Future<DailyTask> createDailyTask({
    required String title,
    required DateTime scheduledAt,
    int durationMinutes = 30,
    int priority = 0,
    int colorArgb = 0xFF0F766E,
    String? note,
  });

  Future<void> toggleDailyTask(String taskId, {required bool isCompleted});

  Future<void> deleteDailyTask(String taskId);

  Future<QuickNote> upsertQuickNote({
    String? id,
    required String title,
    required String content,
    String? drawingJson,
    bool isPinned = false,
    int colorArgb = 0,
  });

  Future<void> toggleNotePinned(String noteId, {required bool isPinned});

  Future<void> deleteQuickNote(String noteId);

  Future<Budget> upsertBudget({
    required int limitAmountMinor,
    required Currency currency,
    String? categoryId,
    bool carryOver = false,
  });

  Future<void> deleteBudget(String budgetId);

  Future<void> upsertExchangeRate(ExchangeRate rate);

  Future<void> setBaseCurrency(Currency currency);

  Future<void> setLocaleCode(String localeCode);

  Future<void> setThemeModeCode(String mode);

  Future<void> setThemePresetCode(String presetCode);

  Future<void> setPrivacyMode({required bool hidden});

  Future<void> setAppLockEnabled({required bool enabled});

  Future<void> setAccountSkin(String accountId, String? skinId);

  Future<void> setOnboardingSeen({required bool seen});

  Future<void> saveWorkSchedule(WorkScheduleConfig config);

  Future<void> resetAllData();

  Future<String> exportLedgerJson();

  BackupPreview inspectLedgerJson(String jsonString);

  Future<void> importLedgerJson(String jsonString);

  Future<void> clearPendingSyncOutbox();
}
