import 'dart:convert';
import 'dart:io';

import 'package:kapital/domain/models/backup_preview.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Handles local `.json` backup export files and pre-restore recovery snapshots.
class BackupFileService {
  BackupFileService({
    Future<Directory> Function()? documentsDirProvider,
    Future<Directory> Function()? tempDirProvider,
  })  : _documentsDirProvider =
            documentsDirProvider ?? getApplicationDocumentsDirectory,
        _tempDirProvider = tempDirProvider ?? getTemporaryDirectory;

  static const String _backupsFolder = 'backups';
  static const String _preRestoreFileName = 'pre_restore_latest.json';

  final Future<Directory> Function() _documentsDirProvider;
  final Future<Directory> Function() _tempDirProvider;

  /// Writes a timestamped `.json` export file into the temporary directory
  /// ready for the native OS share sheet or AirDrop/Files transfer.
  Future<File> writeExportFile(String jsonContent, {DateTime? now}) async {
    final tempDir = await _tempDirProvider();
    final ts = (now ?? DateTime.now()).toLocal();
    final stamp =
        '${ts.year.toString().padLeft(4, '0')}-'
        '${ts.month.toString().padLeft(2, '0')}-'
        '${ts.day.toString().padLeft(2, '0')}_'
        '${ts.hour.toString().padLeft(2, '0')}-'
        '${ts.minute.toString().padLeft(2, '0')}';
    final filePath = p.join(tempDir.path, 'kapital_backup_$stamp.json');
    final file = File(filePath);
    await file.writeAsBytes(utf8.encode(jsonContent), flush: true);
    return file;
  }

  /// Atomically saves a recovery snapshot of the current database before
  /// overwriting it with an imported backup.
  Future<PreRestoreBackupInfo?> savePreRestoreSnapshot(
    String jsonContent,
  ) async {
    try {
      final docsDir = await _documentsDirProvider();
      final backupsDir = Directory(p.join(docsDir.path, _backupsFolder));
      if (!backupsDir.existsSync()) {
        await backupsDir.create(recursive: true);
      }
      final targetPath = p.join(backupsDir.path, _preRestoreFileName);
      final tempPath = '$targetPath.tmp';
      final bytes = utf8.encode(jsonContent);
      final tempFile = File(tempPath);
      await tempFile.writeAsBytes(bytes, flush: true);
      final targetFile = await tempFile.rename(targetPath);
      final stat = await targetFile.stat();
      return PreRestoreBackupInfo(
        filePath: targetFile.path,
        savedAt: stat.modified,
        byteLength: bytes.length,
      );
    } catch (_) {
      return null;
    }
  }

  /// Returns metadata for the latest pre-restore safety snapshot, if present.
  Future<PreRestoreBackupInfo?> getPreRestoreBackupInfo() async {
    try {
      final docsDir = await _documentsDirProvider();
      final file = File(
        p.join(docsDir.path, _backupsFolder, _preRestoreFileName),
      );
      if (!file.existsSync()) return null;
      final stat = await file.stat();
      if (stat.size <= 0) return null;
      return PreRestoreBackupInfo(
        filePath: file.path,
        savedAt: stat.modified,
        byteLength: stat.size,
      );
    } catch (_) {
      return null;
    }
  }

  /// Reads the stored pre-restore safety snapshot, or `null` if unavailable.
  Future<String?> readPreRestoreBackup() async {
    try {
      final docsDir = await _documentsDirProvider();
      final file = File(
        p.join(docsDir.path, _backupsFolder, _preRestoreFileName),
      );
      if (!file.existsSync()) return null;
      return await file.readAsString(encoding: utf8);
    } catch (_) {
      return null;
    }
  }
}
