import 'package:drift/drift.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/utils/id_generator.dart';
import 'package:kapital/data/local/app_database.dart';
import 'package:kapital/data/repositories/drift_mappers.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/budget.dart';
import 'package:kapital/domain/models/category.dart';

/// Handles atomic Drift operations for accounts, categories, and budgets.
class DriftAccountStore {
  DriftAccountStore(this._db);

  final AppDatabase _db;

  Stream<List<Account>> watchAccounts({bool includeArchived = false}) {
    final query = _db.select(_db.accountsTable)
      ..where((t) {
        final notDeleted = t.deletedAt.isNull();
        return includeArchived
            ? notDeleted
            : notDeleted & t.isArchived.equals(false);
      })
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);

    return query.watch().map((rows) => rows.map(mapAccountRow).toList());
  }

  Stream<List<Category>> watchCategories({CategoryKind? kind}) {
    final query = _db.select(_db.categoriesTable)
      ..where((t) {
        final active = t.deletedAt.isNull() & t.isArchived.equals(false);
        return kind == null ? active : active & t.kind.equals(kind.storageKey);
      })
      ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]);

    return query.watch().map((rows) => rows.map(mapCategoryRow).toList());
  }

  Stream<List<Budget>> watchBudgets() {
    final query = _db.select(_db.budgetsTable)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);

    return query.watch().map((rows) => rows.map(mapBudgetRow).toList());
  }

  Future<Account> createAccount({
    required String name,
    required AccountType type,
    required Currency currency,
    required int initialBalanceMinor,
    required String iconKey,
    required int colorArgb,
    bool includeInTotal = true,
  }) async {
    final now = DateTime.now().toUtc();
    final id = IdGenerator.newId();
    final cleanName = name.trim();

    return _db.transaction(() async {
      final countExp = _db.accountsTable.id.count();
      final countRow = await (_db.selectOnly(_db.accountsTable)
            ..addColumns([countExp]))
          .getSingle();
      final sortOrder = countRow.read(countExp) ?? 0;

      await _db.into(_db.accountsTable).insert(
            AccountsTableCompanion.insert(
              id: id,
              name: cleanName,
              type: type.storageKey,
              currencyCode: currency.code,
              initialBalanceMinor: initialBalanceMinor,
              cachedBalanceMinor: initialBalanceMinor,
              iconKey: iconKey,
              colorArgb: colorArgb,
              includeInTotal: Value(includeInTotal),
              sortOrder: Value(sortOrder),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await enqueueSyncOutbox(
        _db,
        entityTable: 'accounts',
        entityId: id,
        operation: 'upsert',
        payload: {
          'id': id,
          'name': cleanName,
          'type': type.storageKey,
          'currency_code': currency.code,
          'initial_balance_minor': initialBalanceMinor,
          'cached_balance_minor': initialBalanceMinor,
          'include_in_total': includeInTotal,
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );

      return Account(
        id: id,
        name: cleanName,
        type: type,
        currency: currency,
        initialBalanceMinor: initialBalanceMinor,
        cachedBalanceMinor: initialBalanceMinor,
        iconKey: iconKey,
        colorArgb: colorArgb,
        includeInTotal: includeInTotal,
        isArchived: false,
        sortOrder: sortOrder,
        createdAt: now,
        updatedAt: now,
      );
    });
  }

  Future<void> updateAccount({
    required String accountId,
    required String name,
    required AccountType type,
    required int newBalanceMinor,
    required String iconKey,
    required int colorArgb,
    required bool includeInTotal,
  }) async {
    final now = DateTime.now().toUtc();
    final cleanName = name.trim();
    await _db.transaction(() async {
      final existing = await (_db.select(_db.accountsTable)
            ..where((t) => t.id.equals(accountId) & t.deletedAt.isNull()))
          .getSingle();

      final delta = newBalanceMinor - existing.cachedBalanceMinor;
      final updatedInitial = existing.initialBalanceMinor + delta;

      await (_db.update(_db.accountsTable)
            ..where((t) => t.id.equals(accountId)))
          .write(
        AccountsTableCompanion(
          name: Value(cleanName),
          type: Value(type.storageKey),
          initialBalanceMinor: Value(updatedInitial),
          cachedBalanceMinor: Value(newBalanceMinor),
          iconKey: Value(iconKey),
          colorArgb: Value(colorArgb),
          includeInTotal: Value(includeInTotal),
          updatedAt: Value(now),
        ),
      );

      await enqueueSyncOutbox(
        _db,
        entityTable: 'accounts',
        entityId: accountId,
        operation: 'upsert',
        payload: {
          'id': accountId,
          'name': cleanName,
          'type': type.storageKey,
          'initial_balance_minor': updatedInitial,
          'cached_balance_minor': newBalanceMinor,
          'icon_key': iconKey,
          'color_argb': colorArgb,
          'include_in_total': includeInTotal,
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );
    });
  }

  Future<void> setAccountArchived(
    String accountId, {
    required bool archived,
  }) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await (_db.update(_db.accountsTable)
            ..where((t) => t.id.equals(accountId)))
          .write(
        AccountsTableCompanion(
          isArchived: Value(archived),
          updatedAt: Value(now),
        ),
      );
      await enqueueSyncOutbox(
        _db,
        entityTable: 'accounts',
        entityId: accountId,
        operation: 'upsert',
        payload: {
          'id': accountId,
          'is_archived': archived,
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );
    });
  }

  Future<Category> createCategory({
    required String name,
    required CategoryKind kind,
    required String iconKey,
    required int colorArgb,
  }) async {
    final now = DateTime.now().toUtc();
    final id = IdGenerator.newId();
    final cleanName = name.trim();

    return _db.transaction(() async {
      await _db.into(_db.categoriesTable).insert(
            CategoriesTableCompanion.insert(
              id: id,
              name: cleanName,
              kind: kind.storageKey,
              iconKey: iconKey,
              colorArgb: colorArgb,
              sortOrder: const Value(100),
              updatedAt: now,
            ),
          );

      await enqueueSyncOutbox(
        _db,
        entityTable: 'categories',
        entityId: id,
        operation: 'upsert',
        payload: {
          'id': id,
          'name': cleanName,
          'kind': kind.storageKey,
          'icon_key': iconKey,
          'color_argb': colorArgb,
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );

      return Category(
        id: id,
        name: cleanName,
        kind: kind,
        iconKey: iconKey,
        colorArgb: colorArgb,
        isSystem: false,
        isArchived: false,
        sortOrder: 100,
      );
    });
  }

  Future<Budget> upsertBudget({
    required int limitAmountMinor,
    required Currency currency,
    String? categoryId,
    bool carryOver = false,
  }) async {
    final now = DateTime.now().toUtc();
    return _db.transaction(() async {
      final existingQuery = _db.select(_db.budgetsTable)
        ..where(
          (t) =>
              t.deletedAt.isNull() &
              (categoryId == null
                  ? t.categoryId.isNull()
                  : t.categoryId.equals(categoryId)),
        )
        ..limit(1);
      final existing = await existingQuery.getSingleOrNull();
      final id = existing?.id ?? IdGenerator.newId();

      await _db.into(_db.budgetsTable).insertOnConflictUpdate(
            BudgetsTableCompanion.insert(
              id: id,
              categoryId: Value(categoryId),
              limitAmountMinor: limitAmountMinor,
              currencyCode: currency.code,
              carryOver: Value(carryOver),
              updatedAt: now,
            ),
          );

      await enqueueSyncOutbox(
        _db,
        entityTable: 'budgets',
        entityId: id,
        operation: 'upsert',
        payload: {
          'id': id,
          'category_id': categoryId,
          'limit_amount_minor': limitAmountMinor,
          'currency_code': currency.code,
          'carry_over': carryOver,
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );

      return Budget(
        id: id,
        categoryId: categoryId,
        limitAmountMinor: limitAmountMinor,
        currency: currency,
        carryOver: carryOver,
        updatedAt: now,
      );
    });
  }

  Future<void> deleteBudget(String budgetId) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await (_db.update(_db.budgetsTable)
            ..where((t) => t.id.equals(budgetId)))
          .write(
        BudgetsTableCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await enqueueSyncOutbox(
        _db,
        entityTable: 'budgets',
        entityId: budgetId,
        operation: 'delete',
        payload: {
          'id': budgetId,
          'deleted_at': now.toIso8601String(),
        },
        now: now,
      );
    });
  }
}
