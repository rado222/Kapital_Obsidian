import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/domain/models/quick_note.dart';
import 'package:kapital/domain/use_cases/parse_schedule_notes_use_case.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/apple_time_picker.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:kapital/ui/features/notes/widgets/handwriting_pad.dart';
import 'package:kapital/ui/features/notes/widgets/schedule_parse_preview_sheet.dart';

const List<int> kNoteColorPalette = <int>[
  0,
  0xFFD97706,
  0xFF0F766E,
  0xFF2563EB,
  0xFFE11D48,
  0xFF7C3AED,
];

enum _NoteEditorMode { text, handwriting }

Future<void> showNoteEditor(
  BuildContext context, {
  QuickNote? note,
  bool startWithHandwriting = false,
}) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => NoteEditorScreen(
        initialNote: note,
        startWithHandwriting: startWithHandwriting,
      ),
    ),
  );
}

class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({
    this.initialNote,
    this.startWithHandwriting = false,
    super.key,
  });

  final QuickNote? initialNote;
  final bool startWithHandwriting;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  static const _parser = ParseScheduleNotesUseCase();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  late _NoteEditorMode _mode;
  late bool _isPinned;
  late int _colorArgb;
  late List<NoteStroke> _strokes;

  bool _dirty = false;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialNote;
    _titleCtrl = TextEditingController(text: existing?.title ?? '');
    _contentCtrl = TextEditingController(text: existing?.content ?? '');
    _isPinned = existing?.isPinned ?? false;
    _colorArgb = existing?.colorArgb ?? 0;
    _strokes = existing?.strokes ?? const [];

    if (widget.startWithHandwriting) {
      _mode = _NoteEditorMode.handwriting;
    } else if (existing != null &&
        existing.title.trim().isEmpty &&
        existing.content.trim().isEmpty &&
        existing.hasDrawing) {
      _mode = _NoteEditorMode.handwriting;
    } else {
      _mode = _NoteEditorMode.text;
    }

    _titleCtrl.addListener(_markDirty);
    _contentCtrl.addListener(_onContentChanged);
  }

  @override
  void dispose() {
    _titleCtrl.removeListener(_markDirty);
    _contentCtrl.removeListener(_onContentChanged);
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (!_dirty) {
      setState(() => _dirty = true);
    }
  }

  void _onContentChanged() {
    setState(() {
      _dirty = true;
    });
  }

  bool get _hasAnyContent =>
      _titleCtrl.text.trim().isNotEmpty ||
      _contentCtrl.text.trim().isNotEmpty ||
      _strokes.isNotEmpty;

  Future<void> _saveAndClose() async {
    if (_closing) return;
    setState(() => _closing = true);

    final repo = ref.read(ledgerRepositoryProvider);
    final existing = widget.initialNote;
    final drawingJson = encodeNoteStrokes(_strokes);

    if (existing == null && !_hasAnyContent) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    if (existing != null && !_hasAnyContent) {
      await repo.deleteQuickNote(existing.id);
      if (mounted) Navigator.of(context).pop();
      return;
    }

    if (_dirty || existing == null) {
      await repo.upsertQuickNote(
        id: existing?.id,
        title: _titleCtrl.text,
        content: _contentCtrl.text,
        drawingJson: drawingJson,
        isPinned: _isPinned,
        colorArgb: _colorArgb,
      );
    }

    if (mounted) {
      unawaited(HapticFeedback.lightImpact());
      Navigator.of(context).pop();
    }
  }

  Future<void> _deleteNote() async {
    if (_closing) return;
    final existing = widget.initialNote;
    if (existing != null) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(ctx.tr('Удалить заметку?', 'Delete note?')),
          content: Text(
            ctx.tr(
              'Заметка и набросок будут удалены.',
              'The note and any sketch will be deleted.',
            ),
          ),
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
      if (confirm != true) return;
      if (mounted) {
        setState(() => _closing = true);
        await ref.read(ledgerRepositoryProvider).deleteQuickNote(existing.id);
      }
    } else {
      setState(() => _closing = true);
    }
    if (mounted) Navigator.of(context).pop();
  }

  void _insertCheckbox() {
    final text = _contentCtrl.text;
    final selection = _contentCtrl.selection;
    final offset =
        selection.isValid ? selection.start.clamp(0, text.length) : text.length;
    final needsNewline = offset > 0 && text[offset - 1] != '\n';
    final insertion = '${needsNewline ? '\n' : ''}☐ ';
    final updated = text.replaceRange(offset, offset, insertion);
    _contentCtrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: offset + insertion.length),
    );
    unawaited(HapticFeedback.selectionClick());
  }

  void _switchMode(_NoteEditorMode next) {
    if (next == _mode) return;
    if (next == _NoteEditorMode.handwriting) {
      FocusScope.of(context).unfocus();
    }
    setState(() => _mode = next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parsedSchedule = _parser.parse(_contentCtrl.text);
    final accent = _colorArgb == 0 ? null : Color(_colorArgb);

    return PopScope(
      canPop: _closing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_saveAndClose());
        }
      },
      child: Scaffold(
        backgroundColor: accent != null
            ? Color.lerp(
                AppTheme.groupedSurface(context),
                accent,
                AppTheme.isDark(context) ? 0.10 : 0.05,
              )
            : null,
        appBar: AppBar(
          leading: IconButton(
            tooltip: context.tr('Назад', 'Back'),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: _saveAndClose,
          ),
          titleSpacing: 0,
          title: widget.initialNote != null
              ? Text(
                  FriendlyTime.formatDateTime(
                    context,
                    widget.initialNote!.updatedAt,
                  ),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              : Text(
                  context.tr('Новая заметка', 'New Note'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
          actions: [
            IconButton(
              tooltip: context.tr('Закрепить', 'Pin'),
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _isPinned = !_isPinned;
                  _dirty = true;
                });
              },
              icon: Icon(
                _isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                color: _isPinned ? theme.colorScheme.primary : null,
                size: 20,
              ),
            ),
            if (widget.initialNote != null || _hasAnyContent)
              IconButton(
                tooltip: context.tr('Удалить', 'Delete'),
                onPressed: _deleteNote,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: theme.colorScheme.error,
                  size: 20,
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: _closing ? null : _saveAndClose,
                child: Text(
                  context.tr('Готово', 'Done'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppleSlidingToggle<_NoteEditorMode>(
                      compact: true,
                      selected: _mode,
                      segments: [
                        (
                          value: _NoteEditorMode.text,
                          label: context.tr('Текст', 'Text'),
                          icon: Icons.edit_note_rounded,
                        ),
                        (
                          value: _NoteEditorMode.handwriting,
                          label: _strokes.isEmpty
                              ? context.tr('От руки', 'Handwriting')
                              : '${context.tr('От руки', 'Sketch')} (${_strokes.length})',
                          icon: Icons.draw_rounded,
                        ),
                      ],
                      onChanged: _switchMode,
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final colorVal in kNoteColorPalette)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _colorArgb = colorVal;
                                    _dirty = true;
                                  });
                                },
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: colorVal == 0
                                        ? AppTheme.groupedSurface(context)
                                        : Color(colorVal),
                                    border: Border.all(
                                      color: _colorArgb == colorVal
                                          ? theme.colorScheme.primary
                                          : AppTheme.hairlineColor(context),
                                      width:
                                          _colorArgb == colorVal ? 2.4 : 0.9,
                                    ),
                                  ),
                                  child: colorVal == 0
                                      ? Icon(
                                          Icons.block_flipped,
                                          size: 12,
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          if (_mode == _NoteEditorMode.text) ...[
                            const SizedBox(width: 6),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              avatar: const Icon(
                                Icons.check_box_outlined,
                                size: 15,
                              ),
                              label: Text(context.tr('Список', 'Checklist')),
                              onPressed: _insertCheckbox,
                            ),
                          ],
                          if (parsedSchedule.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              backgroundColor: theme.colorScheme.primary
                                  .withValues(alpha: 0.14),
                              side: BorderSide(
                                color: theme.colorScheme.primary
                                    .withValues(alpha: 0.4),
                              ),
                              avatar: Icon(
                                Icons.event_available_rounded,
                                size: 15,
                                color: theme.colorScheme.primary,
                              ),
                              label: Text(
                                context.tr(
                                  'В записи (${parsedSchedule.length})',
                                  'To planner (${parsedSchedule.length})',
                                ),
                                style: TextStyle(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onPressed: () {
                                FocusScope.of(context).unfocus();
                                showParsedSchedulePreviewSheet(
                                  context,
                                  entries: parsedSchedule,
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_mode == _NoteEditorMode.handwriting)
                      Expanded(
                        child: HandwritingPad(
                          strokes: _strokes,
                          onStrokesChanged: (next) {
                            setState(() {
                              _strokes = next;
                              _dirty = true;
                            });
                          },
                        ),
                      )
                    else
                      Expanded(
                        child: ListView(
                          physics: AppTheme.scrollPhysics,
                          children: [
                            TextField(
                              controller: _titleCtrl,
                              textCapitalization: TextCapitalization.sentences,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                              decoration: InputDecoration(
                                hintText: context.tr('Заголовок', 'Title'),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                            const SizedBox(height: 4),
                            TextField(
                              controller: _contentCtrl,
                              autofocus: widget.initialNote == null &&
                                  !widget.startWithHandwriting,
                              maxLines: null,
                              minLines: 8,
                              keyboardType: TextInputType.multiline,
                              textCapitalization: TextCapitalization.sentences,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                height: 1.45,
                              ),
                              decoration: InputDecoration(
                                hintText: context.tr(
                                  'Пишите свободно: клиентов, записи, суммы, списки...\nНапример: 15 дек 14:00 Марина',
                                  'Write freely: clients, bookings, amounts, checklists...\nExample: Dec 15 14:00 Marina',
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                            if (_strokes.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Text(
                                context.tr(
                                  'Набросок от руки (нажмите для правки)',
                                  'Handwriting sketch (tap to edit)',
                                ),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              PressScale(
                                onTap: () =>
                                    _switchMode(_NoteEditorMode.handwriting),
                                child: SizedBox(
                                  height: 160,
                                  child: NoteDrawingPreview(strokes: _strokes),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
