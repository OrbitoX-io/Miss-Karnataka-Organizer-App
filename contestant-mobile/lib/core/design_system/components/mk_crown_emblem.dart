import 'package:flutter/material.dart';
import '../tokens/mk_colors.dart';

/// Custom vector-drawn Miss Karnataka Crown emblem so branding stays razor-sharp at every DPI.
class MkCrownEmblem extends StatelessWidget {
  const MkCrownEmblem({
    super.key,
    this.size = 44,
    this.color = MkColors.champagneGold,
    this.accentColor = MkColors.goldLight,
  });

  final double size;
  final Color color;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CrownPainter(color: color, accentColor: accentColor),
      ),
    );
  }
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter({required this.color, required this.accentColor});

  final Color color;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.14, h * 0.72)
      ..lineTo(w * 0.10, h * 0.34)
      ..lineTo(w * 0.32, h * 0.52)
      ..lineTo(w * 0.50, h * 0.20)
      ..lineTo(w * 0.68, h * 0.52)
      ..lineTo(w * 0.90, h * 0.34)
      ..lineTo(w * 0.86, h * 0.72)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [accentColor, color],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, fillPaint);

    // Base band
    final bandRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.76, w * 0.72, h * 0.09),
      Radius.circular(h * 0.045),
    );
    canvas.drawRRect(bandRect, Paint()..color = color);

    // Crown jewels
    final jewelPaint = Paint()..color = accentColor;
    canvas.drawCircle(Offset(w * 0.50, h * 0.16), w * 0.045, jewelPaint);
    canvas.drawCircle(Offset(w * 0.10, h * 0.29), w * 0.032, jewelPaint);
    canvas.drawCircle(Offset(w * 0.90, h * 0.29), w * 0.032, jewelPaint);
  }

  @override
  bool shouldRepaint(covariant _CrownPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.accentColor != accentColor;
}
