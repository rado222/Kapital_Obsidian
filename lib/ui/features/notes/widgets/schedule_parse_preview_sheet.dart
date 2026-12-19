import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/domain/use_cases/parse_schedule_notes_use_case.dart';
import 'package:kapital/l10n/l10n_helpers.dart';

class _SelectableScheduleEntry {
  _SelectableScheduleEntry({required this.entry});

  final ParsedScheduleEntry entry;
  bool selected = true;
}

/// Shows a confirmation sheet to add bookings parsed from the user's own note text.
Future<bool?> showParsedSchedulePreviewSheet(
  BuildContext context, {
  required List<ParsedScheduleEntry> entries,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ParsedSchedulePreviewSheet(entries: entries),
  );
}

class _ParsedSchedulePreviewSheet extends ConsumerStatefulWidget {
  const _ParsedSchedulePreviewSheet({required this.entries});

  final List<ParsedScheduleEntry> entries;

  @override
  ConsumerState<_ParsedSchedulePreviewSheet> createState() =>
      _ParsedSchedulePreviewSheetState();
}

class _ParsedSchedulePreviewSheetState
    extends ConsumerState<_ParsedSchedulePreviewSheet> {
  late List<_SelectableScheduleEntry> _entries;
  bool _importing = false;
  int _progress = 0;

  static const _monthsRu = [
    '',
    'янв',
    'фев',
    'мар',
    'апр',
    'май',
    'июн',
    'июл',
    'авг',
    'сен',
    'окт',
    'ноя',
    'дек',
  ];

  static const _monthsEn = [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    _entries = [
      for (final e in widget.entries) _SelectableScheduleEntry(entry: e),
    ];
  }

  String _formatDate(DateTime dt, bool isEn) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final m = isEn ? _monthsEn[dt.month] : _monthsRu[dt.month];
    return '${dt.day} $m, $hh:$mm';
  }

  int get _selectedCount => _entries.where((e) => e.selected).length;

  Future<void> _doImport() async {
    setState(() {
      _importing = true;
      _progress = 0;
    });
    unawaited(HapticFeedback.mediumImpact());

    final repo = ref.read(ledgerRepositoryProvider);
    final clients = ref.read(clientsProvider).value ?? [];
    final baseCurrency =
        ref.read(baseCurrencyProvider).value ?? CurrencyCatalog.rub;

    final clientMap = <String, String>{};
    for (final c in clients) {
      clientMap[c.name.toLowerCase()] = c.id;
    }

    final selected = _entries.where((e) => e.selected).toList();
    var done = 0;

    for (final item in selected) {
      final entry = item.entry;
      final key = entry.clientName.toLowerCase();
      String clientId;

      if (clientMap.containsKey(key)) {
        clientId = clientMap[key]!;
      } else {
        final color = _nameColor(entry.clientName);
        final c = await repo.upsertClient(
          name: entry.clientName,
          colorArgb: color,
          note: entry.isPersonal ? 'Личное' : null,
        );
        clientId = c.id;
        clientMap[key] = clientId;
      }

      await repo.scheduleAppointment(
        clientId: clientId,
        serviceTitle:
            entry.isPersonal ? (entry.note ?? entry.clientName) : 'Запись',
        scheduledAt: entry.scheduledAt,
        priceMinor: 0,
        currency: baseCurrency,
      );

      done++;
      if (mounted) {
        setState(() {
          _progress = done;
        });
      }
    }

    if (mounted) {
      unawaited(HapticFeedback.heavyImpact());
      final msg = context.tr(
        'Добавлено записей в планировщик: $done',
        'Added $done bookings to planner',
      );
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  int _nameColor(String name) {
    final hue = (name.codeUnits.fold(0, (a, b) => a + b) % 360).toDouble();
    final c = HSVColor.fromAHSV(1.0, hue, 0.55, 0.85).toColor();
    return c.toARGB32();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selectedCount = _selectedCount;
    final isEn = context.isEn;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      builder: (ctx, scrollCtrl) {
        return Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 4),
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colorScheme.onSurface.withAlpha(60),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr(
                              'Добавить в календарь',
                              'Add to Calendar',
                            ),
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            context.tr(
                              'Распознано из заметки · выбрано $selectedCount',
                              'Parsed from note · $selectedCount selected',
                            ),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: colorScheme.onSurface.withAlpha(140),
                                ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: _importing
                          ? null
                          : () {
                              setState(() {
                                final allSelected =
                                    _entries.every((e) => e.selected);
                                for (final e in _entries) {
                                  e.selected = !allSelected;
                                }
                              });
                            },
                      child: Text(
                        _entries.every((e) => e.selected)
                            ? context.tr('Снять все', 'Deselect all')
                            : context.tr('Выбрать все', 'Select all'),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (_importing)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Column(
                    children: [
                      LinearProgressIndicator(
                        value:
                            selectedCount > 0 ? _progress / selectedCount : 0,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr(
                          'Сохраняю $_progress из $selectedCount...',
                          'Saving $_progress of $selectedCount...',
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView.separated(
                  controller: scrollCtrl,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: _entries.length,
                  separatorBuilder: (context, i) => const SizedBox(height: 4),
                  itemBuilder: (_, i) {
                    final item = _entries[i];
                    return _EntryTile(
                      item: item,
                      formattedDate: _formatDate(item.entry.scheduledAt, isEn),
                      disabled: _importing,
                      onToggle: () =>
                          setState(() => item.selected = !item.selected),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed:
                          (_importing || selectedCount == 0) ? null : _doImport,
                      icon: _importing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.event_available_rounded),
                      label: Text(
                        _importing
                            ? context.tr('Сохраняю...', 'Saving...')
                            : context.tr(
                                'Добавить в календарь ($selectedCount)',
                                'Add to Calendar ($selectedCount)',
                              ),
                      ),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.item,
    required this.formattedDate,
    required this.disabled,
    required this.onToggle,
  });

  final _SelectableScheduleEntry item;
  final String formattedDate;
  final bool disabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final entry = item.entry;
    final isPersonal = entry.isPersonal;

    return GestureDetector(
      onTap: disabled ? null : onToggle,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: item.selected ? 1.0 : 0.45,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: item.selected
                ? (isPersonal
                    ? colorScheme.errorContainer.withAlpha(60)
                    : colorScheme.primaryContainer.withAlpha(60))
                : colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: item.selected
                  ? (isPersonal ? colorScheme.error : colorScheme.primary)
                      .withAlpha(80)
                  : Colors.transparent,
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              Icon(
                item.selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: item.selected
                    ? (isPersonal ? colorScheme.error : colorScheme.primary)
                    : colorScheme.onSurface.withAlpha(80),
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            entry.clientName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (isPersonal) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              context.tr('Личное', 'Personal'),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: colorScheme.onErrorContainer),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      formattedDate,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface.withAlpha(140),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              Icon(
                isPersonal
                    ? Icons.personal_injury_outlined
                    : Icons.calendar_month_outlined,
                size: 18,
                color: colorScheme.onSurface.withAlpha(80),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
