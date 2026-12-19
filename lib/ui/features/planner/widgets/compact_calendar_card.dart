import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/daily_task.dart';
import 'package:kapital/domain/models/work_schedule.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/tactile.dart';

class CompactCalendarCard extends StatelessWidget {
  const CompactCalendarCard({
    super.key,
    required this.selectedDate,
    required this.weekOnly,
    required this.schedule,
    required this.appointments,
    required this.tasks,
    required this.onToggleWeekMode,
    required this.onSelectDate,
  });

  final DateTime selectedDate;
  final bool weekOnly;
  final WorkScheduleConfig schedule;
  final List<ClientAppointment> appointments;
  final List<DailyTask> tasks;
  final VoidCallback onToggleWeekMode;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final firstOfMonth = DateTime(selectedDate.year, selectedDate.month, 1);
    final daysInMonth =
        DateTime(selectedDate.year, selectedDate.month + 1, 0).day;
    final leadingEmpty = firstOfMonth.weekday - 1;

    final apptDays = <int>{
      for (final a in appointments)
        if (a.status != AppointmentStatus.cancelled) a.scheduledAt.day,
    };
    final taskDays = <int>{
      for (final t in tasks) t.scheduledAt.day,
    };

    final now = DateTime.now();
    final weekdays = context.isEn
        ? const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su']
        : const ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

    final weekStart = selectedDate.subtract(
      Duration(days: selectedDate.weekday - 1),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  onPressed: () => onSelectDate(
                    weekOnly
                        ? selectedDate.subtract(const Duration(days: 7))
                        : DateTime(
                            selectedDate.year,
                            selectedDate.month - 1,
                            1,
                          ),
                  ),
                  icon: const Icon(Icons.chevron_left_rounded, size: 20),
                ),
                Expanded(
                  child: Text(
                    DateFormat.yMMMM(context.dateLocale)
                        .format(selectedDate)
                        .toUpperCase(),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  onPressed: () => onSelectDate(
                    weekOnly
                        ? selectedDate.add(const Duration(days: 7))
                        : DateTime(
                            selectedDate.year,
                            selectedDate.month + 1,
                            1,
                          ),
                  ),
                  icon: const Icon(Icons.chevron_right_rounded, size: 20),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                  ),
                  onPressed: onToggleWeekMode,
                  child: Text(
                    weekOnly
                        ? context.tr('Месяц', 'Month')
                        : context.tr('Неделя', 'Week'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                for (final wd in weekdays)
                  Expanded(
                    child: Center(
                      child: Text(
                        wd,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            if (weekOnly)
              Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final cellDate = DateTime(
                            weekStart.year,
                            weekStart.month,
                            weekStart.day + i,
                          );
                          return _CalendarDayCell(
                            date: cellDate,
                            selectedDate: selectedDate,
                            now: now,
                            shiftKind: schedule.classify(cellDate),
                            hasAppt: cellDate.month == selectedDate.month &&
                                apptDays.contains(cellDate.day),
                            hasTask: cellDate.month == selectedDate.month &&
                                taskDays.contains(cellDate.day),
                            onTap: onSelectDate,
                          );
                        },
                      ),
                    ),
                ],
              )
            else
              GridView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: leadingEmpty + daysInMonth,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                  childAspectRatio: 1.54,
                ),
                itemBuilder: (context, index) {
                  if (index < leadingEmpty) {
                    return const SizedBox.shrink();
                  }
                  final dayNum = index - leadingEmpty + 1;
                  final cellDate = DateTime(
                    selectedDate.year,
                    selectedDate.month,
                    dayNum,
                  );
                  return _CalendarDayCell(
                    date: cellDate,
                    selectedDate: selectedDate,
                    now: now,
                    shiftKind: schedule.classify(cellDate),
                    hasAppt: apptDays.contains(dayNum),
                    hasTask: taskDays.contains(dayNum),
                    onTap: onSelectDate,
                  );
                },
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: [
                if (schedule.enabled) ...[
                  _MiniLegend(
                    color: theme.colorScheme.primaryContainer,
                    borderColor:
                        theme.colorScheme.primary.withValues(alpha: 0.45),
                    label:
                        '${context.tr('Смена', 'Shift')} (${schedule.workDays}/${schedule.offDays})',
                  ),
                  _MiniLegend(
                    color: theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.5),
                    label: context.tr('Выходной', 'Off'),
                  ),
                ],
                _MiniLegend(
                  color: AppTheme.incomeColor(context),
                  isDot: true,
                  label: context.tr('Запись', 'Booking'),
                ),
                _MiniLegend(
                  color: Colors.amber.shade700,
                  isDot: true,
                  label: context.tr('Дело', 'Task'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniLegend extends StatelessWidget {
  const _MiniLegend({
    required this.color,
    required this.label,
    this.borderColor,
    this.isDot = false,
  });

  final Color color;
  final String label;
  final Color? borderColor;
  final bool isDot;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: isDot ? 6 : 10,
          height: isDot ? 6 : 10,
          decoration: BoxDecoration(
            color: color,
            shape: isDot ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: isDot ? null : BorderRadius.circular(3),
            border: borderColor != null ? Border.all(color: borderColor!) : null,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 10,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.date,
    required this.selectedDate,
    required this.now,
    required this.shiftKind,
    required this.hasAppt,
    required this.hasTask,
    required this.onTap,
  });

  final DateTime date;
  final DateTime selectedDate;
  final DateTime now;
  final WorkDayKind shiftKind;
  final bool hasAppt;
  final bool hasTask;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSelected = date.year == selectedDate.year &&
        date.month == selectedDate.month &&
        date.day == selectedDate.day;
    final isToday =
        now.year == date.year && now.month == date.month && now.day == date.day;

    Color? bgColor;
    BoxBorder? border;

    if (isSelected) {
      bgColor = theme.colorScheme.primary;
    } else if (shiftKind == WorkDayKind.work) {
      bgColor = theme.colorScheme.primaryContainer.withValues(alpha: 0.42);
      border = Border.all(
        color: theme.colorScheme.primary.withValues(alpha: 0.3),
        width: 0.8,
      );
    } else if (shiftKind == WorkDayKind.off) {
      bgColor = theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35);
    } else if (isToday) {
      bgColor = theme.colorScheme.primaryContainer.withValues(alpha: 0.55);
    }

    if (!isSelected && isToday) {
      border = Border.all(color: theme.colorScheme.primary, width: 1.4);
    }

    return PressScale(
      scaleDown: 0.92,
      onTap: () => onTap(date),
      child: Container(
        height: 32,
        decoration: BoxDecoration(
          color: bgColor,
          border: border,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight:
                    isSelected || isToday || shiftKind == WorkDayKind.work
                        ? FontWeight.w800
                        : FontWeight.w500,
                color: isSelected
                    ? theme.colorScheme.onPrimary
                    : (shiftKind == WorkDayKind.off
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.onSurface),
                fontFeatures: AppTheme.tabularFigures,
              ),
            ),
            if (hasAppt || hasTask)
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (hasAppt)
                      Container(
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white
                              : AppTheme.incomeColor(context),
                          shape: BoxShape.circle,
                        ),
                      ),
                    if (hasTask)
                      Container(
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white70
                              : Colors.amber.shade700,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
