import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/data/local/app_database.dart';
import 'package:kapital/data/local/backup_file_service.dart';
import 'package:kapital/data/remote/cloud_sync_service.dart';
import 'package:kapital/data/remote/supabase_vault_client.dart';
import 'package:kapital/data/repositories/drift_ledger_repository.dart';
import 'package:kapital/domain/models/account.dart';
import 'package:kapital/domain/models/cloud_sync_state.dart';

class _MemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> data = <String, String>{};

  @override
  Future<void> delete(String key) async {
    data.remove(key);
  }

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async {
    data[key] = value;
  }
}

void main() {
  late AppDatabase db;
  late DriftLedgerRepository repo;
  late Directory tempDir;
  late BackupFileService backupFiles;
  late _MemorySecureStore secureStore;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftLedgerRepository(db);
    tempDir = await Directory.systemTemp.createTemp('kapital_sync_test_');
    backupFiles = BackupFileService(
      documentsDirProvider: () async => Directory('${tempDir.path}/docs'),
      tempDirProvider: () async => Directory('${tempDir.path}/tmp'),
    );
    secureStore = _MemorySecureStore();
  });

  tearDown(() async {
    await db.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('pushes initial vault, pulls newer revision with pre-restore backup, and detects conflicts',
      () async {
    Map<String, dynamic>? cloudRow;
    var expiredOnce = false;

    final mockHttp = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/auth/v1/token')) {
        final grant = request.url.queryParameters['grant_type'];
        final token = grant == 'refresh_token' ? 'fresh_access' : 'init_access';
        return http.Response(
          jsonEncode({
            'access_token': token,
            'refresh_token': 'refresh_tok',
            'user': {'id': 'user-123', 'email': 'owner@example.com'},
          }),
          200,
        );
      }

      if (path.endsWith('/rest/v1/kapital_vaults') && request.method == 'GET') {
        if (expiredOnce &&
            request.headers['Authorization'] == 'Bearer init_access') {
          expiredOnce = false;
          return http.Response(jsonEncode({'message': 'JWT expired'}), 401);
        }
        return http.Response.bytes(
          utf8.encode(
            jsonEncode(cloudRow == null ? const <dynamic>[] : [cloudRow]),
          ),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (path.endsWith('/rest/v1/kapital_vaults') && request.method == 'POST') {
        cloudRow = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('', 201);
      }

      return http.Response('Not Found', 404);
    });

    final service = CloudSyncService(
      repository: repo,
      backupFileService: backupFiles,
      client: SupabaseVaultClient(httpClient: mockHttp),
      secureStore: secureStore,
    );

    // 1. Seed local data & verify app_lock_enabled is excluded from exported JSON
    await repo.setAppLockEnabled(enabled: true);
    final acc = await repo.createAccount(
      name: 'Samsung Card',
      type: AccountType.card,
      currency: CurrencyCatalog.rub,
      initialBalanceMinor: 500000,
      iconKey: 'card',
      colorArgb: 0xFF1E3A8A,
    );
    final exportedCheck =
        jsonDecode(await repo.exportLedgerJson()) as Map<String, dynamic>;
    final settingsList =
        (exportedCheck['settings'] as List<dynamic>).cast<Map<String, dynamic>>();
    expect(settingsList.any((s) => s['key'] == 'app_lock_enabled'), isFalse);

    // 2. Connect & initial sync uploads rev #1 and clears sync_outbox
    await service.connect(
      supabaseUrl: 'https://demo.supabase.co',
      anonKey: 'anon-key',
      email: 'owner@example.com',
      password: 'password123',
      createAccount: false,
      deviceName: 'Samsung A54',
    );
    final firstSync = await service.syncNow();
    expect(firstSync.status, CloudSyncStatus.synced);
    expect(firstSync.session!.lastRevision, 1);
    expect(cloudRow, isNotNull);
    expect(cloudRow!['revision'], 1);
    expect(await repo.watchPendingSyncCount().first, 0);

    // 3. Simulate another phone (iPhone) pushing rev #2 + expired JWT auto-refresh
    final remotePayload =
        jsonDecode(jsonEncode(cloudRow!['payload_json'])) as Map<String, dynamic>;
    final remoteAccounts = remotePayload['accounts'] as List<dynamic>;
    (remoteAccounts.first as Map<String, dynamic>)['name'] = 'Synced From iPhone';
    cloudRow = {
      'user_id': 'user-123',
      'revision': 2,
      'device_name': 'iPhone',
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'payload_json': remotePayload,
    };
    expiredOnce = true;

    final pullSync = await service.syncNow();
    expect(pullSync.status, CloudSyncStatus.synced);
    expect(pullSync.session!.lastRevision, 2);
    expect((await repo.watchAccounts().first).single.name, 'Synced From iPhone');
    expect(await backupFiles.getPreRestoreBackupInfo(), isNotNull);

    // 4. Simulate concurrent conflict: iPhone pushes rev #3 while Samsung edits locally
    await repo.updateAccount(
      accountId: acc.id,
      name: 'Local Samsung Edit',
      type: AccountType.card,
      newBalanceMinor: 600000,
      iconKey: 'card',
      colorArgb: 0xFF1E3A8A,
      includeInTotal: true,
    );
    cloudRow = {
      'user_id': 'user-123',
      'revision': 3,
      'device_name': 'iPhone',
      'updated_at': DateTime.now().toUtc().toIso8601String(),
      'payload_json': remotePayload,
    };

    final conflictResult = await service.syncNow();
    expect(conflictResult.status, CloudSyncStatus.conflict);
    expect(conflictResult.remoteConflict!.revision, 3);
    // Local edits must remain untouched during conflict
    expect((await repo.watchAccounts().first).single.name, 'Local Samsung Edit');

    // 5. Resolve conflict by keeping local device -> uploads rev #4
    final resolved = await service.syncNow(
      resolution: CloudSyncResolution.keepLocalPush,
    );
    expect(resolved.status, CloudSyncStatus.synced);
    expect(resolved.session!.lastRevision, 4);
    expect(cloudRow!['revision'], 4);
    expect(await repo.watchPendingSyncCount().first, 0);
  });
}
