import 'package:drift/drift.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/utils/id_generator.dart';
import 'package:kapital/data/local/app_database.dart';
import 'package:kapital/data/repositories/drift_mappers.dart';
import 'package:kapital/data/repositories/drift_transaction_store.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/daily_task.dart';
import 'package:kapital/domain/models/financial_transaction.dart';

/// Handles atomic Drift operations for clients, appointments, payments, and daily tasks.
class DriftCrmStore {
  DriftCrmStore(this._db, this._txStore);

  final AppDatabase _db;
  final DriftTransactionStore _txStore;

  Stream<List<Client>> watchClients() {
    final query = _db.select(_db.clientsTable)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);

    return query.watch().map((rows) => rows.map(mapClientRow).toList());
  }

  Stream<List<ClientAppointment>> watchAppointments({
    DateTime? from,
    DateTime? toExclusive,
    String? clientId,
  }) {
    final query = _db.select(_db.clientAppointmentsTable)
      ..where((t) {
        Expression<bool> p = t.deletedAt.isNull();
        if (from != null) {
          p = p & t.scheduledAt.isBiggerOrEqualValue(from);
        }
        if (toExclusive != null) {
          p = p & t.scheduledAt.isSmallerThanValue(toExclusive);
        }
        if (clientId != null) {
          p = p & t.clientId.equals(clientId);
        }
        return p;
      })
      ..orderBy([(t) => OrderingTerm.asc(t.scheduledAt)]);

    return query.watch().map((rows) => rows.map(mapAppointmentRow).toList());
  }

  Stream<List<DailyTask>> watchDailyTasks({
    DateTime? from,
    DateTime? toExclusive,
  }) {
    final query = _db.select(_db.dailyTasksTable)
      ..where((t) {
        Expression<bool> p = t.deletedAt.isNull();
        if (from != null) {
          p = p & t.scheduledAt.isBiggerOrEqualValue(from);
        }
        if (toExclusive != null) {
          p = p & t.scheduledAt.isSmallerThanValue(toExclusive);
        }
        return p;
      })
      ..orderBy([
        (t) => OrderingTerm.asc(t.isCompleted),
        (t) => OrderingTerm.asc(t.scheduledAt),
      ]);

    return query.watch().map((rows) => rows.map(mapDailyTaskRow).toList());
  }

  Future<Client> upsertClient({
    String? id,
    required String name,
    required int colorArgb,
    String? phone,
    String? note,
  }) async {
    final now = DateTime.now().toUtc();
    final clientId = id ?? IdGenerator.newId();
    final cleanName = _capitalizeFirst(name.trim());
    final cleanPhone = cleanOptionalText(phone);
    final cleanNote = cleanOptionalText(note);

    return _db.transaction(() async {
      final existing = id == null
          ? null
          : await (_db.select(_db.clientsTable)
                ..where((t) => t.id.equals(id)))
              .getSingleOrNull();
      final createdAt = existing?.createdAt ?? now;

      await _db.into(_db.clientsTable).insertOnConflictUpdate(
            ClientsTableCompanion.insert(
              id: clientId,
              name: cleanName,
              phone: Value(cleanPhone),
              note: Value(cleanNote),
              colorArgb: colorArgb,
              createdAt: createdAt,
              updatedAt: now,
            ),
          );

      await enqueueSyncOutbox(
        _db,
        entityTable: 'clients',
        entityId: clientId,
        operation: 'upsert',
        payload: {
          'id': clientId,
          'name': cleanName,
          'phone': cleanPhone,
          'note': cleanNote,
          'color_argb': colorArgb,
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );

      return Client(
        id: clientId,
        name: cleanName,
        phone: cleanPhone,
        note: cleanNote,
        colorArgb: colorArgb,
        createdAt: createdAt,
        updatedAt: now,
      );
    });
  }

  Future<void> deleteClient(String clientId) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await (_db.update(_db.clientsTable)
            ..where((t) => t.id.equals(clientId)))
          .write(
        ClientsTableCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await enqueueSyncOutbox(
        _db,
        entityTable: 'clients',
        entityId: clientId,
        operation: 'delete',
        payload: {'id': clientId, 'deleted_at': now.toIso8601String()},
        now: now,
      );

      // Soft-delete unpaid scheduled appointments so deleted clients don't leave
      // orphaned entries in the calendar, while preserving completed payment history.
      final pendingAppointments = await (_db.select(_db.clientAppointmentsTable)
            ..where(
              (t) =>
                  t.clientId.equals(clientId) &
                  t.deletedAt.isNull() &
                  t.status.equals('scheduled'),
            ))
          .get();

      for (final appt in pendingAppointments) {
        await (_db.update(_db.clientAppointmentsTable)
              ..where((t) => t.id.equals(appt.id)))
            .write(
          ClientAppointmentsTableCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
          ),
        );
        await enqueueSyncOutbox(
          _db,
          entityTable: 'client_appointments',
          entityId: appt.id,
          operation: 'delete',
          payload: {'id': appt.id, 'deleted_at': now.toIso8601String()},
          now: now,
        );
      }
    });
  }

  Future<ClientAppointment> scheduleAppointment({
    required String clientId,
    required String serviceTitle,
    required DateTime scheduledAt,
    required int priceMinor,
    required Currency currency,
    int durationMinutes = 60,
    String? note,
  }) async {
    final now = DateTime.now().toUtc();
    final id = IdGenerator.newId();
    final cleanService = serviceTitle.trim();
    final cleanNote = cleanOptionalText(note);

    return _db.transaction(() async {
      await _db.into(_db.clientAppointmentsTable).insert(
            ClientAppointmentsTableCompanion.insert(
              id: id,
              clientId: clientId,
              serviceTitle: cleanService,
              scheduledAt: scheduledAt,
              durationMinutes: Value(durationMinutes),
              priceMinor: priceMinor,
              currencyCode: currency.code,
              status: const Value('scheduled'),
              note: Value(cleanNote),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await enqueueSyncOutbox(
        _db,
        entityTable: 'client_appointments',
        entityId: id,
        operation: 'upsert',
        payload: {
          'id': id,
          'client_id': clientId,
          'service_title': cleanService,
          'scheduled_at': scheduledAt.toUtc().toIso8601String(),
          'duration_minutes': durationMinutes,
          'price_minor': priceMinor,
          'currency_code': currency.code,
          'status': 'scheduled',
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );

      return ClientAppointment(
        id: id,
        clientId: clientId,
        serviceTitle: cleanService,
        scheduledAt: scheduledAt,
        durationMinutes: durationMinutes,
        priceMinor: priceMinor,
        currency: currency,
        status: AppointmentStatus.scheduled,
        note: cleanNote,
        createdAt: now,
        updatedAt: now,
      );
    });
  }

  Future<void> completeAppointmentWithPayment({
    required String appointmentId,
    required String accountId,
    required int finalAmountMinor,
  }) async {
    if (finalAmountMinor <= 0) {
      throw ArgumentError('Payment amount must be strictly positive.');
    }
    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      final appt = await (_db.select(_db.clientAppointmentsTable)
            ..where(
              (t) => t.id.equals(appointmentId) & t.deletedAt.isNull(),
            ))
          .getSingle();

      if (appt.status == 'completed' && appt.transactionId != null) {
        return;
      }

      final clientRow = await (_db.select(_db.clientsTable)
            ..where((t) => t.id.equals(appt.clientId)))
          .getSingleOrNull();
      final accountRow = await (_db.select(_db.accountsTable)
            ..where((t) => t.id.equals(accountId) & t.deletedAt.isNull()))
          .getSingle();

      await _db.into(_db.categoriesTable).insertOnConflictUpdate(
            CategoriesTableCompanion.insert(
              id: 'cat_inc_clients',
              name: 'Оплата от клиентов',
              kind: 'income',
              iconKey: 'business',
              colorArgb: 0xFF0D9488,
              isSystem: const Value(true),
              sortOrder: const Value(0),
              updatedAt: now,
            ),
          );

      final txId = IdGenerator.newId();
      final txNote = clientRow != null
          ? '${clientRow.name} — ${appt.serviceTitle}'
          : appt.serviceTitle;

      await _txStore.insertExpenseOrIncomeInternal(
        id: txId,
        kind: TransactionKind.income,
        accountId: accountId,
        categoryId: 'cat_inc_clients',
        amountMinor: finalAmountMinor,
        occurredAt: DateTime.now(),
        clientId: appt.clientId,
        note: txNote,
        now: now,
      );

      await (_db.update(_db.clientAppointmentsTable)
            ..where((t) => t.id.equals(appointmentId)))
          .write(
        ClientAppointmentsTableCompanion(
          status: const Value('completed'),
          priceMinor: Value(finalAmountMinor),
          currencyCode: Value(accountRow.currencyCode),
          accountId: Value(accountId),
          transactionId: Value(txId),
          updatedAt: Value(now),
        ),
      );

      await enqueueSyncOutbox(
        _db,
        entityTable: 'client_appointments',
        entityId: appointmentId,
        operation: 'upsert',
        payload: {
          'id': appointmentId,
          'status': 'completed',
          'price_minor': finalAmountMinor,
          'currency_code': accountRow.currencyCode,
          'account_id': accountId,
          'transaction_id': txId,
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );
    });
  }

  Future<void> deleteAppointment(String appointmentId) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      final appt = await (_db.select(_db.clientAppointmentsTable)
            ..where((t) => t.id.equals(appointmentId) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (appt == null) return;

      if (appt.transactionId != null) {
        await _txStore.softDeleteAndRevertInternal(appt.transactionId!, now);
      }

      await (_db.update(_db.clientAppointmentsTable)
            ..where((t) => t.id.equals(appointmentId)))
          .write(
        ClientAppointmentsTableCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      await enqueueSyncOutbox(
        _db,
        entityTable: 'client_appointments',
        entityId: appointmentId,
        operation: 'delete',
        payload: {'id': appointmentId, 'deleted_at': now.toIso8601String()},
        now: now,
      );
    });
  }

  Future<DailyTask> createDailyTask({
    required String title,
    required DateTime scheduledAt,
    int durationMinutes = 30,
    int priority = 0,
    int colorArgb = 0xFF0F766E,
    String? note,
  }) async {
    final now = DateTime.now().toUtc();
    final id = IdGenerator.newId();
    final cleanTitle = title.trim();
    final cleanNote = cleanOptionalText(note);

    return _db.transaction(() async {
      await _db.into(_db.dailyTasksTable).insert(
            DailyTasksTableCompanion.insert(
              id: id,
              title: cleanTitle,
              scheduledAt: scheduledAt,
              durationMinutes: Value(durationMinutes),
              priority: Value(priority),
              colorArgb: colorArgb,
              note: Value(cleanNote),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await enqueueSyncOutbox(
        _db,
        entityTable: 'daily_tasks',
        entityId: id,
        operation: 'upsert',
        payload: {
          'id': id,
          'title': cleanTitle,
          'scheduled_at': scheduledAt.toUtc().toIso8601String(),
          'duration_minutes': durationMinutes,
          'priority': priority,
          'is_completed': false,
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );

      return DailyTask(
        id: id,
        title: cleanTitle,
        scheduledAt: scheduledAt,
        durationMinutes: durationMinutes,
        priority: priority,
        isCompleted: false,
        colorArgb: colorArgb,
        note: cleanNote,
        createdAt: now,
        updatedAt: now,
      );
    });
  }

  Future<void> toggleDailyTask(
    String taskId, {
    required bool isCompleted,
  }) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await (_db.update(_db.dailyTasksTable)..where((t) => t.id.equals(taskId)))
          .write(
        DailyTasksTableCompanion(
          isCompleted: Value(isCompleted),
          updatedAt: Value(now),
        ),
      );
      await enqueueSyncOutbox(
        _db,
        entityTable: 'daily_tasks',
        entityId: taskId,
        operation: 'upsert',
        payload: {
          'id': taskId,
          'is_completed': isCompleted,
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );
    });
  }

  Future<void> deleteDailyTask(String taskId) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await (_db.update(_db.dailyTasksTable)..where((t) => t.id.equals(taskId)))
          .write(
        DailyTasksTableCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await enqueueSyncOutbox(
        _db,
        entityTable: 'daily_tasks',
        entityId: taskId,
        operation: 'delete',
        payload: {'id': taskId, 'deleted_at': now.toIso8601String()},
        now: now,
      );
    });
  }

  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return '${text.substring(0, 1).toUpperCase()}${text.substring(1)}';
  }
}
