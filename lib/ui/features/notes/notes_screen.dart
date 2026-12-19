import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/domain/models/quick_note.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/apple_time_picker.dart';
import 'package:kapital/ui/features/notes/note_editor_screen.dart';
import 'package:kapital/ui/features/notes/widgets/handwriting_pad.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notesAsync = ref.watch(quickNotesProvider);
    final allNotes = notesAsync.value ?? const <QuickNote>[];
    final q = _query.trim().toLowerCase();

    final filtered = q.isEmpty
        ? allNotes
        : allNotes.where((n) {
            return n.title.toLowerCase().contains(q) ||
                n.content.toLowerCase().contains(q);
          }).toList();

    final pinned = filtered.where((n) => n.isPinned).toList();
    final others = filtered.where((n) => !n.isPinned).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('Заметки', 'Notes'),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('От руки', 'Handwrite'),
            onPressed: () {
              HapticFeedback.lightImpact();
              showNoteEditor(context, startWithHandwriting: true);
            },
            icon: const Icon(Icons.draw_rounded, size: 21),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: context.tr('Новая заметка', 'New note'),
              onPressed: () {
                HapticFeedback.lightImpact();
                showNoteEditor(context);
              },
              icon: const Icon(Icons.note_add_outlined, size: 22),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: context.tr(
                      'Поиск в заметках...',
                      'Search notes...',
                    ),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: notesAsync.isLoading && allNotes.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : filtered.isEmpty
                        ? _EmptyNotesView(
                            hasSearch: q.isNotEmpty,
                            onNewText: () => showNoteEditor(context),
                            onNewHandwriting: () => showNoteEditor(
                              context,
                              startWithHandwriting: true,
                            ),
                          )
                        : ListView(
                            physics: AppTheme.scrollPhysics,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                            children: [
                              if (pinned.isNotEmpty) ...[
                                InsetGroupedSection(
                                  header: context.tr('Закреплённые', 'Pinned'),
                                  children: [
                                    for (final note in pinned)
                                      _NoteListTile(
                                        note: note,
                                        onTap: () => showNoteEditor(
                                          context,
                                          note: note,
                                        ),
                                        onTogglePin: () => ref
                                            .read(ledgerRepositoryProvider)
                                            .toggleNotePinned(
                                              note.id,
                                              isPinned: !note.isPinned,
                                            ),
                                        onDelete: () =>
                                            _confirmDelete(context, ref, note),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                              ],
                              if (others.isNotEmpty)
                                InsetGroupedSection(
                                  header: pinned.isNotEmpty
                                      ? context.tr('Остальные', 'Notes')
                                      : null,
                                  children: [
                                    for (final note in others)
                                      _NoteListTile(
                                        note: note,
                                        onTap: () => showNoteEditor(
                                          context,
                                          note: note,
                                        ),
                                        onTogglePin: () => ref
                                            .read(ledgerRepositoryProvider)
                                            .toggleNotePinned(
                                              note.id,
                                              isPinned: !note.isPinned,
                                            ),
                                        onDelete: () =>
                                            _confirmDelete(context, ref, note),
                                      ),
                                  ],
                                ),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FrostedGlassBar(
        borderRadius: 24,
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                showNoteEditor(context);
              },
              icon: const Icon(Icons.edit_note_rounded, size: 18),
              label: Text(context.tr('Текстом', 'Type')),
            ),
            const SizedBox(width: 6),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                showNoteEditor(context, startWithHandwriting: true);
              },
              icon: const Icon(Icons.draw_rounded, size: 17),
              label: Text(context.tr('От руки', 'Draw')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    QuickNote note,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Удалить заметку?', 'Delete note?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(ctx.tr('Отмена', 'Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ctx.tr('Удалить', 'Delete')),
          ),
        ],
      ),
    );
    if (confirm == true) {
      unawaited(HapticFeedback.mediumImpact());
      await ref.read(ledgerRepositoryProvider).deleteQuickNote(note.id);
    }
  }
}

class _EmptyNotesView extends StatelessWidget {
  const _EmptyNotesView({
    required this.hasSearch,
    required this.onNewText,
    required this.onNewHandwriting,
  });

  final bool hasSearch;
  final VoidCallback onNewText;
  final VoidCallback onNewHandwriting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor:
                      theme.colorScheme.primary.withValues(alpha: 0.12),
                  child: Icon(
                    Icons.sticky_note_2_outlined,
                    size: 26,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  hasSearch
                      ? context.tr('Ничего не найдено', 'Nothing found')
                      : context.tr('Заметок пока нет', 'No notes yet'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hasSearch
                      ? context.tr(
                          'Попробуйте изменить запрос',
                          'Try a different search query',
                        )
                      : context.tr(
                          'Записывайте клиентов, черновики расписания и суммы текстом или сразу от руки пальцем.',
                          'Jot down clients, schedule drafts, and notes by typing or handwriting freely.',
                        ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (!hasSearch) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: onNewText,
                        icon: const Icon(Icons.edit_note_rounded, size: 18),
                        label: Text(context.tr('Написать текстом', 'Type note')),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: onNewHandwriting,
                        icon: const Icon(Icons.draw_rounded, size: 17),
                        label: Text(context.tr('От руки', 'Handwrite')),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteListTile extends StatelessWidget {
  const _NoteListTile({
    required this.note,
    required this.onTap,
    required this.onTogglePin,
    required this.onDelete,
  });

  final QuickNote note;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasTitle = note.title.trim().isNotEmpty;
    final primaryTitle = hasTitle
        ? note.title.trim()
        : (note.firstContentLine.isNotEmpty
            ? note.firstContentLine
            : context.tr('Рукописная заметка', 'Handwritten note'));

    final bodyPreview = hasTitle
        ? note.content.trim()
        : note.content
            .split('\n')
            .skip(1)
            .where((l) => l.trim().isNotEmpty)
            .join(' • ');

    final accent = note.colorArgb == 0 ? null : Color(note.colorArgb);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 4,
              height: 44,
              margin: const EdgeInsets.only(right: 12, top: 2),
              decoration: BoxDecoration(
                color: accent ?? theme.colorScheme.primary.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (note.isPinned) ...[
                        Icon(
                          Icons.push_pin_rounded,
                          size: 13,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          primaryTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (bodyPreview.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      bodyPreview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        FriendlyTime.formatDateTime(context, note.updatedAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      if (note.hasDrawing)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.draw_rounded,
                              size: 13,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              context.tr('От руки', 'Sketch'),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (note.hasDrawing) ...[
              const SizedBox(width: 8),
              SizedBox(
                width: 68,
                height: 54,
                child: NoteDrawingPreview(strokes: note.strokes),
              ),
            ],
            PopupMenuButton<String>(
              iconSize: 19,
              onSelected: (v) {
                if (v == 'pin') onTogglePin();
                if (v == 'delete') onDelete();
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: 'pin',
                  child: Row(
                    children: [
                      Icon(
                        note.isPinned
                            ? Icons.push_pin_outlined
                            : Icons.push_pin_rounded,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        note.isPinned
                            ? ctx.tr('Открепить', 'Unpin')
                            : ctx.tr('Закрепить', 'Pin'),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        ctx.tr('Удалить', 'Delete'),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
