import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';
import 'package:kapital/domain/models/client_appointment.dart';
import 'package:kapital/domain/models/work_schedule.dart';

/// Available booking time slots for a single calendar date.
class FreeDaySlots extends Equatable {
  const FreeDaySlots({
    required this.date,
    required this.slots,
  });

  final DateTime date;
  final List<DateTime> slots;

  @override
  List<Object?> get props => [date, slots];
}

/// Pure domain use case that computes open booking slots across upcoming days
/// respecting the user's shift schedule (e.g. 2/2) and existing appointments.
class FreeSlotsUseCase {
  const FreeSlotsUseCase();

  List<FreeDaySlots> computeFreeDays({
    required DateTime startDate,
    required WorkScheduleConfig schedule,
    required List<ClientAppointment> appointments,
    DateTime? now,
    int daysCount = 7,
    int workStartHour = 10,
    int workEndHour = 20,
    int slotDurationMinutes = 60,
    int stepMinutes = 60,
  }) {
    final current = now ?? DateTime.now();
    final baseDay = DateTime(startDate.year, startDate.month, startDate.day);
    final activeAppointments = appointments
        .where((a) => a.status != AppointmentStatus.cancelled)
        .toList();

    final result = <FreeDaySlots>[];
    for (var offset = 0; offset < daysCount; offset++) {
      final day = DateTime(baseDay.year, baseDay.month, baseDay.day + offset);
      if (schedule.enabled && schedule.classify(day) == WorkDayKind.off) {
        continue;
      }

      final dayStart = DateTime(day.year, day.month, day.day, workStartHour);
      final dayEnd = DateTime(day.year, day.month, day.day, workEndHour);
      final dayBookings = activeAppointments.where((a) {
        final s = a.scheduledAt;
        return s.year == day.year && s.month == day.month && s.day == day.day;
      }).toList();

      final openSlots = <DateTime>[];
      var cursor = dayStart;
      while (!cursor
          .add(Duration(minutes: slotDurationMinutes))
          .isAfter(dayEnd)) {
        final slotEnd = cursor.add(Duration(minutes: slotDurationMinutes));
        if (!cursor.isBefore(current)) {
          final overlaps = dayBookings.any((appt) {
            final apptStart = appt.scheduledAt;
            final apptEnd =
                apptStart.add(Duration(minutes: appt.durationMinutes));
            return cursor.isBefore(apptEnd) && slotEnd.isAfter(apptStart);
          });
          if (!overlaps) {
            openSlots.add(cursor);
          }
        }
        cursor = cursor.add(Duration(minutes: stepMinutes));
      }

      if (openSlots.isNotEmpty) {
        result.add(FreeDaySlots(date: day, slots: List.unmodifiable(openSlots)));
      }
    }
    return result;
  }

  /// Formats computed free slots into a ready-to-share messenger message.
  String formatShareMessage(
    List<FreeDaySlots> freeDays, {
    required bool isEn,
  }) {
    if (freeDays.isEmpty) {
      return isEn
          ? 'No open booking slots in the selected period.'
          : 'На выбранный период свободных окон нет.';
    }
    final locale = isEn ? 'en_US' : 'ru_RU';
    final dayFmt = DateFormat('EEE, d MMM', locale);
    final timeFmt = DateFormat('HH:mm');
    final buffer = StringBuffer()
      ..writeln(
        isEn
            ? 'Available booking slots:'
            : 'Свободные окна на ближайшие дни:',
      );

    for (final day in freeDays) {
      final rawDay = dayFmt.format(day.date);
      final label = rawDay.isEmpty
          ? rawDay
          : rawDay[0].toUpperCase() + rawDay.substring(1);
      final times = day.slots.map(timeFmt.format).join(', ');
      buffer.writeln('• $label — $times');
    }

    buffer.write(
      isEn
          ? 'Reply with the time that works best for you.'
          : 'Напишите, какое время удобно записать.',
    );
    return buffer.toString();
  }
}
