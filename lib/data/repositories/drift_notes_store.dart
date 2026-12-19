import 'package:drift/drift.dart';
import 'package:kapital/core/utils/id_generator.dart';
import 'package:kapital/data/local/app_database.dart';
import 'package:kapital/data/repositories/drift_mappers.dart';
import 'package:kapital/domain/models/quick_note.dart';

/// Handles atomic Drift persistence for freehand & text quick notes.
class DriftNotesStore {
  DriftNotesStore(this._db);

  final AppDatabase _db;

  Stream<List<QuickNote>> watchQuickNotes() {
    final query = _db.select(_db.quickNotesTable)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.desc(t.isPinned),
        (t) => OrderingTerm.desc(t.updatedAt),
      ]);

    return query.watch().map((rows) => rows.map(mapQuickNoteRow).toList());
  }

  Future<QuickNote> upsertQuickNote({
    String? id,
    required String title,
    required String content,
    String? drawingJson,
    bool isPinned = false,
    int colorArgb = 0,
  }) async {
    final now = DateTime.now().toUtc();
    final noteId = id ?? IdGenerator.newId();
    final cleanTitle = title.trim();
    final cleanDrawing =
        (drawingJson == null || drawingJson.trim().isEmpty) ? null : drawingJson;

    return _db.transaction(() async {
      final existing = id == null
          ? null
          : await (_db.select(_db.quickNotesTable)
                ..where((t) => t.id.equals(id)))
              .getSingleOrNull();
      final createdAt = existing?.createdAt ?? now;

      await _db.into(_db.quickNotesTable).insertOnConflictUpdate(
            QuickNotesTableCompanion.insert(
              id: noteId,
              title: Value(cleanTitle),
              content: Value(content),
              drawingJson: Value(cleanDrawing),
              isPinned: Value(isPinned),
              colorArgb: Value(colorArgb),
              createdAt: createdAt,
              updatedAt: now,
            ),
          );

      await enqueueSyncOutbox(
        _db,
        entityTable: 'quick_notes',
        entityId: noteId,
        operation: 'upsert',
        payload: {
          'id': noteId,
          'title': cleanTitle,
          'content': content,
          'drawing_json': cleanDrawing,
          'is_pinned': isPinned,
          'color_argb': colorArgb,
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );

      return QuickNote(
        id: noteId,
        title: cleanTitle,
        content: content,
        drawingJson: cleanDrawing,
        isPinned: isPinned,
        colorArgb: colorArgb,
        createdAt: createdAt,
        updatedAt: now,
      );
    });
  }

  Future<void> toggleNotePinned(
    String noteId, {
    required bool isPinned,
  }) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await (_db.update(_db.quickNotesTable)..where((t) => t.id.equals(noteId)))
          .write(
        QuickNotesTableCompanion(
          isPinned: Value(isPinned),
          updatedAt: Value(now),
        ),
      );

      await enqueueSyncOutbox(
        _db,
        entityTable: 'quick_notes',
        entityId: noteId,
        operation: 'upsert',
        payload: {
          'id': noteId,
          'is_pinned': isPinned,
          'updated_at': now.toIso8601String(),
        },
        now: now,
      );
    });
  }

  Future<void> deleteQuickNote(String noteId) async {
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await (_db.update(_db.quickNotesTable)..where((t) => t.id.equals(noteId)))
          .write(
        QuickNotesTableCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      await enqueueSyncOutbox(
        _db,
        entityTable: 'quick_notes',
        entityId: noteId,
        operation: 'delete',
        payload: {'id': noteId, 'deleted_at': now.toIso8601String()},
        now: now,
      );
    });
  }
}
