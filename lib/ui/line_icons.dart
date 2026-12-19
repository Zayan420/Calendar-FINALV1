// পাতলা রেখার আইকন (সূর্য, সূর্যোদয়, সূর্যাস্ত, চাঁদ, চাঁদ-তারা, মেঘ-সূর্য) — নফল/নিষিদ্ধ সময়ের কার্ড ও ক্যালেন্ডারের
// যেখানে সূর্য-চাঁদের চিহ্ন লাগে সেখানে ইমোজির বদলে এগুলো ব্যবহার হয়। CustomPainter-এ আঁকা, তাই যেকোনো রঙ/আকারে চলে।
import 'dart:math' as math;
import 'package:flutter/material.dart';

enum LineIconKind { sun, sunrise, sunset, moon, moonStar, cloudSun, calendar }

class LineIcon extends StatelessWidget {
  final LineIconKind kind;
  final double size;
  final Color? color;
  const LineIcon(this.kind, {super.key, this.size = 28, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LineIconPainter(kind, c)),
    );
  }
}

/// ক্যানভাসে সরাসরি আঁকার জন্য (যেমন ডায়ালের ছবিতে): center-কে কেন্দ্র করে size বর্গে
void paintLineIcon(Canvas canvas, LineIconKind kind, Offset center, double size, Color color) {
  canvas.save();
  canvas.translate(center.dx - size / 2, center.dy - size / 2);
  _LineIconPainter(kind, color).paint(canvas, Size(size, size));
  canvas.restore();
}

class _LineIconPainter extends CustomPainter {
  final LineIconKind kind;
  final Color color;
  _LineIconPainter(this.kind, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // ২৪×২৪ ক্যানভাসে ডিজাইন করে স্কেল করা
    final k = size.width / 24.0;
    canvas.save();
    canvas.scale(k, k);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case LineIconKind.sun:
        _sun(canvas, p, const Offset(12, 12), 4.3, 7.2, 10.6);
        break;
      case LineIconKind.sunrise:
        _sunrise(canvas, p);
        break;
      case LineIconKind.sunset:
        _sunset(canvas, p);
        break;
      case LineIconKind.moon:
        canvas.drawPath(_crescent(const Offset(12, 12), 8.2), p);
        break;
      case LineIconKind.moonStar:
        canvas.drawPath(_crescent(const Offset(10.5, 13), 7.0), p);
        _sparkle(canvas, p, const Offset(18, 6.2), 3.0);
        _sparkle(canvas, p, const Offset(14.6, 3.6), 1.5);
        break;
      case LineIconKind.cloudSun:
        _cloudSun(canvas, p);
        break;
      case LineIconKind.calendar:
        _calendar(canvas, p);
        break;
    }
    canvas.restore();
  }

  void _rays(Canvas canvas, Paint p, Offset c, double r1, double r2, Iterable<double> degrees) {
    for (final d in degrees) {
      final a = d * math.pi / 180;
      canvas.drawLine(c + Offset(math.cos(a), math.sin(a)) * r1, c + Offset(math.cos(a), math.sin(a)) * r2, p);
    }
  }

  void _sun(Canvas canvas, Paint p, Offset c, double r, double r1, double r2) {
    canvas.drawCircle(c, r, p);
    _rays(canvas, p, c, r1, r2, [for (var i = 0; i < 8; i++) i * 45.0]);
  }

  void _sunrise(Canvas canvas, Paint p) {
    // আধা-বৃত্ত + দিগন্ত-রেখা + ওপরে পাঁচটি রশ্মি
    const c = Offset(12, 16.5);
    canvas.drawArc(Rect.fromCircle(center: c, radius: 5.2), math.pi, math.pi, false, p);
    canvas.drawLine(const Offset(2.5, 16.5), const Offset(21.5, 16.5), p);
    _rays(canvas, p, c, 8.0, 10.4, const [-162.0, -126.0, -90.0, -54.0, -18.0]);
    canvas.drawLine(const Offset(7, 20.2), const Offset(17, 20.2), p);
  }

  void _sunset(Canvas canvas, Paint p) {
    // গম্বুজ-আধা বৃত্ত, নিচে ক্রমশ ছোট তিনটি রেখা
    const c = Offset(12, 12.8);
    canvas.drawArc(Rect.fromCircle(center: c, radius: 6.6), math.pi, math.pi, false, p);
    canvas.drawLine(const Offset(3.5, 12.8), const Offset(20.5, 12.8), p);
    canvas.drawLine(const Offset(6.5, 16.2), const Offset(17.5, 16.2), p);
    canvas.drawLine(const Offset(9.5, 19.6), const Offset(14.5, 19.6), p);
  }

  Path _crescent(Offset c, double r) {
    final outer = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final inner = Path()..addOval(Rect.fromCircle(center: c.translate(r * 0.62, -r * 0.42), radius: r * 0.82));
    return Path.combine(PathOperation.difference, outer, inner);
  }

  void _sparkle(Canvas canvas, Paint p, Offset c, double r) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, p);
  }

  /// সংখ্যা ছাড়া ক্যালেন্ডার: বাঁধাই-রিং, মাথার রেখা ও ছক-বিন্দু
  void _calendar(Canvas canvas, Paint p) {
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(3.5, 5, 20.5, 20.5), const Radius.circular(3.2)), p);
    canvas.drawLine(const Offset(3.5, 9.6), const Offset(20.5, 9.6), p);
    canvas.drawLine(const Offset(8, 3), const Offset(8, 6.6), p);
    canvas.drawLine(const Offset(16, 3), const Offset(16, 6.6), p);
    final dot = Paint()
      ..color = p.color
      ..style = PaintingStyle.fill;
    for (final y in const [13.0, 16.8]) {
      for (final x in const [8.0, 12.0, 16.0]) {
        canvas.drawCircle(Offset(x, y), 0.95, dot);
      }
    }
  }

  void _cloudSun(Canvas canvas, Paint p) {
    // মেঘ = কয়েকটি বৃত্ত+আয়তের union; সূর্য তার পেছনে (মেঘের ভেতরের অংশ বাদ)
    final cloud = Path.combine(
      PathOperation.union,
      Path.combine(
        PathOperation.union,
        Path()..addOval(Rect.fromCircle(center: const Offset(9.2, 16.6), radius: 3.0)),
        Path()..addOval(Rect.fromCircle(center: const Offset(14.2, 14.4), radius: 4.4)),
      ),
      Path.combine(
        PathOperation.union,
        Path()..addOval(Rect.fromCircle(center: const Offset(18.6, 16.8), radius: 2.9)),
        Path()..addRect(const Rect.fromLTRB(9.2, 16.6, 18.6, 19.7)),
      ),
    );
    canvas.save();
    canvas.clipPath(Path.combine(PathOperation.difference, Path()..addRect(const Rect.fromLTWH(-2, -2, 28, 28)), cloud));
    const sc = Offset(8.2, 8.6);
    canvas.drawCircle(sc, 3.4, p);
    _rays(canvas, p, sc, 5.6, 7.6, const [-180.0, -135.0, -90.0, -45.0, 135.0]);
    canvas.restore();
    canvas.drawPath(cloud, p);
  }

  @override
  bool shouldRepaint(covariant _LineIconPainter old) => old.kind != kind || old.color != color;
}
