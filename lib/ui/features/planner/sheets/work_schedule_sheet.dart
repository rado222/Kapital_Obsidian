import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/domain/models/work_schedule.dart';
import 'package:kapital/l10n/l10n_helpers.dart';

Future<void> showWorkScheduleSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _WorkScheduleSheet(),
  );
}

class _WorkScheduleSheet extends ConsumerStatefulWidget {
  const _WorkScheduleSheet();

  @override
  ConsumerState<_WorkScheduleSheet> createState() => _WorkScheduleSheetState();
}

class _WorkScheduleSheetState extends ConsumerState<_WorkScheduleSheet> {
  static const _presets = <(String, int, int)>[
    ('5/2', 5, 2),
    ('2/2', 2, 2),
    ('3/1', 3, 1),
    ('3/3', 3, 3),
    ('4/2', 4, 2),
    ('1/3', 1, 3),
  ];

  late bool _enabled;
  late int _workDays;
  late int _offDays;
  late DateTime _anchorDate;

  @override
  void initState() {
    super.initState();
    final current =
        ref.read(workScheduleProvider).value ?? WorkScheduleConfig.disabled();
    _enabled = current.enabled;
    _workDays = current.workDays;
    _offDays = current.offDays;
    _anchorDate = current.anchorDate;
  }

  WorkScheduleConfig get _previewConfig => WorkScheduleConfig(
        enabled: _enabled,
        workDays: _workDays,
        offDays: _offDays,
        anchorDate: _anchorDate,
        presetName: '$_workDays/$_offDays',
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cfg = _previewConfig;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        2,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.tr('Рабочий график смен', 'Work Shift Schedule'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Switch(
                  value: _enabled,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setState(() => _enabled = v);
                  },
                ),
              ],
            ),
            Text(
              context.tr(
                'Отмечайте рабочие дни и выходные в календаре под ваш график.',
                'Highlight workdays and days off on your calendar.',
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presets.map((p) {
                final selected =
                    _enabled && _workDays == p.$2 && _offDays == p.$3;
                return ChoiceChip(
                  selected: selected,
                  label: Text('${context.tr('График', 'Shift')} ${p.$1}'),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _enabled = true;
                      _workDays = p.$2;
                      _offDays = p.$3;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _StepperBox(
                    label: context.tr('Рабочих дней', 'Work days'),
                    value: _workDays,
                    min: 1,
                    max: 14,
                    onChanged: (v) => setState(() {
                      _enabled = true;
                      _workDays = v;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StepperBox(
                    label: context.tr('Выходных дней', 'Off days'),
                    value: _offDays,
                    min: 0,
                    max: 14,
                    onChanged: (v) => setState(() {
                      _enabled = true;
                      _offDays = v;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _anchorDate,
                  firstDate: DateTime(2023),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) {
                  setState(() {
                    _enabled = true;
                    _anchorDate = picked;
                  });
                }
              },
              icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
              label: Text(
                '${context.tr('Первый рабочий день цикла', 'First cycle workday')}: ${DateFormat('dd.MM.yyyy').format(_anchorDate)}',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              context.tr(
                'Предпросмотр ближайших 10 дней:',
                'Next 10 days preview:',
              ),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (var i = 0; i < 10; i++)
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final day = DateTime(
                          _anchorDate.year,
                          _anchorDate.month,
                          _anchorDate.day + i,
                        );
                        final kind = cfg.classify(day);
                        final isWork = kind == WorkDayKind.work;
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: !_enabled
                                ? theme.colorScheme.surfaceContainerHigh
                                : (isWork
                                    ? theme.colorScheme.primaryContainer
                                    : theme.colorScheme.surfaceContainerLow),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isWork && _enabled
                                  ? theme.colorScheme.primary
                                      .withValues(alpha: 0.4)
                                  : theme.colorScheme.outlineVariant
                                      .withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${day.day}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                              Text(
                                !_enabled
                                    ? '—'
                                    : (isWork
                                        ? context.tr('Р', 'W')
                                        : context.tr('В', 'O')),
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: !_enabled
                                      ? theme.colorScheme.onSurfaceVariant
                                      : (isWork
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.onSurfaceVariant),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () async {
                unawaited(HapticFeedback.lightImpact());
                await ref
                    .read(ledgerRepositoryProvider)
                    .saveWorkSchedule(_previewConfig);
                if (context.mounted) Navigator.of(context).pop();
              },
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(context.tr('Применить график', 'Apply Schedule')),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperBox extends StatelessWidget {
  const _StepperBox({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: value > min ? () => onChanged(value - 1) : null,
                icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
              ),
              Text(
                '$value',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: value < max ? () => onChanged(value + 1) : null,
                icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
