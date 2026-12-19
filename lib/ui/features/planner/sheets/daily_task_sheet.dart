import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/apple_time_picker.dart';

Future<void> showDailyTaskSheet(
  BuildContext context, {
  DateTime? initialDate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _DailyTaskSheet(initialDate: initialDate),
  );
}

class _DailyTaskSheet extends ConsumerStatefulWidget {
  const _DailyTaskSheet({this.initialDate});
  final DateTime? initialDate;

  @override
  ConsumerState<_DailyTaskSheet> createState() => _DailyTaskSheetState();
}

class _DailyTaskSheetState extends ConsumerState<_DailyTaskSheet> {
  final _titleCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  late DateTime _date;
  TimeOfDay _time = const TimeOfDay(hour: 10, minute: 0);
  int _priority = 0;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final d = widget.initialDate ?? DateTime.now();
    _date = DateTime(d.year, d.month, d.day);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
            Text(
              context.tr('Дело в распорядок дня', 'Add Daily Task'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: context.tr('Что нужно сделать', 'What needs doing'),
                prefixIcon: const Icon(Icons.task_alt_rounded, size: 18),
              ),
            ),
            const SizedBox(height: 10),
            AppleDateTimeSelector(
              date: _date,
              time: _time,
              onDateChanged: (d) => setState(() => _date = d),
              onTimeChanged: (t) => setState(() => _time = t),
            ),
            const SizedBox(height: 10),
            AppleSlidingToggle<int>(
              compact: true,
              segments: [
                (value: 0, label: context.tr('Обычное', 'Normal'), icon: null),
                (value: 1, label: context.tr('Важное', 'Important'), icon: null),
                (value: 2, label: context.tr('Фокус дня', 'Focus'), icon: null),
              ],
              selected: _priority,
              onChanged: (p) => setState(() => _priority = p),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              decoration: InputDecoration(
                labelText: context.tr(
                  'Заметка (необязательно)',
                  'Note (optional)',
                ),
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () async {
                final title = _titleCtrl.text.trim();
                if (title.isEmpty) {
                  setState(
                    () => _errorText = context.tr(
                      'Введите название задачи.',
                      'Enter task title.',
                    ),
                  );
                  return;
                }
                unawaited(HapticFeedback.lightImpact());
                final scheduled = DateTime(
                  _date.year,
                  _date.month,
                  _date.day,
                  _time.hour,
                  _time.minute,
                );
                await ref.read(ledgerRepositoryProvider).createDailyTask(
                      title: title,
                      scheduledAt: scheduled,
                      priority: _priority,
                      note: _noteCtrl.text,
                    );
                if (context.mounted) Navigator.of(context).pop();
              },
              icon: const Icon(Icons.add_task_rounded, size: 18),
              label: Text(
                context.tr('Добавить в распорядок', 'Add to Schedule'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
