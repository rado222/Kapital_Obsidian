import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

enum PixelFxKind { spark, coin, flame }

/// Crisp procedural pixel-art micro-VFX accents (spark, spinning coin, flame)
/// inspired by patch-gg/pixelfx. Animates cleanly on real devices while staying
/// frame-deterministic inside widget tests and reduced-motion mode.
class PixelFxSprite extends StatefulWidget {
  const PixelFxSprite({
    required this.kind,
    this.size = 14,
    super.key,
  });

  final PixelFxKind kind;
  final double size;

  @override
  State<PixelFxSprite> createState() => _PixelFxSpriteState();
}

class _PixelFxSpriteState extends State<PixelFxSprite>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  bool get _shouldAnimate {
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (bindingName.contains('Test')) return false;
    return true;
  }

  @override
  void initState() {
    super.initState();
    if (_shouldAnimate) {
      final controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 680),
      );
      _controller = controller;
      unawaited(controller.repeat());
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final controller = _controller;
    if (controller == null || reduceMotion) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _PixelGridPainter(kind: widget.kind, frame: 0),
        ),
      );
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final frame = (controller.value * 4).floor() % 4;
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _PixelGridPainter(kind: widget.kind, frame: frame),
          ),
        );
      },
    );
  }
}

class _PixelGridPainter extends CustomPainter {
  const _PixelGridPainter({
    required this.kind,
    required this.frame,
  });

  final PixelFxKind kind;
  final int frame;

  static const _sparkPalette = <int, Color>{
    1: Color(0xFF7C3AED),
    2: Color(0xFFC084FC),
    3: Color(0xFFF3E8FF),
    4: Color(0xFFFFFFFF),
  };

  static const _coinPalette = <int, Color>{
    1: Color(0xFF92400E),
    2: Color(0xFFD97706),
    3: Color(0xFFF5C542),
    4: Color(0xFFFFF7CC),
  };

  static const _flamePalette = <int, Color>{
    1: Color(0xFFDC2626),
    2: Color(0xFFEA580C),
    3: Color(0xFFF59E0B),
    4: Color(0xFFFEF08A),
  };

  static const _sparkFrames = <List<List<int>>>[
    [
      [0, 0, 0, 2, 0, 0, 0],
      [0, 0, 1, 3, 1, 0, 0],
      [0, 1, 2, 4, 2, 1, 0],
      [2, 3, 4, 4, 4, 3, 2],
      [0, 1, 2, 4, 2, 1, 0],
      [0, 0, 1, 3, 1, 0, 0],
      [0, 0, 0, 2, 0, 0, 0],
    ],
    [
      [0, 1, 0, 1, 0, 0, 0],
      [0, 0, 2, 3, 2, 0, 1],
      [0, 2, 3, 4, 3, 2, 0],
      [1, 3, 4, 4, 4, 3, 1],
      [0, 2, 3, 4, 3, 2, 0],
      [1, 0, 2, 3, 2, 0, 0],
      [0, 0, 0, 1, 0, 1, 0],
    ],
    [
      [0, 0, 0, 0, 0, 0, 0],
      [0, 0, 0, 2, 0, 0, 0],
      [0, 0, 2, 3, 2, 0, 0],
      [0, 2, 3, 4, 3, 2, 0],
      [0, 0, 2, 3, 2, 0, 0],
      [0, 0, 0, 2, 0, 0, 0],
      [0, 0, 0, 0, 0, 0, 0],
    ],
    [
      [0, 0, 0, 3, 0, 0, 0],
      [0, 1, 0, 4, 0, 1, 0],
      [0, 0, 3, 4, 3, 0, 0],
      [3, 4, 4, 4, 4, 4, 3],
      [0, 0, 3, 4, 3, 0, 0],
      [0, 1, 0, 4, 0, 1, 0],
      [0, 0, 0, 3, 0, 0, 0],
    ],
  ];

  static const _coinFrames = <List<List<int>>>[
    [
      [0, 0, 2, 3, 2, 0, 0],
      [0, 2, 4, 3, 3, 2, 0],
      [2, 4, 3, 4, 3, 3, 1],
      [2, 3, 3, 4, 3, 2, 1],
      [2, 3, 3, 3, 3, 2, 1],
      [0, 2, 3, 3, 2, 1, 0],
      [0, 0, 1, 2, 1, 0, 0],
    ],
    [
      [0, 0, 2, 3, 2, 0, 0],
      [0, 0, 4, 3, 2, 0, 0],
      [0, 2, 4, 3, 2, 1, 0],
      [0, 2, 3, 4, 2, 1, 0],
      [0, 2, 3, 3, 2, 1, 0],
      [0, 0, 3, 2, 1, 0, 0],
      [0, 0, 1, 2, 1, 0, 0],
    ],
    [
      [0, 0, 0, 3, 0, 0, 0],
      [0, 0, 0, 4, 0, 0, 0],
      [0, 0, 2, 4, 1, 0, 0],
      [0, 0, 2, 4, 1, 0, 0],
      [0, 0, 2, 3, 1, 0, 0],
      [0, 0, 0, 2, 0, 0, 0],
      [0, 0, 0, 1, 0, 0, 0],
    ],
    [
      [0, 0, 2, 3, 2, 0, 0],
      [0, 0, 3, 4, 2, 0, 0],
      [0, 2, 3, 4, 3, 1, 0],
      [0, 2, 3, 4, 2, 1, 0],
      [0, 2, 3, 3, 2, 1, 0],
      [0, 0, 2, 3, 1, 0, 0],
      [0, 0, 1, 2, 1, 0, 0],
    ],
  ];

  static const _flameFrames = <List<List<int>>>[
    [
      [0, 0, 0, 2, 0, 0, 0],
      [0, 0, 2, 3, 0, 0, 0],
      [0, 1, 3, 3, 2, 0, 0],
      [0, 2, 3, 4, 3, 1, 0],
      [1, 2, 4, 4, 3, 2, 0],
      [1, 2, 3, 4, 3, 1, 0],
      [0, 1, 2, 2, 1, 0, 0],
    ],
    [
      [0, 0, 2, 0, 0, 0, 0],
      [0, 0, 2, 3, 1, 0, 0],
      [0, 1, 3, 3, 2, 0, 0],
      [0, 2, 4, 4, 3, 2, 0],
      [1, 2, 3, 4, 4, 2, 0],
      [1, 2, 3, 4, 3, 1, 0],
      [0, 1, 2, 2, 1, 0, 0],
    ],
    [
      [0, 0, 0, 0, 2, 0, 0],
      [0, 0, 1, 3, 2, 0, 0],
      [0, 2, 3, 4, 2, 1, 0],
      [0, 2, 4, 4, 3, 1, 0],
      [1, 2, 3, 4, 3, 2, 0],
      [1, 2, 3, 3, 2, 1, 0],
      [0, 1, 2, 2, 1, 0, 0],
    ],
    [
      [0, 0, 0, 3, 0, 0, 0],
      [0, 0, 2, 3, 2, 0, 0],
      [0, 2, 3, 4, 3, 0, 0],
      [1, 2, 4, 4, 3, 2, 0],
      [1, 3, 4, 4, 3, 2, 0],
      [0, 2, 3, 3, 2, 1, 0],
      [0, 1, 2, 2, 1, 0, 0],
    ],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final (frames, palette) = switch (kind) {
      PixelFxKind.spark => (_sparkFrames, _sparkPalette),
      PixelFxKind.coin => (_coinFrames, _coinPalette),
      PixelFxKind.flame => (_flameFrames, _flamePalette),
    };
    final grid = frames[frame % frames.length];
    final rows = grid.length;
    final cols = grid.first.length;
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final paint = Paint()..isAntiAlias = false;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final code = grid[r][c];
        if (code == 0) continue;
        final color = palette[code];
        if (color == null) continue;
        paint.color = color;
        canvas.drawRect(
          Rect.fromLTWH(c * cellW, r * cellH, cellW + 0.2, cellH + 0.2),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelGridPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.frame != frame;
}

/// Compact `FX` / `FX • GIF` pill badge with live pixel spark shown on skinned cards.
class PixelFxCardBadge extends StatelessWidget {
  const PixelFxCardBadge({this.isGif = false, super.key});

  final bool isGif;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.20),
          width: 0.7,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PixelFxSprite(kind: PixelFxKind.spark, size: 11),
          const SizedBox(width: 4),
          Text(
            isGif ? 'FX • GIF' : 'FX',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fires a crisp 850ms pixel-art confetti burst (e.g. when completing a client payment).
void showPixelConfetti(BuildContext context) {
  final bindingName = WidgetsBinding.instance.runtimeType.toString();
  if (bindingName.contains('Test')) return;
  if (MediaQuery.disableAnimationsOf(context)) return;

  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _PixelConfettiOverlay(onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _PixelConfettiOverlay extends StatefulWidget {
  const _PixelConfettiOverlay({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_PixelConfettiOverlay> createState() => _PixelConfettiOverlayState();
}

class _PixelConfettiOverlayState extends State<_PixelConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          widget.onDone();
        }
      });
    unawaited(_controller.forward());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: MediaQuery.sizeOf(context),
          painter: _PixelConfettiPainter(progress: _controller.value),
        ),
      ),
    );
  }
}

class _PixelConfettiPainter extends CustomPainter {
  const _PixelConfettiPainter({required this.progress});

  final double progress;

  static const _colors = <Color>[
    Color(0xFF22C55E),
    Color(0xFFF5C542),
    Color(0xFFC084FC),
    Color(0xFFF43F5E),
    Color(0xFFFFFFFF),
    Color(0xFF38BDF8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.5, size.height * 0.42);
    final paint = Paint()..isAntiAlias = false;
    final fade = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);

    for (var i = 0; i < 24; i++) {
      final angle = (i / 24.0) * math.pi * 2.0 + (i.isEven ? 0.12 : -0.09);
      final speed = 95.0 + (i % 5) * 34.0;
      final t = Curves.easeOutCubic.transform(progress);
      final dx = math.cos(angle) * speed * t;
      final dy = math.sin(angle) * speed * t + 140.0 * progress * progress;
      final pixelSize = (i % 3 == 0) ? 7.0 : 5.0;
      paint.color = _colors[i % _colors.length].withValues(alpha: fade);
      canvas.drawRect(
        Rect.fromCenter(
          center: origin + Offset(dx, dy),
          width: pixelSize,
          height: pixelSize,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PixelConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
