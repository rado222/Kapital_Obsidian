import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kapital/app/di/providers.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/work_schedule.dart';
import 'package:kapital/domain/use_cases/free_slots_use_case.dart';
import 'package:kapital/l10n/l10n_helpers.dart';
import 'package:share_plus/share_plus.dart';

/// Opens a sheet that computes available appointment windows (respecting the
/// user's 2/2 shift schedule and existing bookings) for 1-tap copy or sharing.
Future<void> showFreeSlotsSheet(
  BuildContext context, {
  required DateTime startDate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _FreeSlotsSheet(startDate: startDate),
  );
}

class _FreeSlotsSheet extends ConsumerStatefulWidget {
  const _FreeSlotsSheet({required this.startDate});

  final DateTime startDate;

  @override
  ConsumerState<_FreeSlotsSheet> createState() => _FreeSlotsSheetState();
}

class _FreeSlotsSheetState extends ConsumerState<_FreeSlotsSheet> {
  static const _useCase = FreeSlotsUseCase();

  int _daysCount = 7;
  int _workStartHour = 10;
  int _workEndHour = 20;
  int _slotDurationMinutes = 60;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final schedule =
        ref.watch(workScheduleProvider).value ?? WorkScheduleConfig.disabled();
    final appointments =
        ref.watch(allAppointmentsProvider).value ?? const <ClientAppointment>[];

    final freeDays = _useCase.computeFreeDays(
      startDate: widget.startDate,
      schedule: schedule,
      appointments: appointments,
      daysCount: _daysCount,
      workStartHour: _workStartHour,
      workEndHour: _workEndHour,
      slotDurationMinutes: _slotDurationMinutes,
      stepMinutes: _slotDurationMinutes,
    );
    final message = _useCase.formatShareMessage(
      freeDays,
      isEn: context.isEn,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        2,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.event_available_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('Свободные окна', 'Available Slots'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              schedule.enabled
                  ? context.tr(
                      'Учитывается твой график смен ${schedule.workDays}/${schedule.offDays} и текущие записи.',
                      'Respects your ${schedule.workDays}/${schedule.offDays} shift schedule and existing bookings.',
                    )
                  : context.tr(
                      'Учитываются все текущие записи в календаре.',
                      'Computed from your current calendar bookings.',
                    ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in const [3, 7, 14])
                  ChoiceChip(
                    label: Text(
                      context.tr('$d дн.', '${d}d'),
                      style: const TextStyle(
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    selected: _daysCount == d,
                    onSelected: (_) => setState(() => _daysCount = d),
                  ),
                for (final dur in const [60, 90, 120])
                  ChoiceChip(
                    label: Text(
                      context.tr('$dur мин', '${dur}m'),
                      style: const TextStyle(
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    selected: _slotDurationMinutes == dur,
                    onSelected: (_) =>
                        setState(() => _slotDurationMinutes = dur),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final range in const [(9, 19), (10, 20), (11, 21)])
                  ChoiceChip(
                    label: Text(
                      '${range.$1.toString().padLeft(2, '0')}:00–${range.$2.toString().padLeft(2, '0')}:00',
                      style: const TextStyle(
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    selected:
                        _workStartHour == range.$1 && _workEndHour == range.$2,
                    onSelected: (_) => setState(() {
                      _workStartHour = range.$1;
                      _workEndHour = range.$2;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.secondaryGroupedSurface(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.hairlineColor(context)),
              ),
              child: SelectableText(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                  fontFeatures: AppTheme.tabularFigures,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      unawaited(HapticFeedback.lightImpact());
                      await Clipboard.setData(ClipboardData(text: message));
                      if (context.mounted) {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.tr(
                                'Свободные окна скопированы в буфер обмена',
                                'Available slots copied to clipboard',
                              ),
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: Text(context.tr('Скопировать', 'Copy')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      final renderBox =
                          context.findRenderObject() as RenderBox?;
                      final origin = renderBox != null
                          ? renderBox.localToGlobal(Offset.zero) &
                              renderBox.size
                          : null;
                      unawaited(HapticFeedback.lightImpact());
                      await SharePlus.instance.share(
                        ShareParams(
                          text: message,
                          subject: context.tr(
                            'Свободные окна',
                            'Available Slots',
                          ),
                          sharePositionOrigin: origin,
                        ),
                      );
                    },
                    icon: const Icon(Icons.ios_share_rounded, size: 17),
                    label: Text(context.tr('Отправить', 'Share')),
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
