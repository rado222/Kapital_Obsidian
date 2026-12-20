import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:kapital/core/money/exchange_rate.dart';

part 'app_database.g.dart';

@DataClassName('AccountRow')
class AccountsTable extends Table {
  @override
  String get tableName => 'accounts';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => text()();
  TextColumn get currencyCode => text()();
  IntColumn get initialBalanceMinor => integer()();
  IntColumn get cachedBalanceMinor => integer()();
  TextColumn get iconKey => text()();
  IntColumn get colorArgb => integer()();
  BoolColumn get includeInTotal =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class CategoriesTable extends Table {
  @override
  String get tableName => 'categories';

  TextColumn get id => text()();
  TextColumn get parentId => text().nullable()();
  TextColumn get name => text()();
  TextColumn get kind => text()(); // expense | income
  TextColumn get iconKey => text()();
  IntColumn get colorArgb => integer()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TransactionRow')
class TransactionsTable extends Table {
  @override
  String get tableName => 'transactions';

  TextColumn get id => text()();
  TextColumn get kind => text()(); // expense | income | transfer
  TextColumn get accountId => text()();
  TextColumn get currencyCode => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get destinationAccountId => text().nullable()();
  TextColumn get destinationCurrencyCode => text().nullable()();
  IntColumn get destinationAmountMinor => integer().nullable()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get clientId => text().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('BudgetRow')
class BudgetsTable extends Table {
  @override
  String get tableName => 'budgets';

  TextColumn get id => text()();
  TextColumn get categoryId => text().nullable()();
  IntColumn get limitAmountMinor => integer()();
  TextColumn get currencyCode => text()();
  BoolColumn get carryOver => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ClientRow')
class ClientsTable extends Table {
  @override
  String get tableName => 'clients';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get colorArgb => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ClientAppointmentRow')
class ClientAppointmentsTable extends Table {
  @override
  String get tableName => 'client_appointments';

  TextColumn get id => text()();
  TextColumn get clientId => text()();
  TextColumn get serviceTitle => text()();
  DateTimeColumn get scheduledAt => dateTime()();
  IntColumn get durationMinutes => integer().withDefault(const Constant(60))();
  IntColumn get priceMinor => integer()();
  TextColumn get currencyCode => text()();
  TextColumn get status =>
      text().withDefault(const Constant('scheduled'))(); // scheduled|completed|cancelled
  TextColumn get accountId => text().nullable()();
  TextColumn get transactionId => text().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('DailyTaskRow')
class DailyTasksTable extends Table {
  @override
  String get tableName => 'daily_tasks';

  TextColumn get id => text()();
  TextColumn get title => text()();
  DateTimeColumn get scheduledAt => dateTime()();
  IntColumn get durationMinutes => integer().withDefault(const Constant(30))();
  IntColumn get priority => integer().withDefault(const Constant(0))();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  IntColumn get colorArgb => integer()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('QuickNoteRow')
class QuickNotesTable extends Table {
  @override
  String get tableName => 'quick_notes';

  TextColumn get id => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get content => text().withDefault(const Constant(''))();
  TextColumn get drawingJson => text().nullable()();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  IntColumn get colorArgb => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ExchangeRateRow')
class ExchangeRatesTable extends Table {
  @override
  String get tableName => 'exchange_rates';

  TextColumn get pairKey => text()(); // BASE_QUOTE
  TextColumn get baseCode => text()();
  TextColumn get quoteCode => text()();
  IntColumn get rateScaled => integer()(); // x10^8 fixed point
  TextColumn get source => text().withDefault(const Constant('seed'))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {pairKey};
}

@DataClassName('AppSettingRow')
class AppSettingsTable extends Table {
  @override
  String get tableName => 'app_settings';

  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DataClassName('SyncOutboxRow')
class SyncOutboxTable extends Table {
  @override
  String get tableName => 'sync_outbox';

  IntColumn get seq => integer().autoIncrement()();
  TextColumn get entityTable => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()(); // upsert | delete
  TextColumn get payloadJson => text()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
}

@DriftDatabase(
  tables: [
    AccountsTable,
    CategoriesTable,
    TransactionsTable,
    BudgetsTable,
    ClientsTable,
    ClientAppointmentsTable,
    DailyTasksTable,
    QuickNotesTable,
    ExchangeRatesTable,
    AppSettingsTable,
    SyncOutboxTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(
          executor ??
              driftDatabase(
                name: 'kapital_ledger',
                native: DriftNativeOptions(
                  setup: (rawDb) {
                    rawDb.execute('PRAGMA journal_mode = WAL;');
                    rawDb.execute('PRAGMA synchronous = NORMAL;');
                    rawDb.execute('PRAGMA foreign_keys = ON;');
                  },
                ),
              ),
        );

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createIndexes();
          await seedInitialData();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(clientsTable);
            await m.createTable(clientAppointmentsTable);
            await m.createTable(dailyTasksTable);
            await m.addColumn(transactionsTable, transactionsTable.clientId);
            await _createIndexes();
            final now = DateTime.now().toUtc();
            await into(categoriesTable).insertOnConflictUpdate(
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
          }
          if (from < 3) {
            await _createIndexes();
          }
          if (from < 4) {
            // Remove untouched auto-seeded default accounts from prior versions so users
            // only see the wallets/banks they created themselves.
            final now = DateTime.now().toUtc();
            final candidates = await (select(accountsTable)
                  ..where(
                    (t) =>
                        t.deletedAt.isNull() &
                        t.cachedBalanceMinor.equals(0) &
                        t.initialBalanceMinor.equals(0) &
                        t.name.isIn(const [
                          'Основная карта',
                          'Main Card',
                          'Валютный счёт',
                          'Currency Account',
                        ]),
                  ))
                .get();
            for (final acc in candidates) {
              final used = await (select(transactionsTable)
                    ..where(
                      (tx) =>
                          tx.deletedAt.isNull() &
                          (tx.accountId.equals(acc.id) |
                              tx.destinationAccountId.equals(acc.id)),
                    )
                    ..limit(1))
                  .get();
              if (used.isEmpty) {
                await (update(accountsTable)..where((t) => t.id.equals(acc.id)))
                    .write(
                  AccountsTableCompanion(
                    deletedAt: Value(now),
                    updatedAt: Value(now),
                  ),
                );
              }
            }
          }
          if (from < 5) {
            await m.createTable(quickNotesTable);
            await _createIndexes();
          }
        },
      );

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_occurred_at ON transactions (occurred_at DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_analytics_cat ON transactions (kind, occurred_at, category_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_account ON transactions (account_id, occurred_at DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_client ON transactions (client_id, occurred_at DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_appt_scheduled ON client_appointments (scheduled_at ASC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tasks_scheduled ON daily_tasks (scheduled_at ASC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_quick_notes_updated ON quick_notes (is_pinned DESC, updated_at DESC);',
    );
  }

  /// Seeds factory-default currency, locale, rates, categories, and starter wallets.
  Future<void> seedInitialData({String? localeCode}) async {
    final now = DateTime.now().toUtc();
    final isEn = localeCode != null && localeCode.startsWith('en');

    await into(appSettingsTable).insertOnConflictUpdate(
      AppSettingsTableCompanion.insert(
        key: 'base_currency',
        value: 'RUB',
        updatedAt: now,
      ),
    );
    if (localeCode != null && localeCode.isNotEmpty) {
      await into(appSettingsTable).insertOnConflictUpdate(
        AppSettingsTableCompanion.insert(
          key: 'app_locale',
          value: isEn ? 'en' : 'ru',
          updatedAt: now,
        ),
      );
    }

    final initialRates = <(String, String, String)>[
      ('USD', 'RUB', '92.50'),
      ('EUR', 'RUB', '100.40'),
      ('CNY', 'RUB', '12.80'),
      ('USD', 'EUR', '0.92'),
      ('USD', 'CNY', '7.23'),
      ('USD', 'KZT', '495.00'),
      ('GBP', 'USD', '1.27'),
      ('USD', 'AED', '3.6725'),
      ('USD', 'TRY', '34.50'),
      ('USDT', 'USD', '1.00'),
    ];

    await batch((b) {
      for (final item in initialRates) {
        final parsed = ExchangeRate.tryParse(
          baseCode: item.$1,
          quoteCode: item.$2,
          decimalRate: item.$3,
          updatedAt: now,
          source: 'seed',
        )!;
        b.insert(
          exchangeRatesTable,
          ExchangeRatesTableCompanion.insert(
            pairKey: parsed.pairKey,
            baseCode: parsed.baseCode,
            quoteCode: parsed.quoteCode,
            rateScaled: parsed.rateScaled,
            source: const Value('seed'),
            updatedAt: now,
          ),
        );
      }

      final expenseCategories = <(String, String, int)>[
        ('Продукты', 'groceries', 0xFF2E7D32),
        ('Кафе и рестораны', 'dining', 0xFFEF6C00),
        ('Транспорт и такси', 'transport', 0xFF1565C0),
        ('Жильё и ЖКХ', 'home', 0xFF5E35B1),
        ('Покупки и одежда', 'shopping', 0xFFD81B60),
        ('Здоровье и аптеки', 'health', 0xFF00897B),
        ('Подписки и связь', 'subscriptions', 0xFF3949AB),
        ('Развлечения и отдых', 'leisure', 0xFFF4511E),
      ];

      for (var i = 0; i < expenseCategories.length; i++) {
        final c = expenseCategories[i];
        b.insert(
          categoriesTable,
          CategoriesTableCompanion.insert(
            id: 'cat_exp_${i + 1}',
            name: c.$1,
            kind: 'expense',
            iconKey: c.$2,
            colorArgb: c.$3,
            isSystem: const Value(true),
            sortOrder: Value(i),
            updatedAt: now,
          ),
        );
      }

      b.insert(
        categoriesTable,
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

      final incomeCategories = <(String, String, int)>[
        ('Зарплата', 'salary', 0xFF1B5E20),
        ('Бизнес и фриланс', 'business', 0xFF0277BD),
        ('Инвестиции и вклады', 'investments', 0xFF00695C),
        ('Подарки и кэшбэк', 'gift', 0xFF6A1B9A),
      ];

      for (var i = 0; i < incomeCategories.length; i++) {
        final c = incomeCategories[i];
        b.insert(
          categoriesTable,
          CategoriesTableCompanion.insert(
            id: 'cat_inc_${i + 1}',
            name: c.$1,
            kind: 'income',
            iconKey: c.$2,
            colorArgb: c.$3,
            isSystem: const Value(true),
            sortOrder: Value(i + 1),
            updatedAt: now,
          ),
        );
      }
    });
  }
}
