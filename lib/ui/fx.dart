// ক্যালেন্ডারভেদে ইফেক্ট: বাংলা (ঋতু/উৎসব), ইংরেজি (ঋতু/ছুটির দিন), আরবি (চাঁদ-তারা, রমজান, ঈদ)
// — সবই এই একটি পেইন্টারে।
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../services/app_state.dart';

double _r(int i, int k) {
  final x = math.sin(i * 12.9898 + k * 78.233) * 43758.5453;
  return x - x.floor();
}

class FxSpec {
  final Set<String> layers;
  final Color top, bottom, accent;
  final List<Color> palette; // পাপড়ি/কনফেটির রঙ
  final String? label;
  final List<String> emojis; // ভাসমান/পড়ন্ত ইমোজি (🎂 🎈 🐄 ...)
  final String emojiMode; // rise | fall | walk | float
  const FxSpec(
    this.layers, {
    required this.top,
    required this.bottom,
    this.accent = const Color(0xFFE53935),
    this.palette = const [Color(0xFFE53935), Color(0xFFFFB300), Color(0xFF43A047), Color(0xFF1E88E5), Color(0xFFD81B60)],
    this.label,
    this.emojis = const [],
    this.emojiMode = 'float',
  });
}

bool _has(String names, List<String> keys) => keys.any((k) => names.contains(k));

FxSpec fxFor(CalKind kind, DateTime date) {
  final s = appState;
  final info = s.info(date);
  final names = info.holidays.map((h) => h.name).join(' ');
  final label = info.holidays.isEmpty ? null : info.holidays.first.name;

  switch (kind) {
    case CalKind.bangla:
      {
        final b = info.bn;
        // উৎসব
        if (_has(names, ['ঈদ'])) {
          return FxSpec({'stars', 'crescent', 'fireworks'},
              top: const Color(0xFF0B2B26), bottom: const Color(0xFF1B5E4F), label: label);
        }
        if (b.m == 1 && b.d == 1) {
          return FxSpec({'sun', 'confetti', 'clouds'},
              top: const Color(0xFFD32F2F), bottom: const Color(0xFFFFE0B2),
              palette: const [Color(0xFFE53935), Color(0xFFFFFFFF), Color(0xFFFFB300), Color(0xFF43A047)],
              label: label ?? 'পহেলা বৈশাখ');
        }
        if (_has(names, ['দুর্গা', 'বিজয়া', 'লক্ষ্মী', 'শ্যামা', 'কালী', 'সরস্বতী', 'জন্মাষ্টমী', 'দীপাবলি'])) {
          return FxSpec({'diyas', 'confetti', 'stars'},
              top: const Color(0xFF4A148C), bottom: const Color(0xFFFF7043),
              palette: const [Color(0xFFFFB300), Color(0xFFFF7043), Color(0xFFE53935), Color(0xFFFFFFFF)],
              label: label);
        }
        if (_has(names, ['বিজয় দিবস', 'স্বাধীনতা'])) {
          return FxSpec({'confetti', 'clouds'},
              top: const Color(0xFF006A4E), bottom: const Color(0xFF2E7D32),
              palette: const [Color(0xFFF42A41), Color(0xFFFFFFFF), Color(0xFF006A4E)], label: label);
        }
        if (_has(names, ['শহীদ', 'ভাষা'])) {
          return FxSpec({'petals', 'candles', 'stars'},
              top: const Color(0xFF111111), bottom: const Color(0xFF3E2723),
              palette: const [Color(0xFFE53935), Color(0xFFFFFFFF), Color(0xFFB71C1C)], label: label);
        }
        // ঋতু: গ্রীষ্ম(১-২) বর্ষা(৩-৪) শরৎ(৫-৬) হেমন্ত(৭-৮) শীত(৯-১০) বসন্ত(১১-১২)
        switch (b.m) {
          case 1:
          case 2:
            return FxSpec({'sun', 'clouds', if (b.m == 1 && date.day % 3 == 0) 'storm'},
                top: const Color(0xFF1E88E5), bottom: const Color(0xFFFFCC80), label: label);
          case 3:
          case 4:
            return FxSpec({'rain', 'clouds'},
                top: const Color(0xFF37474F), bottom: const Color(0xFF78909C), label: label);
          case 5:
          case 6:
            return FxSpec({'kash', 'clouds', 'sun'},
                top: const Color(0xFF42A5F5), bottom: const Color(0xFFE3F2FD), label: label);
          case 7:
          case 8:
            return FxSpec({'leaves', 'fog', 'sun'},
                top: const Color(0xFFFFB74D), bottom: const Color(0xFFFFF3E0), label: label);
          case 9:
          case 10:
            return FxSpec({'fog', 'sun'},
                top: const Color(0xFF78909C), bottom: const Color(0xFFECEFF1), label: label);
          default:
            return FxSpec({'petals', 'sun'},
                top: const Color(0xFFFF8A65), bottom: const Color(0xFFFFF176),
                palette: const [Color(0xFFE53935), Color(0xFFFF7043), Color(0xFFFFCA28)], label: label);
        }
      }
    case CalKind.english:
      {
        final m = date.month, d = date.day;
        if ((m == 1 && d == 1) || (m == 12 && d == 31)) {
          return FxSpec({'stars', 'fireworks'},
              top: const Color(0xFF050B1F), bottom: const Color(0xFF1A237E), label: label ?? 'New Year');
        }
        if (m == 2 && d == 14) {
          return FxSpec({'hearts'},
              top: const Color(0xFFAD1457), bottom: const Color(0xFFF8BBD0), label: label ?? "Valentine's Day");
        }
        if (m == 10 && d == 31) {
          return FxSpec({'stars', 'bats', 'crescent'},
              top: const Color(0xFF1A0033), bottom: const Color(0xFF6A1B9A), label: label ?? 'Halloween');
        }
        if (m == 12 && d == 25) {
          return FxSpec({'snow', 'lanterns'},
              top: const Color(0xFF0D3B2E), bottom: const Color(0xFF8E1B1B), label: label ?? 'Christmas');
        }
        if (m == 12 || m <= 2) {
          return FxSpec({'snow', 'clouds'},
              top: const Color(0xFF5C7C99), bottom: const Color(0xFFE3F2FD), label: label);
        }
        if (m <= 5) {
          return FxSpec({'petals', 'sun', 'clouds'},
              top: const Color(0xFF4FC3F7), bottom: const Color(0xFFE1F5FE),
              palette: const [Color(0xFFF8BBD0), Color(0xFFFFFFFF), Color(0xFFF48FB1)], label: label);
        }
        if (m <= 8) {
          return FxSpec({'sun', 'clouds'},
              top: const Color(0xFF29B6F6), bottom: const Color(0xFFFFF59D), label: label);
        }
        return FxSpec({'leaves', 'clouds'},
            top: const Color(0xFFFFB74D), bottom: const Color(0xFFFFE0B2), label: label);
      }
    case CalKind.hijri:
      {
        final h = info.hj;
        final layers = <String>{'stars', 'crescent'};
        Color top = const Color(0xFF0B2B26), bottom = const Color(0xFF1B5E4F);
        List<Color> pal = const [Color(0xFF66BB6A), Color(0xFFFFFFFF), Color(0xFFFFD54F)];
        if (h.m == 9) layers.add('lanterns'); // রমজান
        if ((h.m == 10 && h.d <= 3) || (h.m == 12 && h.d >= 10 && h.d <= 12)) layers.add('fireworks'); // ঈদ
        if (h.m == 3 && h.d == 12) {
          layers.addAll({'lanterns', 'petals'}); // ১২ রবিউল আউয়াল
        }
        if (h.m == 1 && h.d == 10) {
          layers.add('candles'); // আশুরা
          top = const Color(0xFF101820);
          bottom = const Color(0xFF263238);
        }
        return FxSpec(layers, top: top, bottom: bottom, palette: pal, label: label);
      }
  }
}

class FxScene extends StatefulWidget {
  final FxSpec spec;
  const FxScene({super.key, required this.spec});
  @override
  State<FxScene> createState() => _FxSceneState();
}

class _FxSceneState extends State<FxScene> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 30))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: CustomPaint(painter: FxPainter(widget.spec, _c), size: Size.infinite));
}

class FxPainter extends CustomPainter {
  final FxSpec spec;
  final Animation<double> t;
  FxPainter(this.spec, this.t) : super(repaint: t);

  bool _l(String k) => spec.layers.contains(k);

  Path _heart(Offset c, double s) {
    final p = Path();
    p.moveTo(c.dx, c.dy + s * 0.9);
    p.cubicTo(c.dx - s * 1.6, c.dy - s * 0.2, c.dx - s * 0.7, c.dy - s * 1.3, c.dx, c.dy - s * 0.4);
    p.cubicTo(c.dx + s * 0.7, c.dy - s * 1.3, c.dx + s * 1.6, c.dy - s * 0.2, c.dx, c.dy + s * 0.9);
    p.close();
    return p;
  }

  void _cloud(Canvas canvas, Offset c, double s, Color col) {
    final paint = Paint()..color = col;
    canvas.drawOval(Rect.fromCenter(center: c, width: 74 * s, height: 28 * s), paint);
    canvas.drawCircle(c + Offset(-18 * s, -9 * s), 15 * s, paint);
    canvas.drawCircle(c + Offset(5 * s, -15 * s), 19 * s, paint);
    canvas.drawCircle(c + Offset(26 * s, -6 * s), 13 * s, paint);
  }

  void _flame(Canvas canvas, Offset base, double h, double flick) {
    final path = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(base.dx - h * 0.45, base.dy - h * 0.5, base.dx + flick, base.dy - h)
      ..quadraticBezierTo(base.dx + h * 0.45, base.dy - h * 0.5, base.dx, base.dy)
      ..close();
    canvas.drawCircle(base.translate(0, -h * 0.5), h * 1.2,
        Paint()..color = const Color(0xFFFFB300).withAlpha(45));
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFA000));
    canvas.drawPath(
        Path()
          ..moveTo(base.dx, base.dy)
          ..quadraticBezierTo(base.dx - h * 0.2, base.dy - h * 0.3, base.dx + flick * 0.6, base.dy - h * 0.55)
          ..quadraticBezierTo(base.dx + h * 0.2, base.dy - h * 0.3, base.dx, base.dy)
          ..close(),
        Paint()..color = const Color(0xFFFFF59D));
  }

  static final Map<String, TextPainter> _emojiCache = {};
  TextPainter _emojiTp(String e, double size) {
    final key = '$e@${size.round()}';
    return _emojiCache.putIfAbsent(
        key,
        () => TextPainter(
            text: TextSpan(text: e, style: TextStyle(fontSize: size.roundToDouble())),
            textDirection: TextDirection.ltr)
          ..layout());
  }

  void _emojiLayer(Canvas canvas, double w, double h, double tt) {
    if (spec.emojis.isEmpty) return;
    for (var i = 0; i < 14; i++) {
      final e = spec.emojis[i % spec.emojis.length];
      final size = 18.0 + _r(i, 6) * 14;
      double x, y;
      switch (spec.emojiMode) {
        case 'rise':
          x = _r(i, 1) * w + math.sin(2 * math.pi * (tt * 3 + _r(i, 3))) * 14;
          y = h + 20 - ((_r(i, 2) + tt * (2 + i % 3)) % 1.0) * (h + 60);
          break;
        case 'fall':
          x = _r(i, 1) * w + math.sin(2 * math.pi * (tt * 3 + _r(i, 3))) * 16;
          y = ((_r(i, 2) + tt * (2 + i % 3)) % 1.0) * (h + 40) - 20;
          break;
        case 'walk':
          x = ((_r(i, 1) + tt * (1 + i % 2)) % 1.0 * 1.2 - 0.1) * w;
          y = h * 0.74 + (i % 3) * 12 + math.sin(2 * math.pi * (tt * 20 + i)) * 3;
          break;
        default:
          x = _r(i, 1) * w + math.sin(2 * math.pi * (tt * 2 + _r(i, 3))) * 20;
          y = _r(i, 2) * h * 0.8 + math.sin(2 * math.pi * (tt * 3 + _r(i, 4))) * 10;
      }
      final tp = _emojiTp(e, size);
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final tt = t.value;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [spec.top, spec.bottom],
        ).createShader(rect),
    );
    final pal = spec.palette;

    if (_l('stars')) {
      final sp = Paint();
      for (var i = 0; i < 36; i++) {
        final tw = 0.55 + 0.45 * math.sin(2 * math.pi * (tt * 15 + _r(i, 5)));
        sp.color = Colors.white.withAlpha((230 * tw).round().clamp(0, 255).toInt());
        canvas.drawCircle(Offset(_r(i, 1) * w, _r(i, 2) * h * 0.85), 0.6 + _r(i, 3) * 1.2, sp);
      }
    }
    if (_l('crescent')) {
      final c = Offset(w * 0.86, h * 0.3);
      final r = math.min(h * 0.2, 26.0);
      canvas.drawCircle(c, r * 2.4,
          Paint()..shader = RadialGradient(colors: [const Color(0x55FFE9A8), const Color(0x00FFE9A8)]).createShader(Rect.fromCircle(center: c, radius: r * 2.4)));
      final moon = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: c, radius: r)),
        Path()..addOval(Rect.fromCircle(center: c.translate(r * 0.5, -r * 0.2), radius: r * 0.85)),
      );
      canvas.drawPath(moon, Paint()..color = const Color(0xFFFFE9A8));
    }
    if (_l('sun')) {
      final c = Offset(w * 0.86, h * 0.32);
      final r = math.min(h * 0.14, 20.0);
      canvas.drawCircle(c, r * 3.2,
          Paint()..shader = RadialGradient(colors: [const Color(0x99FFE27A), const Color(0x00FFE27A)]).createShader(Rect.fromCircle(center: c, radius: r * 3.2)));
      final rp = Paint()
        ..color = const Color(0x99FFE27A)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      final rot = tt * 2 * math.pi * 2;
      for (var i = 0; i < 12; i++) {
        final a = rot + i * math.pi / 6;
        canvas.drawLine(c + Offset(math.cos(a), math.sin(a)) * (r + 4), c + Offset(math.cos(a), math.sin(a)) * (r + 10), rp);
      }
      canvas.drawCircle(c, r, Paint()..color = const Color(0xFFFFE27A));
    }
    if (_l('clouds')) {
      for (var i = 0; i < 4; i++) {
        final k = 1 + (_r(i, 7) * 3).floor();
        final u = (_r(i, 1) + tt * k) % 1.0;
        _cloud(canvas, Offset((u * 1.5 - 0.25) * w, h * (0.12 + _r(i, 2) * 0.4)), 0.7 + _r(i, 4) * 0.5,
            Colors.white.withAlpha(spec.layers.contains('rain') ? 150 : 205));
      }
    }
    if (_l('fog')) {
      for (var j = 0; j < 3; j++) {
        final y = h * (0.3 + 0.22 * j) + math.sin(2 * math.pi * (tt * 2 + j / 3)) * 6;
        final br = Rect.fromLTRB(0, y - 30, w, y + 30);
        canvas.drawRect(
          br,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white.withAlpha(0), Colors.white.withAlpha(95), Colors.white.withAlpha(0)],
            ).createShader(br),
        );
      }
    }
    if (_l('kash')) {
      final stem = Paint()
        ..color = const Color(0xFFCFD8DC)
        ..strokeWidth = 1.6;
      final head = Paint()..color = Colors.white.withAlpha(235);
      for (var i = 0; i < 30; i++) {
        final x = _r(i, 1) * w;
        final sway = math.sin(2 * math.pi * (tt * 3 + _r(i, 2))) * 6;
        final th = h * (0.2 + _r(i, 3) * 0.25);
        final top = Offset(x + sway, h - th);
        canvas.drawLine(Offset(x, h), top, stem);
        canvas.drawOval(Rect.fromCenter(center: top, width: 7, height: 22), head);
      }
    }
    final storm = _l('storm');
    if (_l('rain') || storm) {
      final n = storm ? 90 : 60;
      final rp = Paint()
        ..color = const Color(0xFFCFE6FF).withAlpha(150)
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < n; i++) {
        final k = 30 + (i % 3) * 5;
        final y = ((_r(i, 2) + tt * k) % 1.0) * h;
        final x = _r(i, 1) * w * 1.1 - (y / h) * 20;
        canvas.drawLine(Offset(x, y), Offset(x - (storm ? 7 : 3), y + 12), rp);
      }
    }
    if (_l('snow')) {
      final sp = Paint()..color = Colors.white.withAlpha(225);
      for (var i = 0; i < 50; i++) {
        final x = _r(i, 1) * w + math.sin(2 * math.pi * (tt * (15 + i % 4) + _r(i, 3))) * 8;
        final y = ((_r(i, 2) + tt * (6 + i % 3)) % 1.0) * h;
        canvas.drawCircle(Offset(x, y), 1.3 + _r(i, 4) * 2, sp);
      }
    }
    if (_l('leaves') || _l('petals')) {
      final leaves = _l('leaves');
      final cols = leaves
          ? const [Color(0xFFE65100), Color(0xFFF9A825), Color(0xFFBF360C), Color(0xFF8D6E63)]
          : pal;
      final n = leaves ? 20 : 26;
      for (var i = 0; i < n; i++) {
        final x = _r(i, 1) * w + math.sin(2 * math.pi * (tt * (4 + i % 3) + _r(i, 3))) * 18;
        final y = ((_r(i, 2) + tt * (2 + i % 3)) % 1.0) * (h + 20) - 10;
        final ang = 2 * math.pi * (tt * (3 + i % 4) + _r(i, 4));
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(ang);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: leaves ? 11 : 8, height: leaves ? 6 : 4.5),
            Paint()..color = cols[i % cols.length].withAlpha(220));
        canvas.restore();
      }
    }
    if (_l('confetti')) {
      for (var i = 0; i < 44; i++) {
        final x = _r(i, 1) * w + math.sin(2 * math.pi * (tt * 5 + _r(i, 3))) * 10;
        final y = ((_r(i, 2) + tt * (4 + i % 4)) % 1.0) * (h + 20) - 10;
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(2 * math.pi * (tt * (5 + i % 5) + _r(i, 4)));
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: 7, height: 3.5),
            Paint()..color = pal[i % pal.length]);
        canvas.restore();
      }
    }
    if (_l('hearts')) {
      for (var i = 0; i < 14; i++) {
        final x = _r(i, 1) * w + math.sin(2 * math.pi * (tt * 3 + _r(i, 3))) * 12;
        final y = h - ((_r(i, 2) + tt * (2 + i % 3)) % 1.0) * (h + 30) + 10;
        final a = (1 - (h - y) / (h + 30)).clamp(0.2, 1.0).toDouble();
        canvas.drawPath(_heart(Offset(x, y), 5 + _r(i, 4) * 7),
            Paint()..color = (i.isEven ? const Color(0xFFE91E63) : const Color(0xFFFF80AB)).withAlpha((230 * a).round()));
      }
    }
    if (_l('bats')) {
      for (var i = 0; i < 3; i++) {
        final u = (_r(i, 1) + tt * (1 + i)) % 1.0;
        final x = (u * 1.3 - 0.15) * w;
        final y = h * (0.2 + 0.15 * i) + math.sin(2 * math.pi * (tt * 6 + i)) * 8;
        final flap = math.sin(2 * math.pi * (tt * 40 + i)) * 5;
        final p = Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x - 9, y - 8 - flap, x - 18, y - 2)
          ..quadraticBezierTo(x - 10, y + 1, x - 6, y + 5)
          ..lineTo(x, y + 2)
          ..lineTo(x + 6, y + 5)
          ..quadraticBezierTo(x + 10, y + 1, x + 18, y - 2)
          ..quadraticBezierTo(x + 9, y - 8 - flap, x, y)
          ..close();
        canvas.drawPath(p, Paint()..color = Colors.black.withAlpha(230));
      }
    }
    if (_l('lanterns')) {
      for (var i = 0; i < 4; i++) {
        final x = w * (0.1 + i * 0.27);
        final len = h * (0.18 + 0.12 * _r(i, 3));
        final sw = math.sin(2 * math.pi * (tt * 3 + i * 0.25)) * 0.12;
        canvas.save();
        canvas.translate(x, 0);
        canvas.rotate(sw);
        canvas.drawLine(Offset.zero, Offset(0, len), Paint()..color = Colors.white54..strokeWidth = 1.2);
        final body = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(0, len + 14), width: 16, height: 26), const Radius.circular(6));
        canvas.drawCircle(Offset(0, len + 14), 26,
            Paint()..shader = RadialGradient(colors: [const Color(0x66FFC107), const Color(0x00FFC107)]).createShader(Rect.fromCircle(center: Offset(0, len + 14), radius: 26)));
        canvas.drawRRect(body, Paint()..color = const Color(0xFFFFB300));
        canvas.drawRRect(body.deflate(4), Paint()..color = const Color(0xFFFFF59D));
        canvas.restore();
      }
    }
    if (_l('diyas')) {
      for (var i = 0; i < 9; i++) {
        final x = w * (0.06 + i * 0.11);
        final y = h - 10 - (i.isEven ? 0 : 6);
        canvas.drawArc(Rect.fromCenter(center: Offset(x, y), width: 22, height: 14), 0, math.pi, true,
            Paint()..color = const Color(0xFF8D4B2B));
        _flame(canvas, Offset(x, y - 6), 14, math.sin(2 * math.pi * (tt * 20 + i * 0.3)) * 2);
      }
    }
    if (_l('candles')) {
      for (var i = 0; i < 6; i++) {
        final x = w * (0.1 + i * 0.16);
        final ch = 22 + _r(i, 1) * 14;
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x - 5, h - ch - 4, 10, ch), const Radius.circular(2)),
            Paint()..color = const Color(0xFFFFF8E1));
        _flame(canvas, Offset(x, h - ch - 4), 14, math.sin(2 * math.pi * (tt * 20 + i * 0.3)) * 2);
      }
    }
    if (_l('fireworks')) {
      for (var i = 0; i < 3; i++) {
        final u = (tt * 3 + i / 3) % 1.0;
        if (u > 0.85) continue;
        final c = Offset(w * (0.2 + 0.3 * i + 0.05 * _r(i, 1)), h * (0.25 + 0.15 * _r(i, 2)));
        final col = pal[i % pal.length];
        final rad = u * math.min(w, h) * 0.38;
        final a = (1 - u / 0.85).clamp(0.0, 1.0).toDouble();
        final p = Paint()
          ..color = col.withAlpha((255 * a).round())
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        for (var k = 0; k < 14; k++) {
          final ang = k * 2 * math.pi / 14;
          final d0 = Offset(math.cos(ang), math.sin(ang));
          canvas.drawLine(c + d0 * (rad * 0.75), c + d0 * rad, p);
        }
      }
    }
    _emojiLayer(canvas, w, h, tt);
  }

  @override
  bool shouldRepaint(covariant FxPainter old) => old.spec != spec;
}
