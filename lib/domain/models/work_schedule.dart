import 'dart:convert';
import 'package:equatable/equatable.dart';

enum WorkDayKind {
  unconfigured,
  work,
  off,
}

/// Configurable rotating shift schedule (e.g. 5/2, 2/2, 3/1, or custom X/Y).
class WorkScheduleConfig extends Equatable {
  const WorkScheduleConfig({
    required this.enabled,
    required this.workDays,
    required this.offDays,
    required this.anchorDate,
    this.presetName = '2/2',
  });

  factory WorkScheduleConfig.disabled() => WorkScheduleConfig(
        enabled: false,
        workDays: 2,
        offDays: 2,
        anchorDate: DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day,
        ),
        presetName: '2/2',
      );

  final bool enabled;
  final int workDays;
  final int offDays;
  final DateTime anchorDate; // First working day of cycle
  final String presetName;

  int get cycleLength => (workDays + offDays).clamp(1, 365);

  /// Classifies [date] as work day or day off using exact calendar day difference.
  WorkDayKind classify(DateTime date) {
    if (!enabled || workDays <= 0) return WorkDayKind.unconfigured;
    if (offDays <= 0) return WorkDayKind.work;

    final d = DateTime.utc(date.year, date.month, date.day);
    final anchor =
        DateTime.utc(anchorDate.year, anchorDate.month, anchorDate.day);
    final diffDays = d.difference(anchor).inDays;
    final cycle = cycleLength;
    final posInCycle = ((diffDays % cycle) + cycle) % cycle;
    return posInCycle < workDays ? WorkDayKind.work : WorkDayKind.off;
  }

  String toJsonString() => jsonEncode({
        'enabled': enabled,
        'workDays': workDays,
        'offDays': offDays,
        'anchorDate': DateTime(
          anchorDate.year,
          anchorDate.month,
          anchorDate.day,
        ).toIso8601String(),
        'presetName': presetName,
      });

  static WorkScheduleConfig fromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return WorkScheduleConfig.disabled();
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final parsedAnchor = DateTime.tryParse(
            map['anchorDate'] as String? ?? '',
          ) ??
          DateTime.now();
      return WorkScheduleConfig(
        enabled: map['enabled'] as bool? ?? false,
        workDays: (map['workDays'] as num?)?.toInt().clamp(1, 31) ?? 2,
        offDays: (map['offDays'] as num?)?.toInt().clamp(0, 31) ?? 2,
        anchorDate: DateTime(
          parsedAnchor.year,
          parsedAnchor.month,
          parsedAnchor.day,
        ),
        presetName: map['presetName'] as String? ?? '2/2',
      );
    } catch (_) {
      return WorkScheduleConfig.disabled();
    }
  }

  @override
  List<Object?> get props => [enabled, workDays, offDays, anchorDate, presetName];
}
