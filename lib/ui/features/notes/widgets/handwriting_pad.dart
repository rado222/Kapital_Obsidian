import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kapital/app/theme/app_theme.dart';
import 'package:kapital/domain/models/quick_note.dart';
import 'package:kapital/l10n/l10n_helpers.dart';

/// Auto-adapts default black ink in light mode to light ink in dark mode.
const int kDefaultNoteInkArgb = 0xFF1C1917;

/// Interactive Apple Notes style freehand drawing / handwriting canvas.
class HandwritingPad extends StatefulWidget {
  const HandwritingPad({
    required this.strokes,
    required this.onStrokesChanged,
    super.key,
  });

  final List<NoteStroke> strokes;
  final ValueChanged<List<NoteStroke>> onStrokesChanged;

  @override
  State<HandwritingPad> createState() => _HandwritingPadState();
}

class _HandwritingPadState extends State<HandwritingPad> {
  static const _inkPalette = <int>[
    kDefaultNoteInkArgb,
    0xFF0F766E,
    0xFF2563EB,
    0xFFDC2626,
    0xFFD97706,
  ];

  static const _widths = <double>[2.5, 4.5, 8.0];

  int _selectedColorArgb = kDefaultNoteInkArgb;
  double _selectedWidth = 4.5;
  bool _ruledLines = true;
  NoteStroke? _activeStroke;
  int? _activePointer;

  NoteStrokePoint _normalize(Offset local, Size size) {
    final w = size.width <= 0 ? 1.0 : size.width;
    final h = size.height <= 0 ? 1.0 : size.height;
    return NoteStrokePoint(
      (local.dx / w).clamp(0.0, 1.0),
      (local.dy / h).clamp(0.0, 1.0),
    );
  }

  void _startStroke(Offset local, Size size) {
    setState(() {
      _activeStroke = NoteStroke(
        colorArgb: _selectedColorArgb,
        strokeWidth: _selectedWidth,
        points: [_normalize(local, size)],
      );
    });
  }

  void _appendPoint(Offset local, Size size) {
    final current = _activeStroke;
    if (current == null) return;
    final pt = _normalize(local, size);
    final last = current.points.last;
    if ((pt.x - last.x).abs() < 0.002 && (pt.y - last.y).abs() < 0.002) {
      return;
    }
    setState(() {
      _activeStroke = NoteStroke(
        colorArgb: current.colorArgb,
        strokeWidth: current.strokeWidth,
        points: [...current.points, pt],
      );
    });
  }

  void _finishStroke() {
    final finished = _activeStroke;
    if (finished == null) return;
    setState(() {
      _activeStroke = null;
    });
    widget.onStrokesChanged([...widget.strokes, finished]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = AppTheme.isDark(context);

    return Column(
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF1A1F2B)
                  : const Color(0xFFFFFDF7),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.hairlineColor(context),
                width: 0.9,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size =
                      Size(constraints.maxWidth, constraints.maxHeight);
                  return Stack(
                    children: [
                      Listener(
                        key: const ValueKey('handwriting_canvas'),
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (event) {
                          if (_activePointer != null) return;
                          _activePointer = event.pointer;
                          _startStroke(event.localPosition, size);
                        },
                        onPointerMove: (event) {
                          if (_activePointer != event.pointer) return;
                          _appendPoint(event.localPosition, size);
                        },
                        onPointerUp: (event) {
                          if (_activePointer != event.pointer) return;
                          _activePointer = null;
                          _finishStroke();
                        },
                        onPointerCancel: (event) {
                          if (_activePointer != event.pointer) return;
                          _activePointer = null;
                          _finishStroke();
                        },
                        child: CustomPaint(
                          size: size,
                          painter: _NoteInkPainter(
                            strokes: widget.strokes,
                            activeStroke: _activeStroke,
                            isDark: isDark,
                            showRuledLines: _ruledLines,
                            lineColor: isDark
                                ? Colors.white.withValues(alpha: 0.07)
                                : Colors.black.withValues(alpha: 0.06),
                          ),
                        ),
                      ),
                      if (widget.strokes.isEmpty && _activeStroke == null)
                        IgnorePointer(
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.draw_outlined,
                                  size: 32,
                                  color: theme.colorScheme.onSurfaceVariant
                                      .withValues(alpha: 0.45),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  context.tr(
                                    'Пишите или рисуйте прямо пальцем',
                                    'Write or sketch freely with your finger',
                                  ),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.groupedSurface(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppTheme.hairlineColor(context),
              width: 0.7,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final colorArgb in _inkPalette)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedColorArgb = colorArgb);
                            },
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colorArgb == kDefaultNoteInkArgb && isDark
                                    ? const Color(0xFFF8FAFC)
                                    : Color(colorArgb),
                                border: Border.all(
                                  color: _selectedColorArgb == colorArgb
                                      ? theme.colorScheme.primary
                                      : AppTheme.hairlineColor(context),
                                  width:
                                      _selectedColorArgb == colorArgb ? 2.5 : 0.8,
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(width: 4),
                      for (final w in _widths)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedWidth = w);
                            },
                            child: Container(
                              width: 26,
                              height: 26,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _selectedWidth == w
                                    ? theme.colorScheme.primary
                                        .withValues(alpha: 0.14)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Container(
                                width: w + 3,
                                height: w + 3,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      _selectedColorArgb == kDefaultNoteInkArgb &&
                                              isDark
                                          ? const Color(0xFFF8FAFC)
                                          : Color(_selectedColorArgb),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: context.tr('Линии тетради', 'Ruled lines'),
                visualDensity: VisualDensity.compact,
                constraints:
                    const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _ruledLines = !_ruledLines);
                },
                icon: Icon(
                  _ruledLines
                      ? Icons.format_align_justify_rounded
                      : Icons.crop_square_rounded,
                  size: 19,
                  color: _ruledLines
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              IconButton(
                tooltip: context.tr('Отменить штрих', 'Undo stroke'),
                visualDensity: VisualDensity.compact,
                constraints:
                    const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
                onPressed: widget.strokes.isEmpty
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        widget.onStrokesChanged(
                          widget.strokes.sublist(0, widget.strokes.length - 1),
                        );
                      },
                icon: const Icon(Icons.undo_rounded, size: 19),
              ),
              IconButton(
                tooltip: context.tr('Очистить холст', 'Clear canvas'),
                visualDensity: VisualDensity.compact,
                constraints:
                    const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
                onPressed: widget.strokes.isEmpty
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        widget.onStrokesChanged(const []);
                      },
                icon: const Icon(Icons.layers_clear_rounded, size: 19),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Lightweight read-only preview widget for handwriting strokes inside note lists.
class NoteDrawingPreview extends StatelessWidget {
  const NoteDrawingPreview({
    required this.strokes,
    super.key,
  });

  final List<NoteStroke> strokes;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1F2B) : const Color(0xFFFFFDF7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.hairlineColor(context),
          width: 0.7,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CustomPaint(
          painter: _NoteInkPainter(
            strokes: strokes,
            activeStroke: null,
            isDark: isDark,
            showRuledLines: false,
            lineColor: Colors.transparent,
            widthScale: 0.55,
          ),
        ),
      ),
    );
  }
}

class _NoteInkPainter extends CustomPainter {
  _NoteInkPainter({
    required this.strokes,
    required this.activeStroke,
    required this.isDark,
    required this.showRuledLines,
    required this.lineColor,
    this.widthScale = 1.0,
  });

  final List<NoteStroke> strokes;
  final NoteStroke? activeStroke;
  final bool isDark;
  final bool showRuledLines;
  final Color lineColor;
  final double widthScale;

  @override
  void paint(Canvas canvas, Size size) {
    if (showRuledLines && size.height > 40) {
      final linePaint = Paint()
        ..color = lineColor
        ..strokeWidth = 1.0;
      const step = 34.0;
      for (var y = step; y < size.height; y += step) {
        canvas.drawLine(Offset(14, y), Offset(size.width - 14, y), linePaint);
      }
    }

    for (final stroke in strokes) {
      _drawStroke(canvas, size, stroke);
    }
    if (activeStroke != null) {
      _drawStroke(canvas, size, activeStroke!);
    }
  }

  void _drawStroke(Canvas canvas, Size size, NoteStroke stroke) {
    if (stroke.points.isEmpty) return;

    final resolvedColor =
        (isDark && stroke.colorArgb == kDefaultNoteInkArgb)
            ? const Color(0xFFF8FAFC)
            : Color(stroke.colorArgb);

    final paint = Paint()
      ..color = resolvedColor
      ..strokeWidth = stroke.strokeWidth * widthScale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    Offset toPx(NoteStrokePoint p) =>
        Offset(p.x * size.width, p.y * size.height);

    if (stroke.points.length == 1) {
      final dot = toPx(stroke.points.first);
      canvas.drawCircle(
        dot,
        (stroke.strokeWidth * widthScale) / 2,
        Paint()..color = resolvedColor,
      );
      return;
    }

    final path = Path();
    final p0 = toPx(stroke.points.first);
    path.moveTo(p0.dx, p0.dy);

    for (var i = 1; i < stroke.points.length - 1; i++) {
      final curr = toPx(stroke.points[i]);
      final next = toPx(stroke.points[i + 1]);
      final mid = Offset((curr.dx + next.dx) / 2, (curr.dy + next.dy) / 2);
      path.quadraticBezierTo(curr.dx, curr.dy, mid.dx, mid.dy);
    }

    final last = toPx(stroke.points.last);
    path.lineTo(last.dx, last.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _NoteInkPainter oldDelegate) {
    return oldDelegate.strokes != strokes ||
        oldDelegate.activeStroke != activeStroke ||
        oldDelegate.isDark != isDark ||
        oldDelegate.showRuledLines != showRuledLines ||
        oldDelegate.widthScale != widthScale;
  }
}
