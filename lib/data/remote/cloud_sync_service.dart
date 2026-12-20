import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kapital/data/local/backup_file_service.dart';
import 'package:kapital/data/remote/supabase_vault_client.dart';
import 'package:kapital/domain/models/cloud_sync_state.dart';
import 'package:kapital/domain/repositories/ledger_repository.dart';

/// Abstraction over OS Keychain / Keystore for testable secure token storage.
abstract interface class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  const FlutterSecureKeyValueStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {}
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {}
  }
}

/// Offline-first cloud sync coordinator for syncing Kapital across Android & iOS
/// via Supabase `public.kapital_vaults` with optimistic revision conflict checks.
class CloudSyncService {
  CloudSyncService({
    required LedgerRepository repository,
    required BackupFileService backupFileService,
    SupabaseVaultClient? client,
    SecureKeyValueStore? secureStore,
  })  : _repository = repository,
        _backupFileService = backupFileService,
        _client = client ?? SupabaseVaultClient(),
        _store = secureStore ?? const FlutterSecureKeyValueStore();

  static const String _kUrl = 'kapital_sync_url';
  static const String _kAnonKey = 'kapital_sync_anon_key';
  static const String _kAccessToken = 'kapital_sync_access_token';
  static const String _kRefreshToken = 'kapital_sync_refresh_token';
  static const String _kUserId = 'kapital_sync_user_id';
  static const String _kEmail = 'kapital_sync_email';
  static const String _kDeviceName = 'kapital_sync_device_name';
  static const String _kAutoSync = 'kapital_sync_auto_enabled';
  static const String _kLastRevision = 'kapital_sync_last_revision';
  static const String _kLastSyncedAt = 'kapital_sync_last_synced_at';

  final LedgerRepository _repository;
  final BackupFileService _backupFileService;
  final SupabaseVaultClient _client;
  final SecureKeyValueStore _store;

  static String defaultDeviceName() {
    if (kIsWeb) return 'Web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'Android',
      TargetPlatform.iOS => 'iPhone',
      TargetPlatform.macOS => 'Mac',
      TargetPlatform.windows => 'Windows',
      TargetPlatform.linux => 'Linux',
      TargetPlatform.fuchsia => 'Device',
    };
  }

  Future<CloudSyncSession?> loadSession() async {
    final url = await _store.read(_kUrl);
    final anonKey = await _store.read(_kAnonKey);
    final accessToken = await _store.read(_kAccessToken);
    final userId = await _store.read(_kUserId);
    final email = await _store.read(_kEmail);
    if (url == null ||
        url.isEmpty ||
        anonKey == null ||
        anonKey.isEmpty ||
        accessToken == null ||
        accessToken.isEmpty ||
        userId == null ||
        userId.isEmpty) {
      return null;
    }
    final deviceName = await _store.read(_kDeviceName) ?? defaultDeviceName();
    final autoSync = (await _store.read(_kAutoSync)) != 'false';
    final lastRevision =
        int.tryParse(await _store.read(_kLastRevision) ?? '') ?? 0;
    final rawSyncedAt = await _store.read(_kLastSyncedAt);
    final lastSyncedAt =
        rawSyncedAt != null ? DateTime.tryParse(rawSyncedAt) : null;

    return CloudSyncSession(
      supabaseUrl: url,
      email: email ?? '',
      userId: userId,
      deviceName: deviceName,
      autoSyncEnabled: autoSync,
      lastRevision: lastRevision,
      lastSyncedAt: lastSyncedAt,
    );
  }

  Future<CloudSyncSession> connect({
    required String supabaseUrl,
    required String anonKey,
    required String email,
    required String password,
    required bool createAccount,
    String? deviceName,
  }) async {
    final normalizedUrl = _client.normalizeProjectUrl(supabaseUrl);
    final trimmedAnon = anonKey.trim();
    if (trimmedAnon.isEmpty) {
      throw const CloudSyncException('Enter your Supabase anon/publishable key.');
    }
    if (email.trim().isEmpty || password.length < 6) {
      throw const CloudSyncException(
        'Enter a valid email and password (at least 6 characters).',
      );
    }

    final tokens = createAccount
        ? await _client.signUpWithPassword(
            supabaseUrl: normalizedUrl,
            anonKey: trimmedAnon,
            email: email,
            password: password,
          )
        : await _client.signInWithPassword(
            supabaseUrl: normalizedUrl,
            anonKey: trimmedAnon,
            email: email,
            password: password,
          );

    final resolvedDevice = (deviceName != null && deviceName.trim().isNotEmpty)
        ? deviceName.trim()
        : defaultDeviceName();

    await _store.write(_kUrl, normalizedUrl);
    await _store.write(_kAnonKey, trimmedAnon);
    await _store.write(_kAccessToken, tokens.accessToken);
    await _store.write(_kRefreshToken, tokens.refreshToken);
    await _store.write(_kUserId, tokens.userId);
    await _store.write(_kEmail, tokens.email);
    await _store.write(_kDeviceName, resolvedDevice);
    await _store.write(_kAutoSync, 'true');
    await _store.write(_kLastRevision, '0');

    return CloudSyncSession(
      supabaseUrl: normalizedUrl,
      email: tokens.email,
      userId: tokens.userId,
      deviceName: resolvedDevice,
      autoSyncEnabled: true,
      lastRevision: 0,
    );
  }

  Future<CloudSyncSession?> setAutoSyncEnabled({required bool enabled}) async {
    await _store.write(_kAutoSync, enabled ? 'true' : 'false');
    return loadSession();
  }

  Future<void> disconnect() async {
    for (final key in const [
      _kUrl,
      _kAnonKey,
      _kAccessToken,
      _kRefreshToken,
      _kUserId,
      _kEmail,
      _kDeviceName,
      _kAutoSync,
      _kLastRevision,
      _kLastSyncedAt,
    ]) {
      await _store.delete(key);
    }
  }

  /// Synchronizes local Drift ledger with Supabase `public.kapital_vaults`.
  ///
  /// Uses optimistic revision numbers:
  /// - If remote is empty, uploads local ledger as revision 1.
  /// - If remote has a newer revision and local has no pending changes, saves
  ///   an automatic pre-restore recovery snapshot and pulls remote safely.
  /// - If BOTH remote and local changed concurrently, returns
  ///   [CloudSyncStatus.conflict] so the user picks which side wins.
  Future<CloudSyncState> syncNow({CloudSyncResolution? resolution}) async {
    final session = await loadSession();
    if (session == null) {
      return const CloudSyncState.disconnected();
    }

    final anonKey = await _store.read(_kAnonKey) ?? '';
    final accessToken = await _store.read(_kAccessToken) ?? '';

    try {
      final remote = await _runWithTokenRefresh(
        url: session.supabaseUrl,
        anonKey: anonKey,
        initialToken: accessToken,
        action: (token) => _client.fetchVault(
          supabaseUrl: session.supabaseUrl,
          anonKey: anonKey,
          accessToken: token,
          userId: session.userId,
        ),
      );

      final freshToken = await _store.read(_kAccessToken) ?? accessToken;
      final pendingChanges = await _repository.watchPendingSyncCount().first;
      final now = DateTime.now().toUtc();

      if (remote == null) {
        final localJson = await _repository.exportLedgerJson();
        const nextRev = 1;
        await _client.upsertVault(
          supabaseUrl: session.supabaseUrl,
          anonKey: anonKey,
          accessToken: freshToken,
          snapshot: CloudSyncSnapshot(
            userId: session.userId,
            revision: nextRev,
            deviceName: session.deviceName,
            updatedAt: now,
            payloadJson: localJson,
          ),
        );
        await _repository.clearPendingSyncOutbox();
        final updated = await _saveSyncSuccess(nextRev, now);
        return CloudSyncState(status: CloudSyncStatus.synced, session: updated);
      }

      if (remote.revision > session.lastRevision) {
        if (resolution == CloudSyncResolution.keepLocalPush) {
          final localJson = await _repository.exportLedgerJson();
          final nextRev = remote.revision + 1;
          await _client.upsertVault(
            supabaseUrl: session.supabaseUrl,
            anonKey: anonKey,
            accessToken: freshToken,
            snapshot: CloudSyncSnapshot(
              userId: session.userId,
              revision: nextRev,
              deviceName: session.deviceName,
              updatedAt: now,
              payloadJson: localJson,
            ),
          );
          await _repository.clearPendingSyncOutbox();
          final updated = await _saveSyncSuccess(nextRev, now);
          return CloudSyncState(
            status: CloudSyncStatus.synced,
            session: updated,
          );
        }

        if (resolution == CloudSyncResolution.useCloudPull ||
            pendingChanges == 0) {
          // Validate remote snapshot before modifying local DB.
          _repository.inspectLedgerJson(remote.payloadJson);
          final preRestoreJson = await _repository.exportLedgerJson();
          await _backupFileService.savePreRestoreSnapshot(preRestoreJson);
          await _repository.importLedgerJson(remote.payloadJson);
          await _repository.clearPendingSyncOutbox();
          final updated = await _saveSyncSuccess(remote.revision, now);
          return CloudSyncState(
            status: CloudSyncStatus.synced,
            session: updated,
          );
        }

        // Concurrent edits on both devices: surface explicit conflict choice.
        return CloudSyncState(
          status: CloudSyncStatus.conflict,
          session: session,
          remoteConflict: remote,
        );
      }

      // Remote is at or behind our last synced revision.
      if (pendingChanges > 0 ||
          resolution == CloudSyncResolution.keepLocalPush) {
        final localJson = await _repository.exportLedgerJson();
        final nextRev = remote.revision + 1;
        await _client.upsertVault(
          supabaseUrl: session.supabaseUrl,
          anonKey: anonKey,
          accessToken: freshToken,
          snapshot: CloudSyncSnapshot(
            userId: session.userId,
            revision: nextRev,
            deviceName: session.deviceName,
            updatedAt: now,
            payloadJson: localJson,
          ),
        );
        await _repository.clearPendingSyncOutbox();
        final updated = await _saveSyncSuccess(nextRev, now);
        return CloudSyncState(status: CloudSyncStatus.synced, session: updated);
      }

      final updated = await _saveSyncSuccess(remote.revision, now);
      return CloudSyncState(status: CloudSyncStatus.synced, session: updated);
    } on CloudSyncException catch (e) {
      return CloudSyncState(
        status: CloudSyncStatus.error,
        session: session,
        errorMessage: e.message,
      );
    } on FormatException catch (e) {
      return CloudSyncState(
        status: CloudSyncStatus.error,
        session: session,
        errorMessage: 'Cloud snapshot validation failed: ${e.message}',
      );
    } catch (e) {
      return CloudSyncState(
        status: CloudSyncStatus.error,
        session: session,
        errorMessage: e.toString(),
      );
    }
  }

  Future<T> _runWithTokenRefresh<T>({
    required String url,
    required String anonKey,
    required String initialToken,
    required Future<T> Function(String accessToken) action,
  }) async {
    try {
      return await action(initialToken);
    } on CloudSyncException catch (e) {
      if (!e.isUnauthorized) rethrow;
      final refreshToken = await _store.read(_kRefreshToken);
      if (refreshToken == null || refreshToken.isEmpty) rethrow;
      final refreshed = await _client.refreshAccessToken(
        supabaseUrl: url,
        anonKey: anonKey,
        refreshToken: refreshToken,
      );
      await _store.write(_kAccessToken, refreshed.accessToken);
      await _store.write(_kRefreshToken, refreshed.refreshToken);
      return action(refreshed.accessToken);
    }
  }

  Future<CloudSyncSession?> _saveSyncSuccess(
    int revision,
    DateTime syncedAt,
  ) async {
    await _store.write(_kLastRevision, revision.toString());
    await _store.write(_kLastSyncedAt, syncedAt.toIso8601String());
    return loadSession();
  }
}
