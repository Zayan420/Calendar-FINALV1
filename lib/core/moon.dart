// চাঁদ ও তিথির হিসাব (অফলাইনে, মধ্যম নির্ভুলতা: সময় ~৫-১০ মিনিটের মধ্যে)।
// তিথি = (চাঁদের দ্রাঘিমা − সূর্যের দ্রাঘিমা) ÷ ১২°
import 'dart:math' as m;

double _s(double x) => m.sin(x * m.pi / 180);
double _jd(DateTime t) => t.toUtc().millisecondsSinceEpoch / 86400000.0 + 2440587.5;

double _tT(DateTime t) => (_jd(t) - 2451545.0) / 36525.0;

/// চাঁদের দ্রাঘিমা (ট্রপিক্যাল, ০–৩৬০°)
double moonLongitude(DateTime t) {
  final T = _tT(t);
  final D = 297.8501921 + 445267.1114034 * T;
  final M = 357.5291092 + 35999.0502909 * T;
  final Mp = 134.9633964 + 477198.8675055 * T;
  final F = 93.2720950 + 483202.0175233 * T;
  final Lp = 218.3164477 + 481267.88123421 * T;
  final moon = Lp +
      6.288774 * _s(Mp) +
      1.274027 * _s(2 * D - Mp) +
      0.658314 * _s(2 * D) +
      0.213618 * _s(2 * Mp) -
      0.185116 * _s(M) -
      0.114332 * _s(2 * F) +
      0.058793 * _s(2 * D - 2 * Mp) +
      0.057066 * _s(2 * D - M - Mp) +
      0.053322 * _s(2 * D + Mp) +
      0.045758 * _s(2 * D - M) -
      0.040923 * _s(M - Mp) -
      0.034720 * _s(D) -
      0.030383 * _s(M + Mp) +
      0.015327 * _s(2 * D - 2 * F);
  return ((moon % 360) + 360) % 360;
}

/// সূর্যের দ্রাঘিমা (ট্রপিক্যাল, ০–৩৬০°)
double sunLongitude(DateTime t) {
  final T = _tT(t);
  final L0 = 280.46646 + 36000.76983 * T;
  final Ms = 357.52911 + 35999.05029 * T;
  final C = (1.914602 - 0.004817 * T) * _s(Ms) + 0.019993 * _s(2 * Ms) + 0.000289 * _s(3 * Ms);
  return (((L0 + C) % 360) + 360) % 360;
}

/// লাহিড়ি অয়নাংশ (আনুমানিক, ডিগ্রি) — নক্ষত্র ও যোগ হিসাবে লাগে
double lahiriAyanamsa(DateTime t) => 23.853 + 0.013969 * ((_jd(t) - 2451545.0) / 365.25);

/// চাঁদ-সূর্যের কৌণিক দূরত্ব (০–৩৬০°)। ০ = অমাবস্যা, ১৮০ = পূর্ণিমা
double moonElongation(DateTime t) =>
    (((moonLongitude(t) - sunLongitude(t)) % 360) + 360) % 360;

/// ১–৩০ (১–১৫ শুক্ল, ১৬–৩০ কৃষ্ণ)
int tithiNumber(DateTime t) => (moonElongation(t) / 12).floor() + 1;

/// বর্তমান তিথির কত অংশ পার হয়েছে (০–১)
double tithiProgress(DateTime t) => (moonElongation(t) % 12) / 12;

/// বর্তমান তিথি কখন শেষ হবে
DateTime tithiEnd(DateTime t) {
  final e = moonElongation(t);
  final target = (e / 12).floor() * 12 + 12.0;
  double diff(DateTime x) {
    final d = moonElongation(x) - target;
    return (((d + 180) % 360) + 360) % 360 - 180;
  }

  var a = t;
  const step = Duration(minutes: 30);
  for (var i = 0; i < 120; i++) {
    final b = a.add(step);
    if (diff(b) >= 0) {
      var lo = a, hi = b;
      for (var k = 0; k < 30; k++) {
        final mid = lo.add(Duration(milliseconds: hi.difference(lo).inMilliseconds ~/ 2));
        if (diff(mid) < 0) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      return hi;
    }
    a = b;
  }
  return a;
}

const _tithiNames = [
  'প্রতিপদ', 'দ্বিতীয়া', 'তৃতীয়া', 'চতুর্থী', 'পঞ্চমী', 'ষষ্ঠী', 'সপ্তমী', 'অষ্টমী',
  'নবমী', 'দশমী', 'একাদশী', 'দ্বাদশী', 'ত্রয়োদশী', 'চতুর্দশী'
];

String tithiName(int n) {
  if (n == 15) return 'পূর্ণিমা';
  if (n == 30) return 'অমাবস্যা';
  return _tithiNames[(n - 1) % 15];
}

String pakshaName(int n) => n <= 15 ? 'শুক্ল' : 'কৃষ্ণ';

/// দিনের চিহ্ন: পূর্ণিমা/অমাবস্যা/একাদশী, নইলে null
String? lunarMarkOf(int n) {
  if (n == 15) return 'পূর্ণিমা';
  if (n == 30) return 'অমাবস্যা';
  if (n == 11 || n == 26) return 'একাদশী';
  return null;
}
