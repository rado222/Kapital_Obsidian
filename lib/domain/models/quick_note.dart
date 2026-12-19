import 'dart:convert';

import 'package:equatable/equatable.dart';

class NoteStrokePoint extends Equatable {
  const NoteStrokePoint(this.x, this.y);

  final double x;
  final double y;

  @override
  List<Object?> get props => [x, y];
}

class NoteStroke extends Equatable {
  const NoteStroke({
    required this.colorArgb,
    required this.strokeWidth,
    required this.points,
  });

  final int colorArgb;
  final double strokeWidth;
  final List<NoteStrokePoint> points;

  Map<String, Object?> toJson() => {
        'c': colorArgb,
        'w': double.parse(strokeWidth.toStringAsFixed(2)),
        'p': [
          for (final pt in points)
            [
              double.parse(pt.x.toStringAsFixed(4)),
              double.parse(pt.y.toStringAsFixed(4)),
            ],
        ],
      };

  static NoteStroke? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final color = raw['c'];
    final width = raw['w'];
    final ptsRaw = raw['p'];
    if (color is! int || width is! num || ptsRaw is! List) return null;
    final points = <NoteStrokePoint>[];
    for (final p in ptsRaw) {
      if (p is List && p.length >= 2 && p[0] is num && p[1] is num) {
        points.add(
          NoteStrokePoint(
            (p[0] as num).toDouble().clamp(0.0, 1.0),
            (p[1] as num).toDouble().clamp(0.0, 1.0),
          ),
        );
      }
    }
    if (points.isEmpty) return null;
    return NoteStroke(
      colorArgb: color,
      strokeWidth: width.toDouble().clamp(1.0, 24.0),
      points: points,
    );
  }

  @override
  List<Object?> get props => [colorArgb, strokeWidth, points];
}

String? encodeNoteStrokes(List<NoteStroke> strokes) {
  final nonEmpty = strokes.where((s) => s.points.isNotEmpty).toList();
  if (nonEmpty.isEmpty) return null;
  return jsonEncode([for (final s in nonEmpty) s.toJson()]);
}

List<NoteStroke> decodeNoteStrokes(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return [
      for (final item in decoded) ?NoteStroke.fromJson(item),
    ];
  } catch (_) {
    return const [];
  }
}

class QuickNote extends Equatable {
  const QuickNote({
    required this.id,
    required this.title,
    required this.content,
    required this.isPinned,
    required this.colorArgb,
    required this.createdAt,
    required this.updatedAt,
    this.drawingJson,
  });

  final String id;
  final String title;
  final String content;
  final String? drawingJson;
  final bool isPinned;
  final int colorArgb;
  final DateTime createdAt;
  final DateTime updatedAt;

  List<NoteStroke> get strokes => decodeNoteStrokes(drawingJson);
  bool get hasDrawing => drawingJson != null && strokes.isNotEmpty;

  String get firstContentLine {
    for (final line in content.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }

  bool get isEmpty =>
      title.trim().isEmpty && content.trim().isEmpty && !hasDrawing;

  @override
  List<Object?> get props => [
        id,
        title,
        content,
        drawingJson,
        isPinned,
        colorArgb,
        createdAt,
        updatedAt,
      ];
}
