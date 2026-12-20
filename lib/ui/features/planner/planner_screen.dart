import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/core/money/currency.dart';
import 'package:kapital/core/money/money.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/daily_task.dart';
import 'package:kapital/domain/models/work_schedule.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:kapital/ui/core/apple_surfaces.dart';
import 'package:kapital/ui/core/tactile.dart';
import 'package:kapital/ui/features/dashboard/widgets/dashboard_cards.dart';
import 'package:kapital/ui/features/planner/planner_modals.dart';
import 'package:kapital/ui/features/planner/sheets/free_slots_sheet.dart';
import 'package:kapital/ui/features/planner/widgets/compact_calendar_card.dart';
import 'package:kapital/ui/features/planner/widgets/timeline_cards.dart';

class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  bool _weekMode = false;
  bool _showAllUpcoming = true;

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedPlannerDateProvider);
    final schedule =
        ref.watch(workScheduleProvider).value ?? WorkScheduleConfig.disabled();
    final dayAppointments = ref.watch(plannerDayAppointmentsProvider).value ??
        const <ClientAppointment>[];
    final dayTasks =
        ref.watch(plannerDayTasksProvider).value ?? const <DailyTask>[];
    final monthAppointments =
        ref.watch(plannerMonthAppointmentsProvider).value ??
            const <ClientAppointment>[];
    final monthTasks =
        ref.watch(plannerMonthTasksProvider).value ?? const <DailyTask>[];
    final allUpcoming = ref.watch(upcomingAppointmentsProvider);
    final clients = ref.watch(clientsProvider).value ?? const <Client>[];
    final baseCurrency =
        ref.watch(baseCurrencyProvider).value ?? CurrencyCatalog.rub;
    final rateTable = ref.watch(exchangeRateTableProvider);
    final privacyHidden = ref.watch(privacyModeProvider);
    final theme = Theme.of(context);

    final clientsMap = {for (final c in clients) c.id: c};

    var dayExpectedRevenue = Money.zero(baseCurrency);
    for (final appt in dayAppointments) {
      if (appt.status != AppointmentStatus.cancelled) {
        dayExpectedRevenue += rateTable.convert(appt.price, baseCurrency);
      }
    }

    final completedTasks = dayTasks.where((t) => t.isCompleted).length;

    final dayTimelineEntries = <PlannerTimelineItem>[
      for (final a in dayAppointments)
        PlannerTimelineItem(time: a.scheduledAt, appointment: a),
      for (final t in dayTasks)
        PlannerTimelineItem(time: t.scheduledAt, task: t),
    ]..sort((a, b) => a.time.compareTo(b.time));

    final groupedUpcoming = <DateTime, List<ClientAppointment>>{};
    for (final appt in allUpcoming) {
      final key = DateTime(
        appt.scheduledAt.year,
        appt.scheduledAt.month,
        appt.scheduledAt.day,
      );
      (groupedUpcoming[key] ??= []).add(appt);
    }
    final upcomingDays = groupedUpcoming.keys.toList()..sort();

    final dayShiftKind = schedule.classify(selectedDate);
    final shiftBadgeText = switch (dayShiftKind) {
      WorkDayKind.work => context.tr(
          'Рабочий день (${schedule.workDays}/${schedule.offDays})',
          'Work day (${schedule.workDays}/${schedule.offDays})',
        ),
      WorkDayKind.off => context.tr(
          'Выходной (${schedule.workDays}/${schedule.offDays})',
          'Day off (${schedule.workDays}/${schedule.offDays})',
        ),
      WorkDayKind.unconfigured => null,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('Календарь', 'Calendar'),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              HapticFeedback.selectionClick();
              showWorkScheduleSheet(context);
            },
            icon: const Icon(Icons.tune_rounded, size: 16),
            label: Text(
              schedule.enabled
                  ? context.tr(
                      'График ${schedule.workDays}/${schedule.offDays}',
                      'Shift ${schedule.workDays}/${schedule.offDays}',
                    )
                  : context.tr('График', 'Shift'),
            ),
          ),
          TextButton(
            onPressed: () {
              HapticFeedback.selectionClick();
              ref
                  .read(selectedPlannerDateProvider.notifier)
                  .selectDay(DateTime.now());
            },
            child: Text(context.tr('Сегодня', 'Today')),
          ),
          SettingsActionButton(onTap: () => context.push('/settings')),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1020),
          child: ListView(
            physics: AppTheme.scrollPhysics,
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 104),
            children: [
              CompactCalendarCard(
                selectedDate: selectedDate,
                weekOnly: _weekMode,
                schedule: schedule,
                appointments: monthAppointments,
                tasks: monthTasks,
                onToggleWeekMode: () {
                  HapticFeedback.selectionClick();
                  setState(() => _weekMode = !_weekMode);
                },
                onSelectDate: (d) {
                  HapticFeedback.selectionClick();
                  ref.read(selectedPlannerDateProvider.notifier).selectDay(d);
                  setState(() => _showAllUpcoming = false);
                },
              ),
              const SizedBox(height: 8),
              _DayActionsBanner(
                selectedDate: selectedDate,
                shiftBadgeText: shiftBadgeText,
                isWorkDay: dayShiftKind == WorkDayKind.work,
                dayExpectedRevenue: dayExpectedRevenue,
                privacyHidden: privacyHidden,
                completedTasks: completedTasks,
                totalTasks: dayTasks.length,
              ),
              const SizedBox(height: 8),
              AppleSlidingToggle<bool>(
                compact: true,
                selected: _showAllUpcoming,
                segments: [
                  (
                    value: true,
                    label: context.tr(
                      'Ближайшие (${allUpcoming.length})',
                      'Upcoming (${allUpcoming.length})',
                    ),
                    icon: Icons.view_agenda_outlined,
                  ),
                  (
                    value: false,
                    label:
                        '${context.tr('На', 'On')} ${DateFormat('d MMM', context.dateLocale).format(selectedDate)}',
                    icon: Icons.today_rounded,
                  ),
                ],
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => _showAllUpcoming = v);
                },
              ),
              const SizedBox(height: 12),
              if (_showAllUpcoming) ...[
                if (dayTasks.isNotEmpty) ...[
                  Text(
                    '${context.tr('Задачи на', 'Tasks for')} ${DateFormat('d MMMM', context.dateLocale).format(selectedDate)}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final task in dayTasks)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: DailyTaskTimelineCard(task: task),
                    ),
                  const SizedBox(height: 4),
                ],
                if (upcomingDays.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.event_available_rounded,
                            size: 26,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              context.tr(
                                'Предстоящих записей клиентов пока нет — нажмите «Записать клиента».',
                                'No upcoming bookings yet — tap Book Client.',
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final dayKey in upcomingDays) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 6),
                      child: UpcomingDateHeader(
                        date: dayKey,
                        shiftKind: schedule.classify(dayKey),
                        count: groupedUpcoming[dayKey]!.length,
                      ),
                    ),
                    for (final appt in groupedUpcoming[dayKey]!)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: AppointmentTimelineCard(
                          appointment: appt,
                          client: clientsMap[appt.clientId],
                        ),
                      ),
                  ],
              ] else ...[
                if (dayTimelineEntries.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.wb_sunny_outlined,
                            size: 26,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              context.tr(
                                'На выбранный день записей и задач пока нет.',
                                'No appointments or tasks on this day.',
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (allUpcoming.isNotEmpty)
                            TextButton(
                              onPressed: () =>
                                  setState(() => _showAllUpcoming = true),
                              child: Text(
                                '${context.tr('Все', 'All')} (${allUpcoming.length})',
                              ),
                            ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final item in dayTimelineEntries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: item.appointment != null
                          ? AppointmentTimelineCard(
                              appointment: item.appointment!,
                              client: clientsMap[item.appointment!.clientId],
                            )
                          : DailyTaskTimelineCard(task: item.task!),
                    ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DayActionsBanner extends StatelessWidget {
  const _DayActionsBanner({
    required this.selectedDate,
    required this.shiftBadgeText,
    required this.isWorkDay,
    required this.dayExpectedRevenue,
    required this.privacyHidden,
    required this.completedTasks,
    required this.totalTasks,
  });

  final DateTime selectedDate;
  final String? shiftBadgeText;
  final bool isWorkDay;
  final Money dayExpectedRevenue;
  final bool privacyHidden;
  final int completedTasks;
  final int totalTasks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primary.withValues(alpha: 0.07),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('EEEE, d MMMM', context.dateLocale)
                            .format(selectedDate)
                            .toUpperCase(),
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                      if (shiftBadgeText != null)
                        Text(
                          shiftBadgeText!,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isWorkDay
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                if (!dayExpectedRevenue.isZero)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color:
                          AppTheme.incomeColor(context).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      formatMaskedAmount(
                        dayExpectedRevenue,
                        hidden: privacyHidden,
                        showPlusSign: true,
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppTheme.incomeColor(context),
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                if (totalTasks > 0) ...[
                  const SizedBox(width: 6),
                  Text(
                    '${context.tr('Дела', 'Tasks')} $completedTasks/$totalTasks',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    onPressed: () => showScheduleAppointmentSheet(
                      context,
                      initialDate: selectedDate,
                    ),
                    icon: const Icon(
                      Icons.person_add_alt_1_rounded,
                      size: 16,
                    ),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        context.tr('Записать клиента', 'Book Client'),
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    onPressed: () => showDailyTaskSheet(
                      context,
                      initialDate: selectedDate,
                    ),
                    icon: const Icon(Icons.add_task_rounded, size: 16),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        context.tr('Дело дня', 'Add Task'),
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                onPressed: () => showFreeSlotsSheet(
                  context,
                  startDate: selectedDate,
                ),
                icon: const Icon(Icons.event_available_rounded, size: 16),
                label: Text(
                  context.tr(
                    'Скопировать свободные окна',
                    'Share Available Slots',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
