import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:kapital/app/theme/card_skins.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/exchange_rate.dart';
import 'package:kapital/data/local/app_database.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/backup_preview.dart';
import 'package:kapital/domain/models/business_tax_summary.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/work_schedule.dart';

/// Handles settings, exchange rates, sync count, JSON export, and full data reset.
class DriftSettingsStore {
  DriftSettingsStore(this._db);

  final AppDatabase _db;

  Stream<List<ExchangeRate>> watchExchangeRates() {
    final query = _db.select(_db.exchangeRatesTable)
      ..orderBy([(t) => OrderingTerm.asc(t.pairKey)]);

    return query.watch().map(
          (rows) => rows
              .map(
                (r) => ExchangeRate(
                  baseCode: r.baseCode,
                  quoteCode: r.quoteCode,
                  rateScaled: r.rateScaled,
                  updatedAt: r.updatedAt,
                  source: r.source,
                ),
              )
              .toList(),
        );
  }

  Stream<Currency> watchBaseCurrency() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('base_currency'));

    return query.watchSingleOrNull().map(
          (row) => CurrencyCatalog.byCode(row?.value ?? 'RUB'),
        );
  }

  Stream<String> watchLocaleCode() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('app_locale'));

    return query.watchSingleOrNull().map((row) {
      final code = row?.value;
      if (code == 'en' || code == 'ru') return code!;
      return 'ru';
    });
  }

  Stream<String> watchThemeModeCode() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('theme_mode'));

    return query.watchSingleOrNull().map((row) {
      final mode = row?.value;
      if (mode == 'light' || mode == 'dark' || mode == 'system') return mode!;
      return 'system';
    });
  }

  Stream<String> watchThemePresetCode() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('theme_preset'));

    return query.watchSingleOrNull().map((row) => row?.value ?? 'obsidian');
  }

  Stream<bool> watchPrivacyMode() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('privacy_mode'));

    return query.watchSingleOrNull().map((row) => row?.value == 'true');
  }

  Stream<bool> watchAppLockEnabled() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('app_lock_enabled'));

    return query.watchSingleOrNull().map((row) => row?.value == 'true');
  }

  Stream<Map<String, String>> watchAccountSkins() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('account_skins'));

    return query.watchSingleOrNull().map((row) {
      final raw = row?.value;
      if (raw == null || raw.isEmpty) return const <String, String>{};
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<Object?, Object?>) {
          return {
            for (final e in decoded.entries)
              if (e.key is String && e.value is String)
                e.key! as String: e.value! as String,
          };
        }
      } catch (_) {}
      return const <String, String>{};
    });
  }

  Stream<bool> watchOnboardingSeen() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('onboarding_seen'));

    return query.watchSingleOrNull().map((row) => row?.value == 'true');
  }

  Stream<WorkScheduleConfig> watchWorkSchedule() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('work_schedule'));

    return query.watchSingleOrNull().map(
          (row) => WorkScheduleConfig.fromJsonString(row?.value),
        );
  }

  Stream<Map<String, AccountPurpose>> watchAccountPurposes() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('account_purposes'));
    return query.watchSingleOrNull().map((row) {
      final raw = row?.value;
      if (raw == null || raw.isEmpty) return const <String, AccountPurpose>{};
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! Map) return const <String, AccountPurpose>{};
        return {
          for (final entry in decoded.entries)
            if (entry.key is String && entry.value is String)
              entry.key as String: AccountPurpose.fromKey(entry.value as String),
        };
      } on FormatException {
        return const <String, AccountPurpose>{};
      }
    });
  }

  Future<void> setAccountPurpose(
    String accountId,
    AccountPurpose purpose,
  ) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.appSettingsTable)
            ..where((t) => t.key.equals('account_purposes')))
          .getSingleOrNull();
      final map = <String, String>{};
      final raw = row?.value;
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            for (final entry in decoded.entries) {
              if (entry.key is String && entry.value is String) {
                map[entry.key as String] = entry.value as String;
              }
            }
          }
        } on FormatException {
          // Rebuild an invalid preference map from the requested value.
        }
      }
      map[accountId] = purpose.storageKey;
      await _putSetting('account_purposes', jsonEncode(map));
    });
  }

  Stream<Map<String, BudgetScope>> watchBudgetScopes() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('budget_scopes'));
    return query.watchSingleOrNull().map((row) {
      final raw = row?.value;
      if (raw == null || raw.isEmpty) return const <String, BudgetScope>{};
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! Map<Object?, Object?>) {
          return const <String, BudgetScope>{};
        }
        return {
          for (final entry in decoded.entries)
            if (entry.key is String && entry.value is String)
              entry.key! as String: BudgetScope.fromKey(entry.value! as String),
        };
      } on FormatException {
        return const <String, BudgetScope>{};
      }
    });
  }

  Future<void> setBudgetScope(String budgetId, BudgetScope scope) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.appSettingsTable)
            ..where((t) => t.key.equals('budget_scopes')))
          .getSingleOrNull();
      final map = <String, String>{};
      final raw = row?.value;
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map<Object?, Object?>) {
            for (final entry in decoded.entries) {
              if (entry.key is String && entry.value is String) {
                map[entry.key! as String] = entry.value! as String;
              }
            }
          }
        } on FormatException {
          // Rebuild invalid preference map.
        }
      }
      if (scope == BudgetScope.all) {
        map.remove(budgetId);
      } else {
        map[budgetId] = scope.storageKey;
      }
      await _putSetting('budget_scopes', jsonEncode(map));
    });
  }

  Stream<int> watchBusinessTaxRateBps() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('business_tax_rate_bps'));
    return query.watchSingleOrNull().map((row) {
      final parsed = int.tryParse(row?.value ?? '');
      if (parsed == null) return 400; // Default 4% self-employed NPD rate.
      return parsed.clamp(0, 5000);
    });
  }

  Future<void> setBusinessTaxRateBps(int rateBps) =>
      _putSetting('business_tax_rate_bps', rateBps.clamp(0, 5000).toString());

  Stream<int> watchAppointmentReminderMinutes() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('appointment_reminder_minutes'));
    return query.watchSingleOrNull().map((row) {
      final parsed = int.tryParse(row?.value ?? '');
      if (parsed == null || parsed < 0) return 0;
      return parsed.clamp(0, 1440);
    });
  }

  Future<void> setAppointmentReminderMinutes(int minutes) => _putSetting(
        'appointment_reminder_minutes',
        minutes.clamp(0, 1440).toString(),
      );

  Stream<List<ServiceOffering>> watchServices() {
    final query = _db.select(_db.appSettingsTable)
      ..where((t) => t.key.equals('service_catalog'));

    return query.watchSingleOrNull().map(
          (row) => _decodeServiceCatalog(row?.value),
        );
  }

  Future<void> upsertService(ServiceOffering service) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.appSettingsTable)
            ..where((t) => t.key.equals('service_catalog')))
          .getSingleOrNull();
      final services = List<ServiceOffering>.of(
        _decodeServiceCatalog(row?.value),
      )
        ..removeWhere((item) => item.id == service.id)
        ..add(service);
      services.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      await _putSetting(
        'service_catalog',
        jsonEncode(services.map((item) => item.toJson()).toList()),
      );
    });
  }

  Future<void> deleteService(String serviceId) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.appSettingsTable)
            ..where((t) => t.key.equals('service_catalog')))
          .getSingleOrNull();
      final services = List<ServiceOffering>.of(
        _decodeServiceCatalog(row?.value),
      )..removeWhere((item) => item.id == serviceId);
      await _putSetting(
        'service_catalog',
        jsonEncode(services.map((item) => item.toJson()).toList()),
      );
    });
  }

  List<ServiceOffering> _decodeServiceCatalog(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final services = <ServiceOffering>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          services.add(
            ServiceOffering.fromJson(Map<String, dynamic>.from(item)),
          );
        } on FormatException {
          // Ignore one invalid catalog entry without hiding valid services.
        } on TypeError {
          // Ignore incompatible legacy entries and keep the catalog readable.
        }
      }
      return services;
    } on FormatException {
      return const [];
    }
  }

  Stream<int> watchPendingSyncCount() {
    final countExp = _db.syncOutboxTable.seq.count();
    final query = _db.selectOnly(_db.syncOutboxTable)..addColumns([countExp]);
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  Future<void> clearPendingSyncOutbox() async {
    await _db.delete(_db.syncOutboxTable).go();
  }

  Future<void> upsertExchangeRate(ExchangeRate rate) async {
    await _db.into(_db.exchangeRatesTable).insertOnConflictUpdate(
          ExchangeRatesTableCompanion.insert(
            pairKey: rate.pairKey,
            baseCode: rate.baseCode,
            quoteCode: rate.quoteCode,
            rateScaled: rate.rateScaled,
            source: Value(rate.source),
            updatedAt: rate.updatedAt,
          ),
        );
  }

  Future<void> setBaseCurrency(Currency currency) =>
      _putSetting('base_currency', currency.code);

  Future<void> setLocaleCode(String localeCode) =>
      _putSetting('app_locale', localeCode.startsWith('en') ? 'en' : 'ru');

  Future<void> setThemeModeCode(String mode) {
    final normalized =
        (mode == 'light' || mode == 'dark') ? mode : 'system';
    return _putSetting('theme_mode', normalized);
  }

  Future<void> setThemePresetCode(String presetCode) =>
      _putSetting('theme_preset', presetCode.trim().isEmpty ? 'obsidian' : presetCode.trim());

  Future<void> setPrivacyMode({required bool hidden}) =>
      _putSetting('privacy_mode', hidden ? 'true' : 'false');

  Future<void> setAppLockEnabled({required bool enabled}) =>
      _putSetting('app_lock_enabled', enabled ? 'true' : 'false');

  Future<void> setAccountSkin(String accountId, String? skinId) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.appSettingsTable)
            ..where((t) => t.key.equals('account_skins')))
          .getSingleOrNull();
      final map = <String, String>{};
      if (row != null && row.value.isNotEmpty) {
        try {
          final decoded = jsonDecode(row.value);
          if (decoded is Map<Object?, Object?>) {
            for (final e in decoded.entries) {
              if (e.key is String && e.value is String) {
                map[e.key! as String] = e.value! as String;
              }
            }
          }
        } catch (_) {}
      }
      if (skinId == null || skinId.isEmpty) {
        map.remove(accountId);
      } else {
        map[accountId] = skinId;
      }
      await _putSetting('account_skins', jsonEncode(map));
    });
  }

  Future<void> setOnboardingSeen({required bool seen}) =>
      _putSetting('onboarding_seen', seen ? 'true' : 'false');

  Future<void> saveWorkSchedule(WorkScheduleConfig config) =>
      _putSetting('work_schedule', config.toJsonString());

  Future<void> resetAllData() async {
    await _db.transaction(() async {
      final localeRow = await (_db.select(_db.appSettingsTable)
            ..where((t) => t.key.equals('app_locale')))
          .getSingleOrNull();
      final savedLocale = localeRow?.value;
      final onboardingRow = await (_db.select(_db.appSettingsTable)
            ..where((t) => t.key.equals('onboarding_seen')))
          .getSingleOrNull();
      final savedOnboardingSeen = onboardingRow?.value == 'true';
      final themeRow = await (_db.select(_db.appSettingsTable)
            ..where((t) => t.key.equals('theme_mode')))
          .getSingleOrNull();
      final savedThemeMode = themeRow?.value;
      final privacyRow = await (_db.select(_db.appSettingsTable)
            ..where((t) => t.key.equals('privacy_mode')))
          .getSingleOrNull();
      final savedPrivacyMode = privacyRow?.value == 'true';

      await _db.delete(_db.syncOutboxTable).go();
      await _db.delete(_db.transactionsTable).go();
      await _db.delete(_db.clientAppointmentsTable).go();
      await _db.delete(_db.clientsTable).go();
      await _db.delete(_db.dailyTasksTable).go();
      await _db.delete(_db.quickNotesTable).go();
      await _db.delete(_db.budgetsTable).go();
      await _db.delete(_db.accountsTable).go();
      await _db.delete(_db.categoriesTable).go();
      await _db.delete(_db.exchangeRatesTable).go();
      await _db.delete(_db.appSettingsTable).go();

      await _db.seedInitialData(localeCode: savedLocale);
      final now = DateTime.now().toUtc();
      if (savedOnboardingSeen) {
        await _db.into(_db.appSettingsTable).insertOnConflictUpdate(
              AppSettingsTableCompanion.insert(
                key: 'onboarding_seen',
                value: 'true',
                updatedAt: now,
              ),
            );
      }
      if (savedThemeMode != null && savedThemeMode.isNotEmpty) {
        await _db.into(_db.appSettingsTable).insertOnConflictUpdate(
              AppSettingsTableCompanion.insert(
                key: 'theme_mode',
                value: savedThemeMode,
                updatedAt: now,
              ),
            );
      }
      if (savedPrivacyMode) {
        await _db.into(_db.appSettingsTable).insertOnConflictUpdate(
              AppSettingsTableCompanion.insert(
                key: 'privacy_mode',
                value: 'true',
                updatedAt: now,
              ),
            );
      }
    });
  }

  Future<String> exportLedgerJson() async {
    final accounts = await (_db.select(_db.accountsTable)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final categories = await (_db.select(_db.categoriesTable)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final budgets = await (_db.select(_db.budgetsTable)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final clients = await (_db.select(_db.clientsTable)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final appointments = await (_db.select(_db.clientAppointmentsTable)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final tasks = await (_db.select(_db.dailyTasksTable)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final notes = await (_db.select(_db.quickNotesTable)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final transactions = await (_db.select(_db.transactionsTable)
          ..where((t) => t.deletedAt.isNull()))
        .get();
    final rates = await _db.select(_db.exchangeRatesTable).get();
    final settings = await _db.select(_db.appSettingsTable).get();

    final snapshot = {
      'app': 'Kapital',
      'backup_version': 2,
      'schema_version': _db.schemaVersion,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'accounts': accounts
          .map(
            (a) => {
              'id': a.id,
              'name': a.name,
              'type': a.type,
              'currency_code': a.currencyCode,
              'initial_balance_minor': a.initialBalanceMinor,
              'cached_balance_minor': a.cachedBalanceMinor,
              'icon_key': a.iconKey,
              'color_argb': a.colorArgb,
              'include_in_total': a.includeInTotal,
              'is_archived': a.isArchived,
              'sort_order': a.sortOrder,
              'created_at': a.createdAt.toUtc().toIso8601String(),
              'updated_at': a.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'categories': categories
          .map(
            (c) => {
              'id': c.id,
              'parent_id': c.parentId,
              'name': c.name,
              'kind': c.kind,
              'icon_key': c.iconKey,
              'color_argb': c.colorArgb,
              'is_system': c.isSystem,
              'is_archived': c.isArchived,
              'sort_order': c.sortOrder,
              'updated_at': c.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'budgets': budgets
          .map(
            (b) => {
              'id': b.id,
              'category_id': b.categoryId,
              'limit_amount_minor': b.limitAmountMinor,
              'currency_code': b.currencyCode,
              'carry_over': b.carryOver,
              'updated_at': b.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'clients_count': clients.length,
      'clients': clients
          .map(
            (c) => {
              'id': c.id,
              'name': c.name,
              'phone': c.phone,
              'note': c.note,
              'color_argb': c.colorArgb,
              'created_at': c.createdAt.toUtc().toIso8601String(),
              'updated_at': c.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'appointments_count': appointments.length,
      'appointments': appointments
          .map(
            (a) => {
              'id': a.id,
              'client_id': a.clientId,
              'service_title': a.serviceTitle,
              'scheduled_at': a.scheduledAt.toUtc().toIso8601String(),
              'duration_minutes': a.durationMinutes,
              'price_minor': a.priceMinor,
              'currency_code': a.currencyCode,
              'status': a.status,
              'account_id': a.accountId,
              'transaction_id': a.transactionId,
              'note': a.note,
              'created_at': a.createdAt.toUtc().toIso8601String(),
              'updated_at': a.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'daily_tasks_count': tasks.length,
      'daily_tasks': tasks
          .map(
            (t) => {
              'id': t.id,
              'title': t.title,
              'scheduled_at': t.scheduledAt.toUtc().toIso8601String(),
              'duration_minutes': t.durationMinutes,
              'priority': t.priority,
              'is_completed': t.isCompleted,
              'color_argb': t.colorArgb,
              'note': t.note,
              'created_at': t.createdAt.toUtc().toIso8601String(),
              'updated_at': t.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'quick_notes_count': notes.length,
      'quick_notes': notes
          .map(
            (n) => {
              'id': n.id,
              'title': n.title,
              'content': n.content,
              'drawing_json': n.drawingJson,
              'is_pinned': n.isPinned,
              'color_argb': n.colorArgb,
              'created_at': n.createdAt.toUtc().toIso8601String(),
              'updated_at': n.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'transactions': transactions
          .map(
            (t) => {
              'id': t.id,
              'kind': t.kind,
              'account_id': t.accountId,
              'currency_code': t.currencyCode,
              'amount_minor': t.amountMinor,
              'destination_account_id': t.destinationAccountId,
              'destination_currency_code': t.destinationCurrencyCode,
              'destination_amount_minor': t.destinationAmountMinor,
              'category_id': t.categoryId,
              'client_id': t.clientId,
              'note': t.note,
              'occurred_at': t.occurredAt.toUtc().toIso8601String(),
              'created_at': t.createdAt.toUtc().toIso8601String(),
              'updated_at': t.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'exchange_rates': rates
          .map(
            (r) => {
              'pair_key': r.pairKey,
              'base_code': r.baseCode,
              'quote_code': r.quoteCode,
              'rate_scaled': r.rateScaled,
              'source': r.source,
              'updated_at': r.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'settings': settings
          .where((s) => s.key != 'app_lock_enabled')
          .map(
            (s) => {
              'key': s.key,
              'value': s.key == 'account_skins'
                  ? _normalizeAccountSkinsSettingForExport(s.value)
                  : s.value,
              'updated_at': s.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(snapshot);
  }

  String _normalizeAccountSkinsSettingForExport(String rawValue) {
    try {
      final decoded = jsonDecode(rawValue);
      if (decoded is! Map<Object?, Object?>) return rawValue;
      final normalized = <String, String>{};
      for (final entry in decoded.entries) {
        if (entry.key is! String || entry.value is! String) continue;
        final key = entry.key! as String;
        final val = entry.value! as String;
        if (val.startsWith(CardSkinCatalog.customFilePrefix)) {
          final rawPath = val.substring(CardSkinCatalog.customFilePrefix.length);
          normalized[key] = CardSkinCatalog.encodeCustomFilePath(rawPath);
        } else {
          normalized[key] = val;
        }
      }
      return jsonEncode(normalized);
    } catch (_) {
      return rawValue;
    }
  }

  static const int _maxBackupCharacters = 25 * 1024 * 1024;
  static const int _maxBackupRowsPerCollection = 100000;

  /// Validates a backup JSON string without modifying the database and returns
  /// a structured preview with counts and any non-fatal integrity warnings.
  BackupPreview inspectLedgerJson(String jsonString) {
    if (jsonString.length > _maxBackupCharacters) {
      throw const FormatException('Backup file is too large to import.');
    }
    final decoded = jsonDecode(jsonString);
    return _validateBackupDocument(decoded);
  }

  BackupPreview _validateBackupDocument(dynamic decoded) {
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'Kapital') {
      throw const FormatException('Not a valid Kapital backup JSON snapshot.');
    }

    final versionValue = decoded['backup_version'];
    final version = versionValue ?? 1;
    if (version is! int || version < 1 || version > 2) {
      throw const FormatException('Unsupported Kapital backup version.');
    }

    const collections = [
      'accounts',
      'categories',
      'budgets',
      'clients',
      'appointments',
      'daily_tasks',
      'quick_notes',
      'transactions',
      'exchange_rates',
      'settings',
    ];
    for (final name in collections) {
      if (version >= 2 && !decoded.containsKey(name)) {
        throw FormatException('Backup is missing the "$name" collection.');
      }
      final rows = decoded[name];
      if (rows == null && version == 1) continue;
      if (rows is! List) {
        throw FormatException('Backup collection "$name" must be a list.');
      }
      if (rows.length > _maxBackupRowsPerCollection) {
        throw FormatException('Backup collection "$name" is too large.');
      }
    }

    final accountIds = _validateBackupRows(
      decoded['accounts'],
      'accounts',
      stringFields: const ['id', 'name', 'type', 'currency_code'],
      integerFields: const ['cached_balance_minor'],
      uniqueField: 'id',
    );
    final categoryIds = _validateBackupRows(
      decoded['categories'],
      'categories',
      stringFields: const ['id', 'name', 'kind'],
      uniqueField: 'id',
    );
    _validateBackupRows(
      decoded['budgets'],
      'budgets',
      stringFields: const ['id', 'currency_code'],
      integerFields: const ['limit_amount_minor'],
      uniqueField: 'id',
    );
    final clientIds = _validateBackupRows(
      decoded['clients'],
      'clients',
      stringFields: const ['id', 'name'],
      uniqueField: 'id',
    );
    _validateBackupRows(
      decoded['appointments'],
      'appointments',
      stringFields: const ['id', 'client_id', 'service_title', 'currency_code'],
      integerFields: const ['price_minor'],
      uniqueField: 'id',
    );
    _validateBackupRows(
      decoded['daily_tasks'],
      'daily_tasks',
      stringFields: const ['id', 'title'],
      uniqueField: 'id',
    );
    _validateBackupRows(
      decoded['quick_notes'],
      'quick_notes',
      stringFields: const ['id'],
      uniqueField: 'id',
    );
    _validateBackupRows(
      decoded['transactions'],
      'transactions',
      stringFields: const ['id', 'kind', 'account_id', 'currency_code'],
      integerFields: const ['amount_minor'],
      uniqueField: 'id',
    );
    _validateBackupRows(
      decoded['exchange_rates'],
      'exchange_rates',
      stringFields: const ['pair_key', 'base_code', 'quote_code'],
      integerFields: const ['rate_scaled'],
      uniqueField: 'pair_key',
    );
    _validateBackupRows(
      decoded['settings'],
      'settings',
      stringFields: const ['key', 'value'],
      uniqueField: 'key',
    );

    final warnings = <String>[];
    var missingTxCategories = 0;
    var missingAppointmentClients = 0;

    final transactions = decoded['transactions'];
    if (transactions is List) {
      for (final item in transactions) {
        final transaction = _asMap(item);
        final kind = transaction['kind'];
        if (kind != 'expense' && kind != 'income' && kind != 'transfer') {
          throw const FormatException('Unknown transaction kind in backup.');
        }
        if ((_asInt(transaction['amount_minor']) ?? 0) <= 0) {
          throw const FormatException(
            'Transaction amounts must be positive integers.',
          );
        }
        final sourceAccountId = transaction['account_id'] as String;
        if (accountIds.isNotEmpty && !accountIds.contains(sourceAccountId)) {
          throw FormatException(
            'Transaction references missing account "$sourceAccountId".',
          );
        }
        if (kind == 'transfer') {
          final destId = transaction['destination_account_id'];
          if (destId is! String ||
              destId.trim().isEmpty ||
              transaction['destination_currency_code'] is! String ||
              (_asInt(transaction['destination_amount_minor']) ?? 0) <= 0) {
            throw const FormatException(
              'A transfer is missing a valid destination account or amount.',
            );
          }
          if (destId == sourceAccountId) {
            throw const FormatException(
              'Transfer source and destination accounts cannot be identical.',
            );
          }
          if (accountIds.isNotEmpty && !accountIds.contains(destId)) {
            throw FormatException(
              'Transfer references missing destination account "$destId".',
            );
          }
        }
        final categoryId = transaction['category_id'] as String?;
        if (categoryId != null &&
            categoryId.isNotEmpty &&
            categoryIds.isNotEmpty &&
            !categoryIds.contains(categoryId)) {
          missingTxCategories++;
        }
      }
    }

    final appointments = decoded['appointments'];
    if (appointments is List && clientIds.isNotEmpty) {
      for (final item in appointments) {
        final appointment = _asMap(item);
        final clientId = appointment['client_id'] as String?;
        if (clientId != null && !clientIds.contains(clientId)) {
          missingAppointmentClients++;
        }
      }
    }

    final exchangeRates = decoded['exchange_rates'];
    if (exchangeRates is List) {
      for (final item in exchangeRates) {
        final row = _asMap(item);
        if ((_asInt(row['rate_scaled']) ?? 0) <= 0) {
          throw const FormatException('Exchange rates must be positive.');
        }
      }
    }

    if (missingTxCategories > 0) {
      warnings.add(
        'Unmapped categories on $missingTxCategories transaction(s)',
      );
    }
    if (missingAppointmentClients > 0) {
      warnings.add(
        'Archived/deleted client referenced by $missingAppointmentClients appointment(s)',
      );
    }

    DateTime? exportedAt;
    final rawExportedAt = decoded['exported_at'];
    if (rawExportedAt is String) {
      exportedAt = DateTime.tryParse(rawExportedAt);
    }

    return BackupPreview(
      backupVersion: version,
      accountsCount: (decoded['accounts'] as List<dynamic>?)?.length ?? 0,
      transactionsCount:
          (decoded['transactions'] as List<dynamic>?)?.length ?? 0,
      clientsCount: (decoded['clients'] as List<dynamic>?)?.length ?? 0,
      appointmentsCount:
          (decoded['appointments'] as List<dynamic>?)?.length ?? 0,
      tasksCount: (decoded['daily_tasks'] as List<dynamic>?)?.length ?? 0,
      notesCount: (decoded['quick_notes'] as List<dynamic>?)?.length ?? 0,
      budgetsCount: (decoded['budgets'] as List<dynamic>?)?.length ?? 0,
      exportedAt: exportedAt,
      warnings: List<String>.unmodifiable(warnings),
    );
  }

  Set<String> _validateBackupRows(
    dynamic rawRows,
    String collection, {
    List<String> stringFields = const [],
    List<String> integerFields = const [],
    String? uniqueField,
  }) {
    final seen = <String>{};
    if (rawRows == null) return seen;
    if (rawRows is! List) {
      throw FormatException('Backup collection "$collection" must be a list.');
    }

    for (var index = 0; index < rawRows.length; index++) {
      final item = rawRows[index];
      if (item is! Map) {
        throw FormatException(
          'Invalid record at $collection[$index]: expected an object.',
        );
      }
      final row = _asMap(item);
      for (final field in stringFields) {
        final value = row[field];
        if (value is! String || value.trim().isEmpty) {
          throw FormatException(
            'Invalid $collection[$index].$field: expected a non-empty string.',
          );
        }
      }
      for (final field in integerFields) {
        if (_asInt(row[field]) == null) {
          throw FormatException(
            'Invalid $collection[$index].$field: expected an integer.',
          );
        }
      }
      if (uniqueField != null) {
        final value = row[uniqueField] as String;
        if (!seen.add(value)) {
          throw FormatException(
            'Duplicate "$uniqueField" in backup collection "$collection".',
          );
        }
      }
    }
    return seen;
  }

  Future<void> importLedgerJson(String jsonString) async {
    if (jsonString.length > _maxBackupCharacters) {
      throw const FormatException('Backup file is too large to import.');
    }
    final decoded = jsonDecode(jsonString);
    _validateBackupDocument(decoded);
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'Kapital') {
      throw const FormatException('Not a valid Kapital backup JSON snapshot.');
    }

    final rawAccounts = decoded['accounts'];
    final rawTransactions = decoded['transactions'];
    if (rawAccounts is! List<dynamic> || rawTransactions is! List<dynamic>) {
      throw const FormatException(
        'Backup JSON must include accounts and transactions lists.',
      );
    }

    final rawCategories =
        decoded['categories'] as List<dynamic>? ?? const <dynamic>[];
    final rawBudgets =
        decoded['budgets'] as List<dynamic>? ?? const <dynamic>[];
    final rawClients =
        decoded['clients'] as List<dynamic>? ?? const <dynamic>[];
    final rawAppointments =
        decoded['appointments'] as List<dynamic>? ?? const <dynamic>[];
    final rawTasks =
        decoded['daily_tasks'] as List<dynamic>? ?? const <dynamic>[];
    final rawNotes =
        decoded['quick_notes'] as List<dynamic>? ?? const <dynamic>[];
    final rawRates =
        decoded['exchange_rates'] as List<dynamic>? ?? const <dynamic>[];
    final rawSettings =
        decoded['settings'] as List<dynamic>? ?? const <dynamic>[];

    final now = DateTime.now().toUtc();

    await _db.transaction(() async {
      await _db.delete(_db.syncOutboxTable).go();
      await _db.delete(_db.transactionsTable).go();
      await _db.delete(_db.clientAppointmentsTable).go();
      await _db.delete(_db.clientsTable).go();
      await _db.delete(_db.dailyTasksTable).go();
      await _db.delete(_db.quickNotesTable).go();
      await _db.delete(_db.budgetsTable).go();
      await _db.delete(_db.accountsTable).go();
      await _db.delete(_db.categoriesTable).go();
      await _db.delete(_db.exchangeRatesTable).go();
      await _db.delete(_db.appSettingsTable).go();

      if (rawCategories.isEmpty || rawRates.isEmpty) {
        await _db.seedInitialData();
      }

      await _db.batch((b) {
        for (final item in rawSettings) {
          final m = _asMap(item);
          final key = m['key'] as String?;
          final value = m['value'] as String?;
          if (key == null || value == null) continue;
          b.insert(
            _db.appSettingsTable,
            AppSettingsTableCompanion.insert(
              key: key,
              value: value,
              updatedAt: _parseDate(m['updated_at'], now),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }

        for (final item in rawRates) {
          final m = _asMap(item);
          final pairKey = m['pair_key'] as String?;
          final baseCode = m['base_code'] as String?;
          final quoteCode = m['quote_code'] as String?;
          final rateScaled = _asInt(m['rate_scaled']);
          if (pairKey == null ||
              baseCode == null ||
              quoteCode == null ||
              rateScaled == null ||
              rateScaled <= 0) {
            continue;
          }
          b.insert(
            _db.exchangeRatesTable,
            ExchangeRatesTableCompanion.insert(
              pairKey: pairKey,
              baseCode: baseCode,
              quoteCode: quoteCode,
              rateScaled: rateScaled,
              source: Value((m['source'] as String?) ?? 'backup'),
              updatedAt: _parseDate(m['updated_at'], now),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }

        for (final item in rawCategories) {
          final m = _asMap(item);
          final id = m['id'] as String?;
          final name = m['name'] as String?;
          final kind = m['kind'] as String?;
          if (id == null || name == null || kind == null) continue;
          b.insert(
            _db.categoriesTable,
            CategoriesTableCompanion.insert(
              id: id,
              parentId: Value(m['parent_id'] as String?),
              name: name,
              kind: kind,
              iconKey: (m['icon_key'] as String?) ?? 'more',
              colorArgb: _asInt(m['color_argb']) ?? 0xFF78909C,
              isSystem: Value((m['is_system'] as bool?) ?? false),
              isArchived: Value((m['is_archived'] as bool?) ?? false),
              sortOrder: Value(_asInt(m['sort_order']) ?? 100),
              updatedAt: _parseDate(m['updated_at'], now),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }

        for (var i = 0; i < rawAccounts.length; i++) {
          final m = _asMap(rawAccounts[i]);
          final id = m['id'] as String?;
          final name = m['name'] as String?;
          final type = m['type'] as String?;
          final currencyCode = m['currency_code'] as String?;
          final cachedMinor = _asInt(m['cached_balance_minor']);
          if (id == null ||
              name == null ||
              type == null ||
              currencyCode == null ||
              cachedMinor == null) {
            continue;
          }
          final initialMinor = _asInt(m['initial_balance_minor']) ?? cachedMinor;
          b.insert(
            _db.accountsTable,
            AccountsTableCompanion.insert(
              id: id,
              name: name,
              type: type,
              currencyCode: currencyCode,
              initialBalanceMinor: initialMinor,
              cachedBalanceMinor: cachedMinor,
              iconKey: (m['icon_key'] as String?) ?? 'card',
              colorArgb: _asInt(m['color_argb']) ?? 0xFF1E3A8A,
              includeInTotal: Value((m['include_in_total'] as bool?) ?? true),
              isArchived: Value((m['is_archived'] as bool?) ?? false),
              sortOrder: Value(_asInt(m['sort_order']) ?? i),
              createdAt: _parseDate(m['created_at'], now),
              updatedAt: _parseDate(m['updated_at'], now),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }

        for (final item in rawClients) {
          final m = _asMap(item);
          final id = m['id'] as String?;
          final name = m['name'] as String?;
          if (id == null || name == null) continue;
          b.insert(
            _db.clientsTable,
            ClientsTableCompanion.insert(
              id: id,
              name: name,
              phone: Value(m['phone'] as String?),
              note: Value(m['note'] as String?),
              colorArgb: _asInt(m['color_argb']) ?? 0xFF0F766E,
              createdAt: _parseDate(m['created_at'], now),
              updatedAt: _parseDate(m['updated_at'], now),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }

        for (final item in rawTransactions) {
          final m = _asMap(item);
          final id = m['id'] as String?;
          final kind = m['kind'] as String?;
          final accountId = m['account_id'] as String?;
          final currencyCode = m['currency_code'] as String?;
          final amountMinor = _asInt(m['amount_minor']);
          if (id == null ||
              kind == null ||
              accountId == null ||
              currencyCode == null ||
              amountMinor == null) {
            continue;
          }
          b.insert(
            _db.transactionsTable,
            TransactionsTableCompanion.insert(
              id: id,
              kind: kind,
              accountId: accountId,
              currencyCode: currencyCode,
              amountMinor: amountMinor,
              destinationAccountId: Value(m['destination_account_id'] as String?),
              destinationCurrencyCode:
                  Value(m['destination_currency_code'] as String?),
              destinationAmountMinor:
                  Value(_asInt(m['destination_amount_minor'])),
              categoryId: Value(m['category_id'] as String?),
              clientId: Value(m['client_id'] as String?),
              note: Value(m['note'] as String?),
              occurredAt: _parseDate(m['occurred_at'], now),
              createdAt: _parseDate(m['created_at'], now),
              updatedAt: _parseDate(m['updated_at'], now),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }

        for (final item in rawAppointments) {
          final m = _asMap(item);
          final id = m['id'] as String?;
          final clientId = m['client_id'] as String?;
          final serviceTitle = m['service_title'] as String?;
          final priceMinor = _asInt(m['price_minor']);
          final currencyCode = m['currency_code'] as String?;
          if (id == null ||
              clientId == null ||
              serviceTitle == null ||
              priceMinor == null ||
              currencyCode == null) {
            continue;
          }
          b.insert(
            _db.clientAppointmentsTable,
            ClientAppointmentsTableCompanion.insert(
              id: id,
              clientId: clientId,
              serviceTitle: serviceTitle,
              scheduledAt: _parseDate(m['scheduled_at'], now),
              durationMinutes: Value(_asInt(m['duration_minutes']) ?? 60),
              priceMinor: priceMinor,
              currencyCode: currencyCode,
              status: Value((m['status'] as String?) ?? 'scheduled'),
              accountId: Value(m['account_id'] as String?),
              transactionId: Value(m['transaction_id'] as String?),
              note: Value(m['note'] as String?),
              createdAt: _parseDate(m['created_at'], now),
              updatedAt: _parseDate(m['updated_at'], now),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }

        for (final item in rawTasks) {
          final m = _asMap(item);
          final id = m['id'] as String?;
          final title = m['title'] as String?;
          if (id == null || title == null) continue;
          b.insert(
            _db.dailyTasksTable,
            DailyTasksTableCompanion.insert(
              id: id,
              title: title,
              scheduledAt: _parseDate(m['scheduled_at'], now),
              durationMinutes: Value(_asInt(m['duration_minutes']) ?? 30),
              priority: Value(_asInt(m['priority']) ?? 0),
              isCompleted: Value((m['is_completed'] as bool?) ?? false),
              colorArgb: _asInt(m['color_argb']) ?? 0xFF0F766E,
              note: Value(m['note'] as String?),
              createdAt: _parseDate(m['created_at'], now),
              updatedAt: _parseDate(m['updated_at'], now),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }

        for (final item in rawNotes) {
          final m = _asMap(item);
          final id = m['id'] as String?;
          if (id == null) continue;
          b.insert(
            _db.quickNotesTable,
            QuickNotesTableCompanion.insert(
              id: id,
              title: Value((m['title'] as String?) ?? ''),
              content: Value((m['content'] as String?) ?? ''),
              drawingJson: Value(m['drawing_json'] as String?),
              isPinned: Value((m['is_pinned'] as bool?) ?? false),
              colorArgb: Value(_asInt(m['color_argb']) ?? 0),
              createdAt: _parseDate(m['created_at'], now),
              updatedAt: _parseDate(m['updated_at'], now),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }

        for (final item in rawBudgets) {
          final m = _asMap(item);
          final id = m['id'] as String?;
          final limitMinor = _asInt(m['limit_amount_minor']);
          final currencyCode = m['currency_code'] as String?;
          if (id == null || limitMinor == null || currencyCode == null) continue;
          b.insert(
            _db.budgetsTable,
            BudgetsTableCompanion.insert(
              id: id,
              categoryId: Value(m['category_id'] as String?),
              limitAmountMinor: limitMinor,
              currencyCode: currencyCode,
              carryOver: Value((m['carry_over'] as bool?) ?? false),
              updatedAt: _parseDate(m['updated_at'], now),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }
      });
    });
  }

  Map<String, dynamic> _asMap(dynamic item) {
    if (item is Map<String, dynamic>) return item;
    if (item is Map<Object?, Object?>) {
      return Map<String, dynamic>.from(item);
    }
    return const <String, dynamic>{};
  }

  int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }

  DateTime _parseDate(dynamic value, DateTime fallback) {
    if (value is String) {
      return DateTime.tryParse(value) ?? fallback;
    }
    return fallback;
  }

  Future<void> _putSetting(String key, String value) async {
    await _db.into(_db.appSettingsTable).insertOnConflictUpdate(
          AppSettingsTableCompanion.insert(
            key: key,
            value: value,
            updatedAt: DateTime.now().toUtc(),
          ),
        );
  }
}
