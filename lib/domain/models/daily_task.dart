import 'package:equatable/equatable.dart';

class DailyTask extends Equatable {
  const DailyTask({
    required this.id,
    required this.title,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.priority,
    required this.isCompleted,
    required this.colorArgb,
    required this.createdAt,
    required this.updatedAt,
    this.note,
  });

  final String id;
  final String title;
  final DateTime scheduledAt;
  final int durationMinutes;
  final int priority; // 0 = normal, 1 = high, 2 = top focus
  final bool isCompleted;
  final int colorArgb;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
        id,
        title,
        scheduledAt,
        durationMinutes,
        priority,
        isCompleted,
        colorArgb,
        note,
      ];
}
