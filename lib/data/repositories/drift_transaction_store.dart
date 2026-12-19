import 'package:drift/drift.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/utils/id_generator.dart';
import 'package:kapital/data/local/app_database.dart';
import 'package:kapital/data/repositories/drift_mappers.dart';
import 'package:kapital/domain/models/financial_transaction.dart';

/// Handles atomic Drift financial transaction writes, balance updates, and reversals.
class DriftTransactionStore {
  DriftTransactionStore(this._db);

  final AppDatabase _db;

  Stream<List<FinancialTransaction>> watchTransactions({
    DateTime? from,
    DateTime? toExclusive,
    String? accountId,
    String? clientId,
    int? limit,
  }) {
    final query = _db.select(_db.transactionsTable)
      ..where((t) {
        Expression<bool> predicate = t.deletedAt.isNull();
        if (from != null) {
          predicate = predicate & t.occurredAt.isBiggerOrEqualValue(from);
        }
        if (toExclusive != null) {
          predicate = predicate & t.occurredAt.isSmallerThanValue(toExclusive);
        }
        if (accountId != null) {
          predicate = predicate &
              (t.accountId.equals(accountId) |
                  t.destinationAccountId.equals(accountId));
        }
        if (clientId != null) {
          predicate = predicate & t.clientId.equals(clientId);
        }
        return predicate;
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.createdAt),
      ]);

    if (limit != null) {
      query.limit(limit);
    }

    return query.watch().map((rows) => rows.map(mapTransactionRow).toList());
  }

  Future<FinancialTransaction> recordExpenseOrIncome({
    required TransactionKind kind,
    required String accountId,
    required String categoryId,
    required int amountMinor,
    required DateTime occurredAt,
    String? clientId,
    String? note,
  }) async {
    if (kind == TransactionKind.transfer) {
      throw ArgumentError('Use recordTransfer for transfer transactions.');
    }
    if (amountMinor <= 0) {
      throw ArgumentError('Transaction amountMinor must be strictly positive.');
    }

    final now = DateTime.now().toUtc();
    final id = IdGenerator.newId();

    return _db.transaction(() async {
      return insertExpenseOrIncomeInternal(
        id: id,
        kind: kind,
        accountId: accountId,
        categoryId: categoryId,
        amountMinor: amountMinor,
        occurredAt: occurredAt,
        clientId: clientId,
        note: note,
        now: now,
      );
    });
  }

  Future<FinancialTransaction> recordTransfer({
    required String sourceAccountId,
    required String destinationAccountId,
    required int sourceAmountMinor,
    required int destinationAmountMinor,
    required DateTime occurredAt,
    String? note,
  }) async {
    if (sourceAccountId == destinationAccountId) {
      throw ArgumentError('Source and destination accounts must differ.');
    }
    if (sourceAmountMinor <= 0 || destinationAmountMinor <= 0) {
      throw ArgumentError('Transfer amounts must be strictly positive.');
    }

    final now = DateTime.now().toUtc();
    final id = IdGenerator.newId();

    return _db.transaction(() async {
      return _insertTransferInternal(
        id: id,
        sourceAccountId: sourceAccountId,
        destinationAccountId: destinationAccountId,
        sourceAmountMinor: sourceAmountMinor,
        destinationAmountMinor: destinationAmountMinor,
        occurredAt: occurredAt,
        note: note,
        now: now,
      );
    });
  }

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
  }) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final oldRow = await (_db.select(_db.transactionsTable)
            ..where((t) => t.id.equals(existingTransactionId)))
          .getSingleOrNull();
      final linkedAppointments = await (_db.select(_db.clientAppointmentsTable)
            ..where(
              (t) =>
                  t.transactionId.equals(existingTransactionId) &
                  t.deletedAt.isNull(),
            ))
          .get();
      final preservedClientId = updateClientId ? clientId : oldRow?.clientId;
      await softDeleteAndRevertInternal(existingTransactionId, now);

      if (kind == TransactionKind.transfer) {
        if (destinationAccountId == null || destinationAmountMinor == null) {
          throw ArgumentError('Transfer requires destination account & amount.');
        }
        await _insertTransferInternal(
          id: IdGenerator.newId(),
          sourceAccountId: accountId,
          destinationAccountId: destinationAccountId,
          sourceAmountMinor: amountMinor,
          destinationAmountMinor: destinationAmountMinor,
          occurredAt: occurredAt,
          note: note,
          now: now,
        );
        await _revertAppointmentsInternal(linkedAppointments, now);
      } else {
        if (categoryId == null) {
          throw ArgumentError('Expense/Income requires categoryId.');
        }
        final replacementId = IdGenerator.newId();
        final replacement = await insertExpenseOrIncomeInternal(
          id: replacementId,
          kind: kind,
          accountId: accountId,
          categoryId: categoryId,
          amountMinor: amountMinor,
          occurredAt: occurredAt,
          clientId: preservedClientId,
          note: note,
          now: now,
        );

        if (kind == TransactionKind.income) {
          for (final appt in linkedAppointments) {
            await (_db.update(_db.clientAppointmentsTable)
                  ..where((t) => t.id.equals(appt.id)))
                .write(
              ClientAppointmentsTableCompanion(
                transactionId: Value(replacementId),
                priceMinor: Value(amountMinor),
                currencyCode: Value(replacement.currency.code),
                accountId: Value(accountId),
                updatedAt: Value(now),
              ),
            );
            await enqueueSyncOutbox(
              _db,
              entityTable: 'client_appointments',
              entityId: appt.id,
              operation: 'upsert',
              payload: {
                'id': appt.id,
                'status': appt.status,
                'price_minor': amountMinor,
                'currency_code': replacement.currency.code,
                'account_id': accountId,
                'transaction_id': replacementId,
                'updated_at': now.toIso8601String(),
              },
              now: now,
            );
          }
        } else {
          await _revertAppointmentsInternal(linkedAppointments, now);
        }
      }
    });
  }

  Future<void> deleteTransaction(String transactionId) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await softDeleteAndRevertInternal(
        transactionId,
        now,
        revertLinkedAppointments: true,
      );
    });
  }

  Future<FinancialTransaction> insertExpenseOrIncomeInternal({
    required String id,
    required TransactionKind kind,
    required String accountId,
    required String categoryId,
    required int amountMinor,
    required DateTime occurredAt,
    required DateTime now,
    String? clientId,
    String? note,
  }) async {
    final accountRow = await (_db.select(_db.accountsTable)
          ..where((t) => t.id.equals(accountId) & t.deletedAt.isNull()))
        .getSingle();

    final delta = kind == TransactionKind.income ? amountMinor : -amountMinor;
    await _adjustBalance(accountId, accountRow.cachedBalanceMinor + delta, now);
    final cleanNote = cleanOptionalText(note);

    await _db.into(_db.transactionsTable).insert(
          TransactionsTableCompanion.insert(
            id: id,
            kind: kind.storageKey,
            accountId: accountId,
            currencyCode: accountRow.currencyCode,
            amountMinor: amountMinor,
            categoryId: Value(categoryId),
            clientId: Value(clientId),
            note: Value(cleanNote),
            occurredAt: occurredAt,
            createdAt: now,
            updatedAt: now,
          ),
        );

    await enqueueSyncOutbox(
      _db,
      entityTable: 'transactions',
      entityId: id,
      operation: 'upsert',
      payload: {
        'id': id,
        'kind': kind.storageKey,
        'account_id': accountId,
        'currency_code': accountRow.currencyCode,
        'amount_minor': amountMinor,
        'category_id': categoryId,
        'client_id': clientId,
        'note': cleanNote,
        'occurred_at': occurredAt.toUtc().toIso8601String(),
        'updated_at': now.toIso8601String(),
      },
      now: now,
    );

    return FinancialTransaction(
      id: id,
      kind: kind,
      accountId: accountId,
      currency: CurrencyCatalog.byCode(accountRow.currencyCode),
      amountMinor: amountMinor,
      categoryId: categoryId,
      clientId: clientId,
      note: cleanNote,
      occurredAt: occurredAt,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<FinancialTransaction> _insertTransferInternal({
    required String id,
    required String sourceAccountId,
    required String destinationAccountId,
    required int sourceAmountMinor,
    required int destinationAmountMinor,
    required DateTime occurredAt,
    required DateTime now,
    String? note,
  }) async {
    final sourceRow = await (_db.select(_db.accountsTable)
          ..where((t) => t.id.equals(sourceAccountId) & t.deletedAt.isNull()))
        .getSingle();
    final destRow = await (_db.select(_db.accountsTable)
          ..where(
            (t) => t.id.equals(destinationAccountId) & t.deletedAt.isNull(),
          ))
        .getSingle();

    final cleanNote = cleanOptionalText(note);

    await _adjustBalance(
      sourceAccountId,
      sourceRow.cachedBalanceMinor - sourceAmountMinor,
      now,
    );
    await _adjustBalance(
      destinationAccountId,
      destRow.cachedBalanceMinor + destinationAmountMinor,
      now,
    );

    await _db.into(_db.transactionsTable).insert(
          TransactionsTableCompanion.insert(
            id: id,
            kind: TransactionKind.transfer.storageKey,
            accountId: sourceAccountId,
            currencyCode: sourceRow.currencyCode,
            amountMinor: sourceAmountMinor,
            destinationAccountId: Value(destinationAccountId),
            destinationCurrencyCode: Value(destRow.currencyCode),
            destinationAmountMinor: Value(destinationAmountMinor),
            note: Value(cleanNote),
            occurredAt: occurredAt,
            createdAt: now,
            updatedAt: now,
          ),
        );

    await enqueueSyncOutbox(
      _db,
      entityTable: 'transactions',
      entityId: id,
      operation: 'upsert',
      payload: {
        'id': id,
        'kind': 'transfer',
        'account_id': sourceAccountId,
        'currency_code': sourceRow.currencyCode,
        'amount_minor': sourceAmountMinor,
        'destination_account_id': destinationAccountId,
        'destination_currency_code': destRow.currencyCode,
        'destination_amount_minor': destinationAmountMinor,
        'note': cleanNote,
        'occurred_at': occurredAt.toUtc().toIso8601String(),
        'updated_at': now.toIso8601String(),
      },
      now: now,
    );

    return FinancialTransaction(
      id: id,
      kind: TransactionKind.transfer,
      accountId: sourceAccountId,
      currency: CurrencyCatalog.byCode(sourceRow.currencyCode),
      amountMinor: sourceAmountMinor,
      destinationAccountId: destinationAccountId,
      destinationCurrency: CurrencyCatalog.byCode(destRow.currencyCode),
      destinationAmountMinor: destinationAmountMinor,
      note: cleanNote,
      occurredAt: occurredAt,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> softDeleteAndRevertInternal(
    String transactionId,
    DateTime now, {
    bool revertLinkedAppointments = false,
  }) async {
    final txRow = await (_db.select(_db.transactionsTable)
          ..where((t) => t.id.equals(transactionId) & t.deletedAt.isNull()))
        .getSingleOrNull();
    if (txRow == null) return;

    final kind = TransactionKind.fromKey(txRow.kind);
    final sourceAcc = await (_db.select(_db.accountsTable)
          ..where((t) => t.id.equals(txRow.accountId)))
        .getSingleOrNull();

    if (sourceAcc != null) {
      final revertDelta =
          kind == TransactionKind.income ? -txRow.amountMinor : txRow.amountMinor;
      await _adjustBalance(
        sourceAcc.id,
        sourceAcc.cachedBalanceMinor + revertDelta,
        now,
      );
    }

    if (kind == TransactionKind.transfer &&
        txRow.destinationAccountId != null &&
        txRow.destinationAmountMinor != null) {
      final destAcc = await (_db.select(_db.accountsTable)
            ..where((t) => t.id.equals(txRow.destinationAccountId!)))
          .getSingleOrNull();
      if (destAcc != null) {
        await _adjustBalance(
          destAcc.id,
          destAcc.cachedBalanceMinor - txRow.destinationAmountMinor!,
          now,
        );
      }
    }

    await (_db.update(_db.transactionsTable)
          ..where((t) => t.id.equals(transactionId)))
        .write(
      TransactionsTableCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
      ),
    );

    await enqueueSyncOutbox(
      _db,
      entityTable: 'transactions',
      entityId: transactionId,
      operation: 'delete',
      payload: {
        'id': transactionId,
        'deleted_at': now.toIso8601String(),
      },
      now: now,
    );

    if (revertLinkedAppointments) {
      final linkedAppointments = await (_db.select(_db.clientAppointmentsTable)
            ..where(
              (t) =>
                  t.transactionId.equals(transactionId) &
                  t.deletedAt.isNull(),
            ))
          .get();
      await _revertAppointmentsInternal(linkedAppointments, now);
    }
  }

  Future<void> _revertAppointmentsInternal(
    List<ClientAppointmentRow> appointments,
    DateTime now,
  ) async {
    for (final appt in appointments) {
      await (_db.update(_db.clientAppointmentsTable)
            ..where((t) => t.id.equals(appt.id)))
          .write(
        ClientAppointmentsTableCompanion(
          status: const Value('scheduled'),
          accountId: const Value(null),
          transactionId: const Value(null),
          updatedAt: Value(now),
        ),
      );
      await enqueueSyncOutbox(
        _db,
        entityTable: 'client_appointments',
        entityId: appt.id,
        operation: 'upsert',
        payload: {
          'id': appt.id,
          'status': 'scheduled',
          'account_id': null,
          'transaction_id': null,
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );
    }
  }

  Future<void> _adjustBalance(
    String accountId,
    int newBalanceMinor,
    DateTime now,
  ) async {
    await (_db.update(_db.accountsTable)..where((t) => t.id.equals(accountId)))
        .write(
      AccountsTableCompanion(
        cachedBalanceMinor: Value(newBalanceMinor),
        updatedAt: Value(now),
      ),
    );
  }
}
