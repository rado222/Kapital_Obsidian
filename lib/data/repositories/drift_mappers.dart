import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/data/local/app_database.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/budget.dart';
import 'package:kapital/domain/models/category.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/daily_task.dart';
import 'package:kapital/domain/models/financial_transaction.dart';
import 'package:kapital/domain/models/quick_note.dart';

/// Shared Drift mapping and outbox helpers used across data stores.
String? cleanOptionalText(String? value) {
  final trimmed = value?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}

Future<void> enqueueSyncOutbox(
  AppDatabase db, {
  required String entityTable,
  required String entityId,
  required String operation,
  required Map<String, Object?> payload,
  required DateTime now,
}) async {
  // Coalesce repeated pending changes for the same entity so sync_outbox stays
  // bounded by the number of modified entities rather than growing unboundedly.
  await (db.delete(db.syncOutboxTable)
        ..where(
          (t) =>
              t.entityTable.equals(entityTable) &
              t.entityId.equals(entityId),
        ))
      .go();
  await db.into(db.syncOutboxTable).insert(
        SyncOutboxTableCompanion.insert(
          entityTable: entityTable,
          entityId: entityId,
          operation: operation,
          payloadJson: jsonEncode(payload),
          createdAt: now,
        ),
      );
}

Account mapAccountRow(AccountRow r) => Account(
      id: r.id,
      name: r.name,
      type: AccountType.fromKey(r.type),
      currency: CurrencyCatalog.byCode(r.currencyCode),
      initialBalanceMinor: r.initialBalanceMinor,
      cachedBalanceMinor: r.cachedBalanceMinor,
      iconKey: r.iconKey,
      colorArgb: r.colorArgb,
      includeInTotal: r.includeInTotal,
      isArchived: r.isArchived,
      sortOrder: r.sortOrder,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );

Category mapCategoryRow(CategoryRow r) => Category(
      id: r.id,
      parentId: r.parentId,
      name: r.name,
      kind: CategoryKind.fromKey(r.kind),
      iconKey: r.iconKey,
      colorArgb: r.colorArgb,
      isSystem: r.isSystem,
      isArchived: r.isArchived,
      sortOrder: r.sortOrder,
    );

FinancialTransaction mapTransactionRow(TransactionRow r) => FinancialTransaction(
      id: r.id,
      kind: TransactionKind.fromKey(r.kind),
      accountId: r.accountId,
      currency: CurrencyCatalog.byCode(r.currencyCode),
      amountMinor: r.amountMinor,
      destinationAccountId: r.destinationAccountId,
      destinationCurrency: r.destinationCurrencyCode == null
          ? null
          : CurrencyCatalog.byCode(r.destinationCurrencyCode!),
      destinationAmountMinor: r.destinationAmountMinor,
      categoryId: r.categoryId,
      clientId: r.clientId,
      note: r.note,
      occurredAt: r.occurredAt,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );

Budget mapBudgetRow(BudgetRow r) => Budget(
      id: r.id,
      categoryId: r.categoryId,
      limitAmountMinor: r.limitAmountMinor,
      currency: CurrencyCatalog.byCode(r.currencyCode),
      carryOver: r.carryOver,
      updatedAt: r.updatedAt,
    );

Client mapClientRow(ClientRow r) => Client(
      id: r.id,
      name: r.name,
      phone: r.phone,
      note: r.note,
      colorArgb: r.colorArgb,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );

ClientAppointment mapAppointmentRow(ClientAppointmentRow r) => ClientAppointment(
      id: r.id,
      clientId: r.clientId,
      serviceTitle: r.serviceTitle,
      scheduledAt: r.scheduledAt,
      durationMinutes: r.durationMinutes,
      priceMinor: r.priceMinor,
      currency: CurrencyCatalog.byCode(r.currencyCode),
      status: AppointmentStatus.fromKey(r.status),
      accountId: r.accountId,
      transactionId: r.transactionId,
      note: r.note,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );

DailyTask mapDailyTaskRow(DailyTaskRow r) => DailyTask(
      id: r.id,
      title: r.title,
      scheduledAt: r.scheduledAt,
      durationMinutes: r.durationMinutes,
      priority: r.priority,
      isCompleted: r.isCompleted,
      colorArgb: r.colorArgb,
      note: r.note,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );

QuickNote mapQuickNoteRow(QuickNoteRow r) => QuickNote(
      id: r.id,
      title: r.title,
      content: r.content,
      drawingJson: r.drawingJson,
      isPinned: r.isPinned,
      colorArgb: r.colorArgb,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );
