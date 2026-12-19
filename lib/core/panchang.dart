// পঞ্চাঙ্গের অংশ: তিথি, নক্ষত্র, যোগ, করণ + রাহুকাল ইত্যাদি + চন্দ্র ও সূর্যগ্রহণের তালিকা।
// সব হিসাব অফলাইনে ও আনুমানিক (সময় কয়েক মিনিট এদিক-ওদিক হতে পারে)।
import 'moon.dart';

const _nakshatra = [
  'অশ্বিনী', 'ভরণী', 'কৃত্তিকা', 'রোহিণী', 'মৃগশিরা', 'আর্দ্রা', 'পুনর্বসু', 'পুষ্যা', 'অশ্লেষা',
  'মঘা', 'পূর্বফল্গুনী', 'উত্তরফল্গুনী', 'হস্তা', 'চিত্রা', 'স্বাতী', 'বিশাখা', 'অনুরাধা',
  'জ্যেষ্ঠা', 'মূলা', 'পূর্বাষাঢ়া', 'উত্তরাষাঢ়া', 'শ্রবণা', 'ধনিষ্ঠা', 'শতভিষা',
  'পূর্বভাদ্রপদ', 'উত্তরভাদ্রপদ', 'রেবতী',
];

const _yoga = [
  'বিষ্কম্ভ', 'প্রীতি', 'আয়ুষ্মান', 'সৌভাগ্য', 'শোভন', 'অতিগণ্ড', 'সুকর্মা', 'ধৃতি', 'শূল',
  'গণ্ড', 'বৃদ্ধি', 'ধ্রুব', 'ব্যাঘাত', 'হর্ষণ', 'বজ্র', 'সিদ্ধি', 'ব্যতীপাত', 'বরীয়ান',
  'পরিঘ', 'শিব', 'সিদ্ধ', 'সাধ্য', 'শুভ', 'শুক্ল', 'ব্রহ্ম', 'ইন্দ্র', 'বৈধৃতি',
];

const _karanaRep = ['বব', 'বালব', 'কৌলব', 'তৈতিল', 'গর', 'বণিজ', 'বিষ্টি (ভদ্রা)'];
const _karanaFixed = ['শকুনি', 'চতুষ্পদ', 'নাগ'];

String nakshatraName(int i) => _nakshatra[i % 27];
String yogaName(int i) => _yoga[i % 27];

/// k = ০–৫৯ (অর্ধ-তিথি)
String karanaName(int k) {
  k = k % 60;
  if (k == 0) return 'কিংস্তুঘ্ন';
  if (k >= 57) return _karanaFixed[k - 57];
  return _karanaRep[(k - 1) % 7];
}

const _unit27 = 360 / 27;

double _sidMoon(DateTime t) => (((moonLongitude(t) - lahiriAyanamsa(t)) % 360) + 360) % 360;
double _yogaAngle(DateTime t) =>
    ((((moonLongitude(t) + sunLongitude(t)) - 2 * lahiriAyanamsa(t)) % 360) + 360) % 360;

/// কোণ f(t) পরের "unit" ডিগ্রির সীমা কখন পার হবে (UTC মুহূর্ত)
DateTime angleEnd(DateTime t, double Function(DateTime) f, double unit) {
  final a0 = f(t);
  final target = (a0 / unit).floor() * unit + unit;
  double diff(DateTime x) {
    final d = f(x) - target;
    return (((d + 180) % 360) + 360) % 360 - 180;
  }

  var a = t;
  const step = Duration(minutes: 30);
  for (var i = 0; i < 140; i++) {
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

class PanchangPart {
  final String title; // তিথি / নক্ষত্র / যোগ / করণ
  final String short; // বৃত্তের ভেতরের নাম
  final String nowLabel; // "শুক্ল পক্ষের একাদশী তিথি"
  final String nextLabel; // "শুক্ল দ্বাদশী তিথি"
  final double progress; // ০–১
  final DateTime end; // UTC মুহূর্ত
  const PanchangPart(this.title, this.short, this.nowLabel, this.nextLabel, this.progress, this.end);
}

PanchangPart tithiPart(DateTime t) {
  final n = tithiNumber(t);
  final nx = n % 30 + 1;
  return PanchangPart(
    'তিথি',
    tithiName(n),
    '${pakshaName(n)} পক্ষের ${tithiName(n)} তিথি',
    '${pakshaName(nx)} ${tithiName(nx)} তিথি',
    tithiProgress(t),
    tithiEnd(t),
  );
}

PanchangPart nakshatraPart(DateTime t) {
  final a = _sidMoon(t);
  final i = (a / _unit27).floor();
  return PanchangPart('নক্ষত্র', nakshatraName(i), '${nakshatraName(i)} নক্ষত্র',
      '${nakshatraName(i + 1)} নক্ষত্র', (a % _unit27) / _unit27, angleEnd(t, _sidMoon, _unit27));
}

PanchangPart yogaPart(DateTime t) {
  final a = _yogaAngle(t);
  final i = (a / _unit27).floor();
  return PanchangPart('যোগ', yogaName(i), '${yogaName(i)} যোগ', '${yogaName(i + 1)} যোগ',
      (a % _unit27) / _unit27, angleEnd(t, _yogaAngle, _unit27));
}

PanchangPart karanaPart(DateTime t) {
  final e = moonElongation(t);
  final k = (e / 6).floor();
  return PanchangPart('করণ', karanaName(k), '${karanaName(k)} করণ', '${karanaName(k + 1)} করণ',
      (e % 6) / 6, angleEnd(t, moonElongation, 6));
}

List<PanchangPart> panchangParts(DateTime t) =>
    [tithiPart(t), nakshatraPart(t), yogaPart(t), karanaPart(t)];

/// এক লাইনে: "নক্ষত্র অনুরাধা • যোগ বজ্র • করণ বিষ্টি"
String panchangLine(DateTime t) {
  final n = nakshatraPart(t), y = yogaPart(t), k = karanaPart(t);
  return 'নক্ষত্র ${n.short} • যোগ ${y.short} • করণ ${k.short}';
}

// ---------- চন্দ্রগ্রহণ ----------
enum EclipseType { total, partial, penumbral }

String eclipseTypeName(EclipseType t) => switch (t) {
      EclipseType.total => 'পূর্ণ চন্দ্রগ্রহণ',
      EclipseType.partial => 'আংশিক চন্দ্রগ্রহণ',
      EclipseType.penumbral => 'উপচ্ছায়া চন্দ্রগ্রহণ',
    };

class LunarEclipse {
  final DateTime peak; // UTC, গ্রহণের মধ্যবিন্দু (আনুমানিক)
  final EclipseType type;
  const LunarEclipse(this.peak, this.type);

  /// গ্রহণ চলার সময়ের অর্ধেক (মিনিট) — ইফেক্ট দেখানোর জন্য
  int get halfMin => switch (type) {
        EclipseType.total => 105,
        EclipseType.partial => 85,
        EclipseType.penumbral => 130,
      };

  /// ০ = গ্রহণ নেই, ১ = পূর্ণগ্রাস
  double stageAt(DateTime t) {
    final d = t.difference(peak).inMinutes.abs().toDouble();
    if (d > halfMin) return 0;
    final x = (halfMin - d);
    switch (type) {
      case EclipseType.total:
        return (x / 55).clamp(0.0, 1.0).toDouble();
      case EclipseType.partial:
        return (x / halfMin).clamp(0.0, 1.0).toDouble() * 0.6;
      case EclipseType.penumbral:
        return (x / halfMin).clamp(0.0, 1.0).toDouble() * 0.15;
    }
  }
}

/// আনুমানিক তালিকা (নিজে মিলিয়ে নেবেন; নতুন গ্রহণ এখানে যোগ করা যায়)
final lunarEclipses = <LunarEclipse>[
  LunarEclipse(DateTime.utc(2026, 3, 3, 11, 33), EclipseType.total),
  LunarEclipse(DateTime.utc(2026, 8, 28, 4, 13), EclipseType.partial),
  LunarEclipse(DateTime.utc(2027, 2, 20, 23, 13), EclipseType.penumbral),
  LunarEclipse(DateTime.utc(2027, 7, 18, 16, 3), EclipseType.penumbral),
  LunarEclipse(DateTime.utc(2027, 8, 17, 7, 14), EclipseType.penumbral),
  LunarEclipse(DateTime.utc(2028, 1, 12, 4, 13), EclipseType.partial),
  LunarEclipse(DateTime.utc(2028, 7, 6, 18, 20), EclipseType.partial),
  LunarEclipse(DateTime.utc(2028, 12, 31, 16, 52), EclipseType.total),
];

// ---------- সূর্যগ্রহণ ----------
enum SolarType { total, annular, partial }

String solarTypeName(SolarType t) => switch (t) {
      SolarType.total => 'পূর্ণ সূর্যগ্রহণ',
      SolarType.annular => 'বলয় সূর্যগ্রহণ',
      SolarType.partial => 'আংশিক সূর্যগ্রহণ',
    };

class SolarEclipse {
  final DateTime peak; // UTC, গ্রহণের সর্বোচ্চ মুহূর্ত (আনুমানিক)
  final SolarType type;
  final String region; // যেসব অঞ্চল থেকে মূলত দেখা যায়
  const SolarEclipse(this.peak, this.type, this.region);
}

/// আনুমানিক তালিকা (নিজে মিলিয়ে নেবেন; নতুন গ্রহণ এখানে যোগ করা যায়)
final solarEclipses = <SolarEclipse>[
  SolarEclipse(DateTime.utc(2026, 2, 17, 12, 12), SolarType.annular, 'অ্যান্টার্কটিকা'),
  SolarEclipse(DateTime.utc(2026, 8, 12, 17, 46), SolarType.total, 'আর্কটিক, গ্রিনল্যান্ড, আইসল্যান্ড, স্পেন'),
  SolarEclipse(DateTime.utc(2027, 2, 6, 15, 59), SolarType.annular, 'চিলি, আর্জেন্টিনা, আটলান্টিক মহাসাগর'),
  SolarEclipse(DateTime.utc(2027, 8, 2, 10, 7), SolarType.total, 'স্পেন, উত্তর আফ্রিকা, মিসর, সৌদি আরব, ইয়েমেন, সোমালিয়া'),
  SolarEclipse(DateTime.utc(2028, 1, 26, 15, 8), SolarType.annular, 'ইকুয়েডর, পেরু, ব্রাজিল, সুরিনাম, গায়ানা, স্পেন, পর্তুগাল'),
  SolarEclipse(DateTime.utc(2028, 7, 22, 2, 56), SolarType.total, 'অস্ট্রেলিয়া, নিউজিল্যান্ড'),
];

// ---------- রাহুকাল ইত্যাদি (দিনমানকে ৮ ভাগ করে; রবি = ০) ----------
const rahuPart = [8, 2, 7, 5, 6, 4, 3];
const yamaPart = [5, 4, 3, 2, 1, 7, 6];
const gulikaPart = [7, 6, 5, 4, 3, 2, 1];
