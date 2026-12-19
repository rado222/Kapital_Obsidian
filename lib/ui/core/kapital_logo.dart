import 'package:flutter/material.dart';
import 'package:kapital/app/theme/app_theme.dart';

/// Concept 01: Folded Prism "K" monogram designed for crisp legibility from 16px to app icon.
class KapitalPrismLogo extends StatelessWidget {
  const KapitalPrismLogo({
    this.size = 36,
    this.showFrame = true,
    super.key,
  });

  final double size;
  final bool showFrame;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.27);
    final mark = CustomPaint(
      size: Size.square(showFrame ? size * 0.62 : size),
      painter: const _FoldedPrismKPainter(),
    );

    if (!showFrame) return mark;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppTheme.obsidianBg,
        borderRadius: radius,
        border: Border.all(
          color: AppTheme.obsidianBorder,
          width: 1,
        ),
      ),
      child: mark,
    );
  }
}

class _FoldedPrismKPainter extends CustomPainter {
  const _FoldedPrismKPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Crisp vertical stem (brightest facet)
    final stem = Path()
      ..moveTo(w * 0.14, h * 0.08)
      ..lineTo(w * 0.36, h * 0.08)
      ..lineTo(w * 0.36, h * 0.92)
      ..lineTo(w * 0.14, h * 0.92)
      ..close();

    // 2. Upper folded diagonal prism facet (lit silver-white)
    final upperWing = Path()
      ..moveTo(w * 0.38, h * 0.48)
      ..lineTo(w * 0.72, h * 0.08)
      ..lineTo(w * 0.92, h * 0.08)
      ..lineTo(w * 0.56, h * 0.52)
      ..close();

    // 3. Lower folded prism leg (shaded graphite-silver facet for light play)
    final lowerLeg = Path()
      ..moveTo(w * 0.43, h * 0.52)
      ..lineTo(w * 0.60, h * 0.46)
      ..lineTo(w * 0.92, h * 0.92)
      ..lineTo(w * 0.68, h * 0.92)
      ..close();

    final brightPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFFFF), Color(0xFFD6DAE2)],
      ).createShader(Offset.zero & size);

    final midFacetPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFFE5E9F0), Color(0xFFB4BCC8)],
      ).createShader(Offset.zero & size);

    final shadedFacetPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF94A3B8), Color(0xFF64748B)],
      ).createShader(Offset.zero & size);

    canvas.drawPath(lowerLeg, shadedFacetPaint);
    canvas.drawPath(upperWing, midFacetPaint);
    canvas.drawPath(stem, brightPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
