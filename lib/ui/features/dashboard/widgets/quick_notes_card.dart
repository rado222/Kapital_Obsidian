import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/domain/models/quick_note.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:kapital/ui/features/notes/note_editor_screen.dart';

/// Quick-entry Notes card on Overview allowing immediate typing or handwriting in 1 tap.
class QuickNotesOverviewCard extends StatelessWidget {
  const QuickNotesOverviewCard({
    required this.notes,
    super.key,
  });

  final List<QuickNote> notes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topNote = notes.firstOrNull;
    final topPreview = topNote == null
        ? context.tr(
            'Быстрые записи текстом или от руки',
            'Quick typed or handwritten notes',
          )
        : (topNote.title.trim().isNotEmpty
            ? topNote.title.trim()
            : (topNote.firstContentLine.isNotEmpty
                ? topNote.firstContentLine
                : context.tr('Рукописная заметка', 'Handwritten note')));

    return PressScale(
      onTap: () => context.push('/notes'),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const SquircleBadge(
                    size: 34,
                    radius: 10,
                    color: Color(0xFFD97706),
                    child: Icon(
                      Icons.sticky_note_2_rounded,
                      size: 18,
                      color: Color(0xFFD97706),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              context.tr('Заметки', 'Notes'),
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (notes.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  '${notes.length}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          topPreview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            AppTheme.secondaryGroupedSurface(context),
                        foregroundColor: theme.colorScheme.onSurface,
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        showNoteEditor(context);
                      },
                      icon: const Icon(Icons.edit_note_rounded, size: 16),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          context.tr('Записать текстом', 'Type note'),
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        showNoteEditor(context, startWithHandwriting: true);
                      },
                      icon: const Icon(Icons.draw_rounded, size: 15),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          context.tr('От руки', 'Handwrite'),
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
