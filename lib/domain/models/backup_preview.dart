import 'package:equatable/equatable.dart';

/// Validated summary of a Kapital JSON backup snapshot shown before restore.
class BackupPreview extends Equatable {
  const BackupPreview({
    required this.backupVersion,
    required this.accountsCount,
    required this.transactionsCount,
    required this.clientsCount,
    required this.appointmentsCount,
    required this.tasksCount,
    required this.notesCount,
    required this.budgetsCount,
    this.exportedAt,
    this.warnings = const <String>[],
  });

  final int backupVersion;
  final int accountsCount;
  final int transactionsCount;
  final int clientsCount;
  final int appointmentsCount;
  final int tasksCount;
  final int notesCount;
  final int budgetsCount;
  final DateTime? exportedAt;
  final List<String> warnings;

  @override
  List<Object?> get props => [
        backupVersion,
        accountsCount,
        transactionsCount,
        clientsCount,
        appointmentsCount,
        tasksCount,
        notesCount,
        budgetsCount,
        exportedAt,
        warnings,
      ];
}

/// Metadata about the automatic local safety backup saved right before restore.
class PreRestoreBackupInfo extends Equatable {
  const PreRestoreBackupInfo({
    required this.filePath,
    required this.savedAt,
    required this.byteLength,
  });

  final String filePath;
  final DateTime savedAt;
  final int byteLength;

  @override
  List<Object?> get props => [filePath, savedAt, byteLength];
}
