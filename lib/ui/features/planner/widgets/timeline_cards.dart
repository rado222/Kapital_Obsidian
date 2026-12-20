import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/daily_task.dart';
import 'package:kapital/domain/models/work_schedule.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/client_contact_actions.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';
import 'package:kapital/ui/features/planner/planner_modals.dart';

class PlannerTimelineItem {
  const PlannerTimelineItem({
    required this.time,
    this.appointment,
    this.task,
  });

  final DateTime time;
  final ClientAppointment? appointment;
  final DailyTask? task;
}

class UpcomingDateHeader extends StatelessWidget {
  const UpcomingDateHeader({
    super.key,
    required this.date,
    required this.shiftKind,
    required this.count,
  });

  final DateTime date;
  final WorkDayKind shiftKind;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);

    final String dayPrefix;
    if (date == today) {
      dayPrefix = context.tr('Сегодня', 'Today');
    } else if (date == tomorrow) {
      dayPrefix = context.tr('Завтра', 'Tomorrow');
    } else {
      dayPrefix = DateFormat('EEE', context.dateLocale).format(date);
    }

    final formattedDate = DateFormat('d MMM', context.dateLocale).format(date);
    final capPrefix =
        dayPrefix.isEmpty ? '' : dayPrefix[0].toUpperCase() + dayPrefix.substring(1);

    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: date == today
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$capPrefix • $formattedDate',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: date == today
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              if (shiftKind != WorkDayKind.unconfigured) ...[
                const SizedBox(width: 6),
                Text(
                  shiftKind == WorkDayKind.work
                      ? context.tr('Смена', 'Work')
                      : context.tr('Вых', 'Off'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: shiftKind == WorkDayKind.work
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${context.tr('Записей', 'Bookings')}: $count',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontFeatures: AppTheme.tabularFigures,
          ),
        ),
      ],
    );
  }
}

class AppointmentTimelineCard extends ConsumerWidget {
  const AppointmentTimelineCard({
    super.key,
    required this.appointment,
    required this.client,
  });

  final ClientAppointment appointment;
  final Client? client;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final privacyHidden = ref.watch(privacyModeProvider);
    final isPaid = appointment.status == AppointmentStatus.completed;
    final clientName = client?.name ?? context.tr('Клиент', 'Client');
    final accent =
        client != null ? Color(client!.colorArgb) : theme.colorScheme.primary;
    final formattedPrice = formatMaskedAmount(
      appointment.price,
      hidden: privacyHidden,
    );

    return Dismissible(
      key: ValueKey('appt_${appointment.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: theme.colorScheme.onErrorContainer,
        ),
      ),
      onDismissed: (_) => ref
          .read(ledgerRepositoryProvider)
          .deleteAppointment(appointment.id),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  DateFormat('HH:mm').format(appointment.scheduledAt),
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: accent,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      clientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${appointment.serviceTitle} • $formattedPrice',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              ClientQuickContactButton(contactText: client?.phone),
              IconButton(
                tooltip: context.tr('Повторить запись', 'Repeat booking'),
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  showScheduleAppointmentSheet(
                    context,
                    preselectedClient: client,
                    initialDate: appointment.scheduledAt.add(
                      const Duration(days: 7),
                    ),
                    initialTime: TimeOfDay.fromDateTime(appointment.scheduledAt),
                    initialServiceTitle: appointment.serviceTitle,
                    initialPriceMinor: appointment.priceMinor,
                    initialCurrency: appointment.currency,
                    isRepeat: true,
                  );
                },
                icon: const Icon(Icons.repeat_rounded, size: 18),
              ),
              if (isPaid)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.incomeColor(context).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: AppTheme.incomeColor(context),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        context.tr('Оплачено', 'Paid'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppTheme.incomeColor(context),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                )
              else
                FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    showCompleteAppointmentPaymentDialog(
                      context,
                      appointment: appointment,
                      clientName: clientName,
                    );
                  },
                  child: Text(context.tr('Оплатил', 'Paid')),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class DailyTaskTimelineCard extends ConsumerWidget {
  const DailyTaskTimelineCard({
    super.key,
    required this.task,
  });

  final DailyTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final priorityLabel = switch (task.priority) {
      2 => context.tr('Фокус дня', 'Focus'),
      1 => context.tr('Важно', 'Important'),
      _ => null,
    };

    return Dismissible(
      key: ValueKey('task_${task.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: theme.colorScheme.onErrorContainer,
        ),
      ),
      onDismissed: (_) =>
          ref.read(ledgerRepositoryProvider).deleteDailyTask(task.id),
      child: Card(
        child: CheckboxListTile(
          value: task.isCompleted,
          onChanged: (v) {
            HapticFeedback.selectionClick();
            ref
                .read(ledgerRepositoryProvider)
                .toggleDailyTask(task.id, isCompleted: v ?? false);
          },
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          title: Text(
            task.title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              decoration:
                  task.isCompleted ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Text(
            [
              DateFormat('HH:mm').format(task.scheduledAt),
              ?priorityLabel,
              if (task.note != null && task.note!.isNotEmpty) task.note!,
            ].join(' • '),
          ),
        ),
      ),
    );
  }
}
