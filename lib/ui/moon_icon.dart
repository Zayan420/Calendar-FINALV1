import 'dart:math' as m;
import 'package:flutter/material.dart';

/// চাঁদের কলা আঁকে। elong: ০=অমাবস্যা, ১৮০=পূর্ণিমা
class MoonIcon extends StatelessWidget {
  final double elong;
  final double size;
  const MoonIcon({super.key, required this.elong, this.size = 22});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      size: Size(size, size),
      painter: MoonPainter(elong, const Color(0xFFFFB74D), dark ? const Color(0xFF3A3A3A) : const Color(0xFF2B2B2B)),
    );
  }
}

class MoonPainter extends CustomPainter {
  final double e;
  final Color lit, dark;
  MoonPainter(this.e, this.lit, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(c, r, Paint()..color = dark);

    var ee = ((e % 360) + 360) % 360;
    final waning = ee > 180;
    if (waning) ee = 360 - ee;

    canvas.save();
    if (waning) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final cosE = m.cos(ee * m.pi / 180);
    final rx = (r * cosE).abs();
    final path = Path()
      ..arcTo(Rect.fromCircle(center: c, radius: r), -m.pi / 2, m.pi, true)
      ..arcTo(Rect.fromCenter(center: c, width: rx * 2, height: r * 2), m.pi / 2,
          cosE >= 0 ? -m.pi : m.pi, false)
      ..close();
    canvas.drawPath(path, Paint()..color = lit);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MoonPainter old) => old.e != e || old.lit != lit || old.dark != dark;
}
