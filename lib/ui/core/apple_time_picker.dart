import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/tactile.dart';

/// Human-friendly relative and localized date/time labels across the app.
abstract final class FriendlyTime {
  static String formatTime(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String formatTimeOfDayHint(BuildContext context, TimeOfDay time) {
    final h = time.hour;
    if (h < 6) return context.tr('ночь', 'night');
    if (h < 12) return context.tr('утро', 'morning');
    if (h < 18) return context.tr('день', 'day');
    return context.tr('вечер', 'evening');
  }

  static String formatDay(
    BuildContext context,
    DateTime date, {
    bool includeShortDateForRelative = false,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;
    final shortDate = DateFormat('d MMM', context.dateLocale).format(target);

    if (diff == 0) {
      return includeShortDateForRelative
          ? '${context.tr('Сегодня', 'Today')}, $shortDate'
          : context.tr('Сегодня', 'Today');
    }
    if (diff == 1) {
      return includeShortDateForRelative
          ? '${context.tr('Завтра', 'Tomorrow')}, $shortDate'
          : context.tr('Завтра', 'Tomorrow');
    }
    if (diff == -1) {
      return includeShortDateForRelative
          ? '${context.tr('Вчера', 'Yesterday')}, $shortDate'
          : context.tr('Вчера', 'Yesterday');
    }
    if (target.year != now.year) {
      return DateFormat('d MMM yyyy', context.dateLocale).format(target);
    }
    return shortDate;
  }

  static String formatDateTime(BuildContext context, DateTime dateTime) {
    final dayLabel = formatDay(context, dateTime);
    final timeLabel = DateFormat('HH:mm').format(dateTime);
    return '$dayLabel, $timeLabel';
  }

  static String formatVisitAgo(BuildContext context, DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return context.tr('сегодня', 'today');
    if (diff == 1) return context.tr('вчера', 'yesterday');
    if (diff > 1 && diff <= 14) {
      return context.tr('$diff дн. назад', '${diff}d ago');
    }
    return DateFormat('d MMM', context.dateLocale).format(target);
  }
}

/// Opens an Apple-style scrollable time wheel modal sheet with 1-tap slot presets.
Future<TimeOfDay?> showAppleTimeWheelSheet(
  BuildContext context, {
  required TimeOfDay initialTime,
  int minuteInterval = 5,
  List<TimeOfDay> quickSlots = const [
    TimeOfDay(hour: 9, minute: 0),
    TimeOfDay(hour: 11, minute: 0),
    TimeOfDay(hour: 13, minute: 0),
    TimeOfDay(hour: 15, minute: 0),
    TimeOfDay(hour: 17, minute: 0),
    TimeOfDay(hour: 19, minute: 0),
  ],
}) async {
  final step = minuteInterval < 1 ? 1 : minuteInterval;
  final snappedMinute = (initialTime.minute ~/ step) * step;
  var selected = TimeOfDay(hour: initialTime.hour, minute: snappedMinute);

  return showModalBottomSheet<TimeOfDay>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetCtx) {
      final theme = Theme.of(sheetCtx);
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final now = DateTime.now();
          final wheelDateTime = DateTime(
            now.year,
            now.month,
            now.day,
            selected.hour,
            selected.minute,
          );
          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ctx.tr('Выберите время', 'Select Time'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${FriendlyTime.formatTime(selected)} • ${FriendlyTime.formatTimeOfDayHint(ctx, selected)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(sheetCtx).pop(selected);
                      },
                      child: Text(ctx.tr('Готово', 'Done')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final slot in quickSlots)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            selected: selected.hour == slot.hour &&
                                selected.minute == slot.minute,
                            label: Text(
                              FriendlyTime.formatTime(slot),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontFeatures: AppTheme.tabularFigures,
                              ),
                            ),
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              Navigator.of(sheetCtx).pop(slot);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 180,
                  child: CupertinoTheme(
                    data: CupertinoThemeData(
                      brightness: theme.brightness,
                      textTheme: CupertinoTextThemeData(
                        dateTimePickerTextStyle: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                    child: CupertinoDatePicker(
                      key: ValueKey('${selected.hour}_${selected.minute}'),
                      mode: CupertinoDatePickerMode.time,
                      use24hFormat: true,
                      minuteInterval: step,
                      initialDateTime: wheelDateTime,
                      onDateTimeChanged: (dt) {
                        setSheetState(() {
                          selected = TimeOfDay(hour: dt.hour, minute: dt.minute);
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// Compact Apple-style date & time control with quick presets and scroll wheel.
class AppleDateTimeSelector extends StatelessWidget {
  const AppleDateTimeSelector({
    required this.date,
    required this.time,
    required this.onDateChanged,
    required this.onTimeChanged,
    this.futurePresets = true,
    this.showQuickTimeSlots = true,
    this.minuteInterval = 5,
    super.key,
  });

  final DateTime date;
  final TimeOfDay time;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<TimeOfDay> onTimeChanged;
  final bool futurePresets;
  final bool showQuickTimeSlots;
  final int minuteInterval;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDay = DateTime(date.year, date.month, date.day);

    final dayChips = futurePresets
        ? <(String, DateTime)>[
            (context.tr('Сегодня', 'Today'), today),
            (
              context.tr('Завтра', 'Tomorrow'),
              today.add(const Duration(days: 1)),
            ),
            (
              context.tr('+2 дня', '+2 days'),
              today.add(const Duration(days: 2)),
            ),
            (
              context.tr('+1 нед.', '+1 wk'),
              today.add(const Duration(days: 7)),
            ),
          ]
        : <(String, DateTime)>[
            (context.tr('Сегодня', 'Today'), today),
            (
              context.tr('Вчера', 'Yesterday'),
              today.subtract(const Duration(days: 1)),
            ),
            (
              context.tr('-2 дня', '-2 days'),
              today.subtract(const Duration(days: 2)),
            ),
          ];

    const quickTimes = <TimeOfDay>[
      TimeOfDay(hour: 9, minute: 0),
      TimeOfDay(hour: 11, minute: 0),
      TimeOfDay(hour: 13, minute: 0),
      TimeOfDay(hour: 15, minute: 0),
      TimeOfDay(hour: 17, minute: 0),
      TimeOfDay(hour: 19, minute: 0),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: PressScale(
                onTap: () async {
                  unawaited(HapticFeedback.selectionClick());
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDay,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 730)),
                  );
                  if (picked != null) onDateChanged(picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryGroupedSurface(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.hairlineColor(context),
                      width: 0.7,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_rounded,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          FriendlyTime.formatDay(
                            context,
                            selectedDay,
                            includeShortDateForRelative: true,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PressScale(
                onTap: () async {
                  unawaited(HapticFeedback.selectionClick());
                  final picked = await showAppleTimeWheelSheet(
                    context,
                    initialTime: time,
                    minuteInterval: minuteInterval,
                  );
                  if (picked != null) onTimeChanged(picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryGroupedSurface(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.hairlineColor(context),
                      width: 0.7,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${FriendlyTime.formatTime(time)} • ${FriendlyTime.formatTimeOfDayHint(context, time)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: AppTheme.tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final chip in dayChips)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    selected: selectedDay == chip.$2,
                    label: Text(chip.$1),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      onDateChanged(chip.$2);
                    },
                  ),
                ),
            ],
          ),
        ),
        if (showQuickTimeSlots) ...[
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final slot in quickTimes)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      selected:
                          time.hour == slot.hour && time.minute == slot.minute,
                      label: Text(
                        FriendlyTime.formatTime(slot),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        onTimeChanged(slot);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
