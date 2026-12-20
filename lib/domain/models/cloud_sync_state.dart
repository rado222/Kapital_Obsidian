import 'package:equatable/equatable.dart';

/// Current lifecycle status of Android <-> iOS cloud synchronization.
enum CloudSyncStatus {
  disconnected,
  idle,
  syncing,
  synced,
  conflict,
  error,
}

/// Explicit user choice when both local and cloud data changed concurrently.
enum CloudSyncResolution {
  keepLocalPush,
  useCloudPull,
}

/// Non-secret metadata for an active Supabase cloud sync connection.
class CloudSyncSession extends Equatable {
  const CloudSyncSession({
    required this.supabaseUrl,
    required this.email,
    required this.userId,
    required this.deviceName,
    required this.autoSyncEnabled,
    required this.lastRevision,
    this.lastSyncedAt,
  });

  final String supabaseUrl;
  final String email;
  final String userId;
  final String deviceName;
  final bool autoSyncEnabled;
  final int lastRevision;
  final DateTime? lastSyncedAt;

  @override
  List<Object?> get props => [
        supabaseUrl,
        email,
        userId,
        deviceName,
        autoSyncEnabled,
        lastRevision,
        lastSyncedAt,
      ];
}

/// Remote vault revision stored in Supabase `public.kapital_vaults`.
class CloudSyncSnapshot extends Equatable {
  const CloudSyncSnapshot({
    required this.userId,
    required this.revision,
    required this.deviceName,
    required this.updatedAt,
    required this.payloadJson,
  });

  final String userId;
  final int revision;
  final String deviceName;
  final DateTime updatedAt;
  final String payloadJson;

  @override
  List<Object?> get props => [
        userId,
        revision,
        deviceName,
        updatedAt,
        payloadJson,
      ];
}

/// Immutable UI state emitted by the cloud sync controller.
class CloudSyncState extends Equatable {
  const CloudSyncState({
    required this.status,
    this.session,
    this.remoteConflict,
    this.errorMessage,
  });

  const CloudSyncState.disconnected()
      : status = CloudSyncStatus.disconnected,
        session = null,
        remoteConflict = null,
        errorMessage = null;

  final CloudSyncStatus status;
  final CloudSyncSession? session;
  final CloudSyncSnapshot? remoteConflict;
  final String? errorMessage;

  bool get isConnected => session != null;

  CloudSyncState copyWith({
    CloudSyncStatus? status,
    CloudSyncSession? session,
    bool clearSession = false,
    CloudSyncSnapshot? remoteConflict,
    bool clearConflict = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CloudSyncState(
      status: status ?? this.status,
      session: clearSession ? null : (session ?? this.session),
      remoteConflict:
          clearConflict ? null : (remoteConflict ?? this.remoteConflict),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, session, remoteConflict, errorMessage];
}

/// Domain exception surfaced by cloud sync auth or transport errors.
class CloudSyncException implements Exception {
  const CloudSyncException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}
