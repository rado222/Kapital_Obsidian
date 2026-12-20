import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kapital/data/local/backup_file_service.dart';

void main() {
  late Directory tempRoot;
  late BackupFileService service;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('kapital_backup_test_');
    service = BackupFileService(
      documentsDirProvider: () async => Directory('${tempRoot.path}/docs'),
      tempDirProvider: () async {
        final dir = Directory('${tempRoot.path}/tmp');
        if (!dir.existsSync()) await dir.create(recursive: true);
        return dir;
      },
    );
  });

  tearDown(() async {
    if (tempRoot.existsSync()) {
      await tempRoot.delete(recursive: true);
    }
  });

  test('writes timestamped JSON export files with UTF-8 content', () async {
    const payload = '{"app":"Kapital","note":"Привет"}';
    final file = await service.writeExportFile(
      payload,
      now: DateTime(2026, 12, 20, 14, 5),
    );
    expect(file.existsSync(), isTrue);
    expect(file.path, endsWith('kapital_backup_2026-12-20_14-05.json'));
    expect(await file.readAsString(), payload);
  });

  test('saves and reads pre-restore safety snapshot atomically', () async {
    expect(await service.getPreRestoreBackupInfo(), isNull);
    expect(await service.readPreRestoreBackup(), isNull);

    const payload = '{"app":"Kapital","backup_version":2}';
    final info = await service.savePreRestoreSnapshot(payload);
    expect(info, isNotNull);
    expect(info!.byteLength, payload.length);

    final loadedInfo = await service.getPreRestoreBackupInfo();
    expect(loadedInfo, isNotNull);
    expect(loadedInfo!.byteLength, payload.length);
    expect(await service.readPreRestoreBackup(), payload);
  });
}
