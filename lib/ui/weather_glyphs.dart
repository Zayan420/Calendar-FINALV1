// আবহাওয়ার আইকন — "Weather flat icons" ধাঁচের ভরাট (solid) গ্লিফ।
// ইমোজির বদলে CustomPainter-এ আঁকা, তাই ফোন/ফন্ট নির্বিশেষে একই দেখায় এবং যেকোনো রঙ/আকারে চলে।
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'sky_effects.dart' show SkyCond;

class WeatherGlyph extends StatelessWidget {
  final SkyCond cond;
  final double size;
  final Color? color;
  final bool night; // পরিষ্কার আকাশে রাতে সূর্যের বদলে চাঁদ
  const WeatherGlyph(this.cond, {super.key, this.size = 22, this.color, this.night = false});

  @override
  Widget build(BuildContext context) {
    final c = color ?? DefaultTextStyle.of(context).style.color ?? Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _WeatherGlyphPainter(cond, c, night)),
    );
  }
}

class _WeatherGlyphPainter extends CustomPainter {
  final SkyCond cond;
  final Color color;
  final bool night;
  _WeatherGlyphPainter(this.cond, this.color, this.night);

  Paint get _fill => Paint()
    ..color = color
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  Paint _stroke(double w) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  // ২৪×২৪ ক্যানভাসে মেঘের আকৃতি (dx, dy সরানো, s স্কেল)
  Path _cloud(double dx, double dy, double s) {
    Offset o(double x, double y) => Offset(dx + x * s, dy + y * s);
    final base = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromPoints(o(2.5, 11), o(21.5, 17.5)), Radius.circular(3.25 * s)));
    final b = Path()..addOval(Rect.fromCircle(center: o(8.5, 10.5), radius: 4 * s));
    final c = Path()..addOval(Rect.fromCircle(center: o(14.5, 9.2), radius: 5 * s));
    return Path.combine(PathOperation.union, Path.combine(PathOperation.union, base, b), c);
  }

  void _drawCloud(Canvas canvas, Path cloud, {bool halo = false}) {
    if (halo) {
      // মেঘের চারপাশে ফাঁক রেখে পেছনের জিনিস কেটে দেয়
      canvas.drawPath(
          cloud,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeJoin = StrokeJoin.round
            ..blendMode = BlendMode.clear);
    }
    canvas.drawPath(cloud, _fill);
  }

  void _sun(Canvas canvas, Offset c, double r, double r1, double r2, double w) {
    canvas.drawCircle(c, r, _fill);
    final p = _stroke(w);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * r1, c + d * r2, p);
    }
  }

  Path _drop(double cx, double cy, double r) {
    return Path()
      ..moveTo(cx, cy - r * 2.2)
      ..quadraticBezierTo(cx - r * 1.05, cy - r * 0.7, cx - r, cy)
      ..arcToPoint(Offset(cx + r, cy), radius: Radius.circular(r), clockwise: false)
      ..quadraticBezierTo(cx + r * 1.05, cy - r * 0.7, cx, cy - r * 2.2)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 24.0;
    canvas.save();
    canvas.scale(k, k);
    canvas.saveLayer(const Rect.fromLTWH(0, 0, 24, 24), Paint());

    switch (cond) {
      case SkyCond.clear:
        if (night) {
          final outer = Path()..addOval(Rect.fromCircle(center: const Offset(11.5, 12), radius: 8.5));
          final inner = Path()..addOval(Rect.fromCircle(center: const Offset(16.5, 8.5), radius: 7.2));
          canvas.drawPath(Path.combine(PathOperation.difference, outer, inner), _fill);
        } else {
          _sun(canvas, const Offset(12, 12), 4.6, 7.5, 10.5, 1.9);
        }
        break;

      case SkyCond.partly:
        _sun(canvas, const Offset(8.5, 8.5), 3.3, 5.5, 7.5, 1.6);
        _drawCloud(canvas, _cloud(3, 5, 0.85), halo: true);
        break;

      case SkyCond.cloudy:
        _drawCloud(canvas, _cloud(7, -1, 0.7));
        _drawCloud(canvas, _cloud(-0.5, 3, 0.9), halo: true);
        break;

      case SkyCond.fog:
        _drawCloud(canvas, _cloud(1.8, -1.5, 0.85));
        final p = _stroke(1.8);
        canvas.drawLine(const Offset(3.5, 16), const Offset(20.5, 16), p);
        canvas.drawLine(const Offset(6, 19.2), const Offset(18, 19.2), p);
        canvas.drawLine(const Offset(3.5, 22.2), const Offset(20.5, 22.2), p);
        break;

      case SkyCond.drizzle:
        _sun(canvas, const Offset(7.5, 7), 2.7, 4.6, 6.3, 1.4);
        _drawCloud(canvas, _cloud(3.5, 1, 0.8), halo: true);
        for (final x in const [9.0, 13.0, 17.0]) {
          canvas.drawPath(_drop(x, 20.2, 1.2), _fill);
        }
        break;

      case SkyCond.rain:
        _drawCloud(canvas, _cloud(1.3, -1.2, 0.9));
        final p = _stroke(1.9);
        for (final x in const [8.5, 12.5, 16.5]) {
          canvas.drawLine(Offset(x, 17.2), Offset(x - 1.5, 21.6), p);
        }
        break;

      case SkyCond.storm:
        _drawCloud(canvas, _cloud(1.3, -1.2, 0.9));
        final bolt = Path()
          ..moveTo(12.2, 14.4)
          ..lineTo(15.4, 14.4)
          ..lineTo(13.6, 17.6)
          ..lineTo(16.2, 17.6)
          ..lineTo(10.2, 23.2)
          ..lineTo(11.2, 19.1)
          ..lineTo(9, 19.1)
          ..close();
        canvas.drawPath(bolt, _fill);
        break;

      case SkyCond.snow:
        const c = Offset(12, 12);
        final p = _stroke(1.7);
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3 - math.pi / 2;
          final d = Offset(math.cos(a), math.sin(a));
          canvas.drawLine(c, c + d * 10, p);
          final bp = c + d * 6.4;
          for (final s in const [-1, 1]) {
            final ba = a + s * math.pi / 4;
            canvas.drawLine(bp, bp + Offset(math.cos(ba), math.sin(ba)) * 2.8, p);
          }
        }
        break;
    }

    canvas.restore(); // saveLayer
    canvas.restore(); // scale
  }

  @override
  bool shouldRepaint(covariant _WeatherGlyphPainter old) => old.cond != cond || old.color != color || old.night != night;
}
