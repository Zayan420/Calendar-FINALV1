// আকাশের ইফেক্ট: সূর্য ওঠা/ডোবা, চাঁদ, চন্দ্রগ্রহণ, মেঘ, বৃষ্টি, ঝড়-বিদ্যুৎ, কুয়াশা, তুষারপাত।
// লাইভ আবহাওয়া / বাংলা-মাস অনুযায়ী / ম্যানুয়াল — তিন রকমে চলে।
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/moon.dart';
import '../core/panchang.dart';
import '../services/app_state.dart';
import 'moon_icon.dart';
import 'weather_glyphs.dart';

enum SkyCond { clear, partly, cloudy, fog, drizzle, rain, storm, snow }

({String icon, String text}) skyCondLabel(SkyCond c, {bool night = false}) {
  switch (c) {
    case SkyCond.clear:
      return night ? (icon: '🌙', text: 'রাতের আকাশ পরিষ্কার') : (icon: '☀️', text: 'আকাশ পরিষ্কার');
    case SkyCond.partly:
      return (icon: '⛅', text: 'আংশিক মেঘলা');
    case SkyCond.cloudy:
      return (icon: '☁️', text: 'আকাশে মেঘ জমেছে');
    case SkyCond.fog:
      return (icon: '🌫️', text: 'কুয়াশা পড়ছে');
    case SkyCond.drizzle:
      return (icon: '🌦️', text: 'গুঁড়ি গুঁড়ি বৃষ্টি');
    case SkyCond.rain:
      return (icon: '🌧️', text: 'বৃষ্টি হচ্ছে');
    case SkyCond.storm:
      return (icon: '⛈️', text: 'ঝড় উঠেছে — বজ্রসহ বৃষ্টি');
    case SkyCond.snow:
      return (icon: '❄️', text: 'তুষারপাত হচ্ছে');
  }
}

SkyCond condFromCode(int c) {
  if (c >= 95) return SkyCond.storm;
  if (c == 0) return SkyCond.clear;
  if (c == 1 || c == 2) return SkyCond.partly;
  if (c == 3) return SkyCond.cloudy;
  if (c == 45 || c == 48) return SkyCond.fog;
  if (c >= 51 && c <= 57) return SkyCond.drizzle;
  if (c >= 61 && c <= 67) return SkyCond.rain;
  if (c >= 71 && c <= 77) return SkyCond.snow;
  if (c >= 80 && c <= 82) return SkyCond.rain;
  if (c == 85 || c == 86) return SkyCond.snow;
  return SkyCond.cloudy;
}

// ---------- মাস অনুযায়ী আবহাওয়া ----------
const _c = SkyCond.clear, _p = SkyCond.partly, _cl = SkyCond.cloudy, _f = SkyCond.fog;
const _d = SkyCond.drizzle, _r = SkyCond.rain, _st = SkyCond.storm, _sn = SkyCond.snow;

/// বাংলাদেশ: বাংলা মাস (বৈশাখ থেকে চৈত্র)
const _bdPools = <List<SkyCond>>[
  [_c, _st, _c, _p, _st, _c], // বৈশাখ — কালবৈশাখী
  [_c, _p, _st, _c, _r, _p], // জ্যৈষ্ঠ
  [_r, _cl, _r, _st, _r, _d], // আষাঢ়
  [_r, _r, _cl, _d, _st, _r], // শ্রাবণ
  [_r, _cl, _p, _r, _d, _p], // ভাদ্র
  [_p, _c, _cl, _d, _c, _p], // আশ্বিন
  [_c, _p, _c, _f, _c, _p], // কার্তিক
  [_c, _f, _c, _p, _f, _c], // অগ্রহায়ণ
  [_f, _f, _c, _cl, _f, _p], // পৌষ
  [_f, _c, _f, _p, _cl, _c], // মাঘ
  [_c, _p, _c, _cl, _c, _p], // ফাল্গুন
  [_c, _p, _st, _c, _c, _p], // চৈত্র
];

/// শীতপ্রধান দেশ (কানাডা, ইউরোপ ইত্যাদি): ইংরেজি মাস (জানুয়ারি থেকে ডিসেম্বর)
const _coldPools = <List<SkyCond>>[
  [_sn, _cl, _sn, _c, _sn, _p], // জানুয়ারি
  [_sn, _c, _sn, _cl, _sn, _p], // ফেব্রুয়ারি
  [_sn, _r, _cl, _p, _c, _d], // মার্চ
  [_p, _r, _c, _d, _p, _cl], // এপ্রিল
  [_p, _c, _r, _c, _d, _p], // মে
  [_c, _p, _c, _st, _c, _p], // জুন
  [_c, _c, _p, _st, _c, _p], // জুলাই
  [_c, _p, _c, _st, _c, _cl], // আগস্ট
  [_p, _cl, _r, _c, _d, _cl], // সেপ্টেম্বর
  [_cl, _r, _p, _d, _cl, _f], // অক্টোবর
  [_cl, _d, _sn, _f, _cl, _r], // নভেম্বর
  [_sn, _cl, _sn, _c, _sn, _f], // ডিসেম্বর
];

String skyRegionOf(AppState s) {
  if (s.skyRegion != 'auto') return s.skyRegion;
  if (s.countryCode == 'BD' || s.lat.abs() < 30) return 'bd';
  return 'cold';
}

SkyCond monthCond(AppState s, DateTime day) {
  if (skyRegionOf(s) == 'bd') {
    final b = banglaOf(day, s.banglaAdj);
    final pool = _bdPools[(b.m - 1) % 12];
    return pool[(b.d + b.m) % pool.length];
  }
  var mo = day.month;
  if (s.lat < 0) mo = (mo + 5) % 12 + 1; // দক্ষিণ গোলার্ধে ঋতু উল্টো
  final pool = _coldPools[mo - 1];
  return pool[(day.day + mo) % pool.length];
}

// ---------- আকাশের অবস্থা ----------
class SkyParams {
  final double sunPos; // ০–১ = দিনে সূর্যের পথ; বাইরে = দিগন্তের নিচে
  final double moonPos; // ০–১ = চাঁদ আকাশে; বাইরে = দিগন্তের নিচে
  final double glow; // সূর্যোদয়/সূর্যাস্তের লালচে আভা ০–১
  final double twilight; // দিগন্তের নিচে সূর্য কাছাকাছি হলে ০–১
  final double elong; // চাঁদের কলা
  final double eclipse; // চন্দ্রগ্রহণের ধাপ ০–১
  final SkyCond cond;
  final bool snowGround;
  final String? moonNote; // চাঁদ উঠছে / উঠেছে / ডুবছে
  final LunarEclipse? eclipseEv;

  const SkyParams({
    required this.sunPos,
    required this.moonPos,
    required this.glow,
    required this.twilight,
    required this.elong,
    required this.eclipse,
    required this.cond,
    this.snowGround = false,
    this.moonNote,
    this.eclipseEv,
  });

  bool get sunUp => sunPos >= 0 && sunPos <= 1;
  bool get isNight => !sunUp;

  double get dayAmt =>
      sunUp ? (math.sin(math.pi * sunPos) * 3).clamp(0.0, 1.0).toDouble() : twilight * 0.3;

  double get cover => switch (cond) {
        SkyCond.clear => 0.0,
        SkyCond.partly => 0.2,
        SkyCond.cloudy => 0.55,
        SkyCond.fog => 0.45,
        SkyCond.drizzle => 0.6,
        SkyCond.rain => 0.72,
        SkyCond.storm => 0.88,
        SkyCond.snow => 0.5,
      };

  /// "প্রিভিউ" পর্দার জন্য: দিনের একটি ধাপ বেছে
  static SkyParams preview(SkyCond c, String phase, {bool snowGround = false}) {
    double sun = 0.5, moon = -1, glow = 0, tw = 0, elong = 150, ecl = 0;
    switch (phase) {
      case 'dawn':
        sun = -0.03; tw = 0.8; glow = 0.7; moon = 0.8;
        break;
      case 'sunrise':
        sun = 0.02; glow = 1;
        break;
      case 'morning':
        sun = 0.2;
        break;
      case 'noon':
        sun = 0.5;
        break;
      case 'afternoon':
        sun = 0.78;
        break;
      case 'sunset':
        sun = 0.97; glow = 1;
        break;
      case 'dusk':
        sun = -0.03; tw = 0.8; glow = 0.7; moon = 0.1;
        break;
      case 'night':
        sun = -1; moon = 0.45;
        break;
      case 'eclipse':
        sun = -1; moon = 0.5; elong = 180; ecl = 1;
        break;
    }
    return SkyParams(
      sunPos: sun,
      moonPos: moon,
      glow: glow,
      twilight: tw,
      elong: elong,
      eclipse: ecl,
      cond: c,
      snowGround: snowGround || c == SkyCond.snow,
    );
  }
}

/// এখনকার (স্থানীয় সময়ে) আকাশের অবস্থা
SkyParams skyParamsNow(AppState s) {
  final nowUtc = DateTime.now().toUtc();
  final now = s.nowAtPlace();
  final day = dayOnly(now);
  final pr = s.prayerOn(day);
  final nowMin = now.hour * 60 + now.minute + now.second / 60.0;
  final sr = (pr.sunrise.hour * 60 + pr.sunrise.minute).toDouble();
  final ss = (pr.maghrib.hour * 60 + pr.maghrib.minute).toDouble();

  double sunPos;
  if (nowMin >= sr && nowMin <= ss) {
    sunPos = (nowMin - sr) / math.max(1.0, ss - sr);
  } else {
    final dist = nowMin < sr ? sr - nowMin : nowMin - ss;
    sunPos = -(dist / math.max(1.0, ss - sr)) - 0.001;
  }
  final d = math.min((nowMin - sr).abs(), (nowMin - ss).abs());
  final glow = (1 - d / 55).clamp(0.0, 1.0).toDouble();
  final tw = sunPos < 0 ? (1 - d / 50).clamp(0.0, 1.0).toDouble() : 0.0;

  // চাঁদ: উদয় ≈ সূর্যোদয় + (কলা/৩৬০) × ২৪ ঘণ্টা (আনুমানিক, ±১ ঘণ্টা)
  final elong = moonElongation(nowUtc);
  final riseMin = (sr + elong / 360 * 1440) % 1440;
  final dt = (nowMin - riseMin + 1440) % 1440;
  const span = 745.0;
  var moonPos = dt <= span ? dt / span : -1.0;
  String? note;
  if (dt <= 15 || dt >= 1440 - 15) {
    note = 'চাঁদ উঠছে';
  } else if (dt <= 90) {
    note = 'চাঁদ উঠেছে';
  } else if (dt >= span - 20 && dt <= span + 10) {
    note = 'চাঁদ ডুবছে';
  }

  // চন্দ্রগ্রহণ
  double ecl = 0;
  LunarEclipse? ev;
  if (s.eclipseEffect) {
    for (final e in lunarEclipses) {
      final st = e.stageAt(nowUtc);
      if (st > 0) {
        ecl = st;
        ev = e;
        break;
      }
    }
  }
  if (ecl > 0 && (moonPos < 0 || moonPos > 1)) moonPos = 0.5;

  // আবহাওয়ার ধরন
  SkyCond cond;
  if (s.skyMode == 2) {
    cond = SkyCond.values[math.min(math.max(s.skyManual, 0), SkyCond.values.length - 1)];
  } else if (s.skyMode == 0 && s.showWeather && s.weather != null) {
    cond = condFromCode(s.weather!.nowCode);
  } else {
    cond = monthCond(s, day);
  }

  return SkyParams(
    sunPos: sunPos,
    moonPos: moonPos,
    glow: glow,
    twilight: tw,
    elong: elong,
    eclipse: ecl,
    cond: cond,
    snowGround: cond == SkyCond.snow,
    moonNote: note,
    eclipseEv: ev,
  );
}

/// আজ (স্থানীয় তারিখে) চন্দ্রগ্রহণ আছে কি?
LunarEclipse? eclipseToday(AppState s) {
  final today = dayOnly(s.nowAtPlace());
  for (final e in lunarEclipses) {
    final wall = e.peak.add(Duration(minutes: (s.tzHoursFor(e.peak) * 60).round()));
    if (dayOnly(wall) == today) return e;
  }
  return null;
}

// ---------- ছবি আঁকা ----------
double _rnd(int i, int k) {
  final x = math.sin(i * 12.9898 + k * 78.233) * 43758.5453;
  return x - x.floor();
}

class SkyScene extends StatefulWidget {
  final SkyParams params;
  final bool ground; // false হলে সাধারণ পাহাড়/মাঠ আঁকা হয় না (ঋতু-দৃশ্য আলাদা বসে)
  const SkyScene({super.key, required this.params, this.ground = true});
  @override
  State<SkyScene> createState() => _SkySceneState();
}

class _SkySceneState extends State<SkyScene> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl =
      AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(painter: _SkyPainter(widget.params, _ctl, widget.ground), size: Size.infinite),
    );
  }
}

class _SkyPainter extends CustomPainter {
  final SkyParams p;
  final Animation<double> t;
  final bool ground;
  _SkyPainter(this.p, this.t, this.ground) : super(repaint: t);

  Offset _arc(double pos, double w, double horizon) => Offset(
        w * (0.1 + 0.8 * pos),
        horizon - math.sin(math.pi * pos) * horizon * 0.66,
      );

  void _cloud(Canvas canvas, Offset c, double s, Color col) {
    final paint = Paint()..color = col;
    canvas.drawOval(Rect.fromCenter(center: c, width: 74 * s, height: 28 * s), paint);
    canvas.drawCircle(c + Offset(-18 * s, -9 * s), 15 * s, paint);
    canvas.drawCircle(c + Offset(5 * s, -15 * s), 19 * s, paint);
    canvas.drawCircle(c + Offset(26 * s, -6 * s), 13 * s, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final tt = t.value;
    final horizon = h * 0.80;
    final rect = Offset.zero & size;
    final nightF = 1 - p.dayAmt;
    final cover = p.cover;

    // ---- আকাশের গ্রেডিয়েন্ট ----
    var top = Color.lerp(const Color(0xFF040A1E), const Color(0xFF2C7BD6), p.dayAmt)!;
    var bot = Color.lerp(const Color(0xFF17254D), const Color(0xFF8FD0F5), p.dayAmt)!;
    top = Color.lerp(top, const Color(0xFF5A4A8E), p.glow * 0.55)!;
    bot = Color.lerp(bot, const Color(0xFFFF8A3D), p.glow * 0.85)!;
    final gray = Color.lerp(const Color(0xFF1B2330), const Color(0xFF7C8896), p.dayAmt)!;
    top = Color.lerp(top, gray, cover)!;
    bot = Color.lerp(bot, Color.lerp(gray, Colors.white, 0.15)!, cover * 0.8)!;
    if (p.eclipse > 0.3) {
      top = Color.lerp(top, const Color(0xFF05060F), 0.5)!;
      bot = Color.lerp(bot, const Color(0xFF0B1030), 0.5)!;
    }
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bot],
        ).createShader(rect),
    );

    // ---- তারা ----
    if (p.dayAmt < 0.6 && cover < 0.7) {
      final a = (1 - p.dayAmt / 0.6) * (1 - cover);
      final sp = Paint();
      for (var i = 0; i < 46; i++) {
        final tw = 0.6 + 0.4 * math.sin(2 * math.pi * (tt * 15 + _rnd(i, 5)));
        sp.color = Colors.white.withAlpha((230 * a * tw).round().clamp(0, 255).toInt());
        canvas.drawCircle(Offset(_rnd(i, 1) * w, _rnd(i, 2) * horizon * 0.8), 0.6 + _rnd(i, 3) * 1.1, sp);
      }
    }

    // ---- সূর্য ----
    if (p.sunPos > -0.07 && p.sunPos < 1.07) {
      final c = _arc(p.sunPos, w, horizon);
      final vis = (1 - cover * 0.9).clamp(0.08, 1.0).toDouble();
      final col = Color.lerp(const Color(0xFFFFE27A), const Color(0xFFFF5A1F), p.glow)!;
      final r = 20 + p.glow * 8;
      final gr = Rect.fromCircle(center: c, radius: r * 3.4);
      canvas.drawCircle(
        c,
        r * 3.4,
        Paint()
          ..shader = RadialGradient(colors: [
            col.withAlpha((140 * vis).round()),
            col.withAlpha(0),
          ]).createShader(gr),
      );
      if (cover < 0.3) {
        final rp = Paint()
          ..color = col.withAlpha((120 * vis).round())
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        final rot = tt * 2 * math.pi * 2;
        for (var i = 0; i < 12; i++) {
          final ang = rot + i * math.pi / 6;
          canvas.drawLine(
            c + Offset(math.cos(ang), math.sin(ang)) * (r + 5),
            c + Offset(math.cos(ang), math.sin(ang)) * (r + 12 + (i.isEven ? 5 : 0)),
            rp,
          );
        }
      }
      canvas.drawCircle(c, r, Paint()..color = col.withAlpha((255 * vis).round()));
    }

    // ---- চাঁদ ও চন্দ্রগ্রহণ ----
    if (p.moonPos > -0.07 && p.moonPos < 1.07) {
      final c = _arc(p.moonPos, w, horizon);
      final r = p.eclipse > 0 ? 19.0 : 15.0;
      final faint = p.dayAmt > 0.6 ? 0.35 : 1.0;
      final vis = (faint * (1 - cover * 0.8)).clamp(0.1, 1.0).toDouble();
      final haloCol = p.eclipse > 0 ? const Color(0xFFD9442B) : const Color(0xFFFFE9B0);
      final gr = Rect.fromCircle(center: c, radius: r * 3);
      canvas.drawCircle(
        c,
        r * 3,
        Paint()
          ..shader = RadialGradient(colors: [
            haloCol.withAlpha((70 * vis * (p.eclipse > 0 ? 1 : (1 - p.dayAmt))).round()),
            haloCol.withAlpha(0),
          ]).createShader(gr),
      );
      canvas.save();
      canvas.translate(c.dx - r, c.dy - r);
      MoonPainter(
        p.eclipse > 0 ? 180 : p.elong,
        const Color(0xFFFFE9B0).withAlpha((255 * vis).round()),
        const Color(0xFF2B3140).withAlpha((200 * vis).round()),
      ).paint(canvas, Size(r * 2, r * 2));
      canvas.restore();
      if (p.eclipse > 0) {
        canvas.save();
        canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
        final off = r * 2.2 * (1 - p.eclipse);
        canvas.drawCircle(Offset(c.dx - off, c.dy), r * 1.05,
            Paint()..color = const Color(0xFF2A0804).withAlpha(215));
        canvas.drawRect(Rect.fromCircle(center: c, radius: r),
            Paint()..color = const Color(0xFFB3261E).withAlpha((150 * p.eclipse).round()));
        canvas.restore();
      }
    }

    // ---- মেঘ ----
    final nCloud = switch (p.cond) {
      SkyCond.clear => 0,
      SkyCond.partly => 3,
      SkyCond.cloudy => 7,
      SkyCond.fog => 2,
      SkyCond.drizzle => 6,
      SkyCond.rain => 8,
      SkyCond.storm => 9,
      SkyCond.snow => 6,
    };
    final dark = switch (p.cond) {
      SkyCond.rain => 0.55,
      SkyCond.storm => 0.85,
      SkyCond.drizzle => 0.35,
      SkyCond.cloudy => 0.2,
      _ => 0.0,
    };
    var cloudCol = Color.lerp(Colors.white, const Color(0xFF3F4A59), dark)!;
    cloudCol = Color.lerp(cloudCol, const Color(0xFF39445C), nightF * 0.7)!;
    cloudCol = cloudCol.withAlpha(p.cond == SkyCond.storm ? 245 : 225);
    for (var i = 0; i < nCloud; i++) {
      final k = 1 + (_rnd(i, 7) * 3).floor();
      final u = (_rnd(i, 1) + tt * k) % 1.0;
      final x = (u * 1.5 - 0.25) * w;
      final y = h * (0.07 + _rnd(i, 2) * 0.33);
      _cloud(canvas, Offset(x, y), 0.9 + _rnd(i, 4) * 1.0, cloudCol);
    }

    // ---- বৃষ্টি ----
    if (p.cond == SkyCond.drizzle || p.cond == SkyCond.rain || p.cond == SkyCond.storm) {
      final storm = p.cond == SkyCond.storm;
      final drizzle = p.cond == SkyCond.drizzle;
      final n = storm ? 120 : (drizzle ? 38 : 85);
      final len = drizzle ? 8.0 : 15.0;
      final slant = storm ? 9.0 : 3.5;
      final rp = Paint()
        ..color = const Color(0xFFCFE6FF).withAlpha(drizzle ? 110 : 160)
        ..strokeWidth = drizzle ? 1.0 : 1.4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < n; i++) {
        final k = 30 + (i % 3) * 5;
        final y = ((_rnd(i, 2) + tt * k) % 1.0) * horizon;
        final x = _rnd(i, 1) * w * 1.1 - (y / horizon) * 24;
        canvas.drawLine(Offset(x, y), Offset(x - slant, y + len), rp);
      }
    }

    // ---- তুষারপাত ----
    if (p.cond == SkyCond.snow) {
      final sp = Paint()..color = Colors.white.withAlpha(225);
      for (var i = 0; i < 55; i++) {
        final x = _rnd(i, 1) * w + math.sin(2 * math.pi * (tt * (15 + i % 4) + _rnd(i, 3))) * 10;
        final y = ((_rnd(i, 2) + tt * (6 + i % 3)) % 1.0) * h * 0.96;
        canvas.drawCircle(Offset(x, y), 1.4 + _rnd(i, 4) * 2.2, sp);
      }
    }

    // ---- পাহাড়/মাঠ (সূর্য এর পেছনে ডুবে যায়) ----
    var ground = p.snowGround ? const Color(0xFFE7EEF6) : const Color(0xFF2E7D4F);
    ground = Color.lerp(ground, const Color(0xFF08111F), nightF * (p.snowGround ? 0.55 : 0.78))!;
    ground = Color.lerp(ground, const Color(0xFF3A1D2A), p.glow * 0.3)!;
    void hill(double base, double amp, double phase, Color col) {
      final path = Path()
        ..moveTo(0, h)
        ..lineTo(0, base);
      for (double x = 0; x <= w + 8; x += 8) {
        path.lineTo(x, base - amp * (0.5 + 0.5 * math.sin(x / w * 2 * math.pi * 1.3 + phase)));
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(path, Paint()..color = col);
    }

    if (this.ground) {
      hill(horizon + 4, 20, 0.6, Color.lerp(ground, Colors.black, 0.18)!);
      hill(horizon + 22, 16, 2.4, ground);
    }

    // ---- কুয়াশা ----
    if (p.cond == SkyCond.fog) {
      for (var j = 0; j < 3; j++) {
        final y = horizon * (0.38 + 0.22 * j) + math.sin(2 * math.pi * (tt * 2 + j / 3)) * 8;
        final br = Rect.fromLTRB(0, y - 40, w, y + 40);
        canvas.drawRect(
          br,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withAlpha(0),
                Colors.white.withAlpha(105),
                Colors.white.withAlpha(0),
              ],
            ).createShader(br),
        );
      }
    }

    // ---- বজ্রপাত ----
    if (p.cond == SkyCond.storm) {
      final c = (tt * 9) % 1.0;
      double flash = 0;
      if (c < 0.02) {
        flash = 1;
      } else if (c > 0.04 && c < 0.06) {
        flash = 0.55;
      }
      if (flash > 0) {
        if (flash > 0.9) {
          final seed = (tt * 9).floor();
          var cx = w * (0.2 + _rnd(seed, 3) * 0.6);
          var cy = h * 0.12;
          final path = Path()..moveTo(cx, cy);
          for (var i = 0; i < 6; i++) {
            cx += (i.isEven ? -1 : 1) * (10 + _rnd(i + seed, 9) * 14);
            cy += h * 0.085;
            path.lineTo(cx, cy);
          }
          canvas.drawPath(
            path,
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.6,
          );
        }
        canvas.drawRect(rect, Paint()..color = Colors.white.withAlpha((95 * flash).round()));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SkyPainter old) => old.p != p;
}

// ---------- প্রিভিউ পর্দা ----------
class SkyPreviewScreen extends StatefulWidget {
  const SkyPreviewScreen({super.key});
  @override
  State<SkyPreviewScreen> createState() => _SkyPreviewScreenState();
}

class _SkyPreviewScreenState extends State<SkyPreviewScreen> {
  SkyCond cond = SkyCond.clear;
  String phase = 'noon';

  static const phases = <String, String>{
    'dawn': '🌙 ভোর',
    'sunrise': '☀️ সূর্য উঠছে',
    'morning': '🌤️ সকাল',
    'noon': '☀️ দুপুর',
    'afternoon': '🌞 বিকাল',
    'sunset': '⛅ সূর্য ডুবছে',
    'dusk': '🌙 সন্ধ্যা',
    'night': '🌙 রাত',
    'eclipse': '🌑 চন্দ্রগ্রহণ',
  };

  bool _panel = true; // নিচের বাছাই-প্যানেল দেখানো/লুকানো (দৃশ্যে ট্যাপ করলে বদলায়)

  @override
  Widget build(BuildContext context) {
    final isNight = phase == 'night' || phase == 'eclipse';
    final lab = skyCondLabel(cond, night: isNight);
    final bottomPad = MediaQuery.of(context).padding.bottom;
    Widget title(String s) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Text(s, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
        );
    Widget chipStyle(Widget child, bool sel, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: sel ? Colors.white.withAlpha(235) : Colors.white.withAlpha(36),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withAlpha(sel ? 255 : 70)),
              ),
              child: DefaultTextStyle(
                style: TextStyle(color: sel ? Colors.black87 : Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                child: child,
              ),
            ),
          ),
        );
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('আকাশ ইফেক্ট প্রিভিউ'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: _panel ? 'বাছাই লুকান' : 'বাছাই দেখান',
            onPressed: () => setState(() => _panel = !_panel),
            icon: Icon(_panel ? Icons.fullscreen : Icons.tune),
          ),
        ],
      ),
      body: Stack(
        children: [
          // পুরো স্ক্রিন জুড়ে আকাশ-দৃশ্য
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _panel = !_panel),
              child: SkyScene(params: SkyParams.preview(cond, phase)),
            ),
          ),
          // ওপরে হালকা ছায়া যাতে টাইটেল পড়া যায়
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 110,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x66000000), Color(0x00000000)],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              offset: _panel ? Offset.zero : const Offset(0, 1),
              child: Container(
                padding: EdgeInsets.only(bottom: bottomPad + 10, top: 6),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xB3000000)],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 16, bottom: 4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                            color: Colors.black.withAlpha(110), borderRadius: BorderRadius.circular(16)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            WeatherGlyph(cond, size: 20, color: Colors.white, night: isNight),
                            const SizedBox(width: 6),
                            Text(lab.text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    title('দিনের সময়'),
                    SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          for (final e in phases.entries)
                            chipStyle(Text(e.value), phase == e.key, () => setState(() => phase = e.key)),
                        ],
                      ),
                    ),
                    title('আবহাওয়া'),
                    SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          for (final c in SkyCond.values)
                            chipStyle(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  WeatherGlyph(c, size: 20, color: cond == c ? Colors.black87 : Colors.white),
                                  const SizedBox(width: 6),
                                  Text(skyCondLabel(c).text),
                                ],
                              ),
                              cond == c,
                              () => setState(() => cond = c),
                            ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text('দৃশ্যে ট্যাপ করলে বাছাই-প্যানেল লুকায়/ফিরে আসে।',
                          style: TextStyle(color: Colors.white70, fontSize: 11)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
