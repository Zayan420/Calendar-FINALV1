// নামাজের সময় (অফলাইনে, সারা বিশ্বের যেকোনো স্থানাঙ্কের জন্য)।
// পদ্ধতি: praytimes.org-এর সূত্র। উচ্চ অক্ষাংশে (যেমন ইউরোপের গ্রীষ্ম) ফজর/ইশা অর্ধরাত্রি-কোণ
// পদ্ধতিতে সমন্বয় হয়।
// ফেরত সময়গুলো "সেই স্থানের ঘড়ির সময়" (UTC-ফ্ল্যাগ দেওয়া DateTime; শুধু hour/minute ব্যবহার করুন)।
import 'dart:math' as m;

double _r(double x) => x * m.pi / 180;
double _d(double x) => x * 180 / m.pi;
double _sin(double x) => m.sin(_r(x));
double _cos(double x) => m.cos(_r(x));
double _tan(double x) => m.tan(_r(x));
double _fix(double a, double b) => a - b * (a / b).floorToDouble();
double _fixh(double a) => _fix(a, 24);

double _julian(int y, int mo, int d) {
  if (mo <= 2) {
    y -= 1;
    mo += 12;
  }
  final a = (y / 100).floor();
  final b = 2 - a + (a / 4).floor();
  return (365.25 * (y + 4716)).floorToDouble() +
      (30.6001 * (mo + 1)).floorToDouble() +
      d +
      b -
      1524.5;
}

({double decl, double eqt}) _sun(double jd) {
  final dd = jd - 2451545.0;
  final g = _fix(357.529 + 0.98560028 * dd, 360);
  final q = _fix(280.459 + 0.98564736 * dd, 360);
  final l = _fix(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g), 360);
  final e = 23.439 - 0.00000036 * dd;
  final ra = _d(m.atan2(_cos(e) * _sin(l), _cos(l))) / 15;
  final eqt = q / 15 - _fixh(ra);
  final decl = _d(m.asin(_sin(e) * _sin(l)));
  return (decl: decl, eqt: eqt);
}

/// হিসাব পদ্ধতি: ফজর কোণ, ইশা কোণ, (ইশা = মাগরিবের কত মিনিট পর; ০ হলে কোণ ব্যবহার হবে)
class PrayerMethod {
  final String id, name;
  final double fajr, isha;
  final int ishaMin;
  const PrayerMethod(this.id, this.name, this.fajr, this.isha, this.ishaMin);
}

const prayerMethods = <String, PrayerMethod>{
  'karachi': PrayerMethod('karachi', 'কারাচি (বাংলাদেশ/পাক-ভারত)', 18, 18, 0),
  'mwl': PrayerMethod('mwl', 'মুসলিম ওয়ার্ল্ড লীগ (ইউরোপ/বিশ্ব)', 18, 17, 0),
  'isna': PrayerMethod('isna', 'ISNA (উত্তর আমেরিকা)', 15, 15, 0),
  'egypt': PrayerMethod('egypt', 'মিশর (আফ্রিকা/লেভান্ট)', 19.5, 17.5, 0),
  'makkah': PrayerMethod('makkah', 'উম্মুল কুরা (সৌদি/উপসাগর)', 18.5, 0, 90),
  'singapore': PrayerMethod('singapore', 'সিঙ্গাপুর/মালয়েশিয়া/ইন্দোনেশিয়া', 20, 18, 0),
};

/// দেশের কোড থেকে প্রচলিত পদ্ধতি; অজানা হলে স্থানাঙ্ক দেখে আন্দাজ
String autoMethodFor(String? cc, double lat, double lon) {
  switch ((cc ?? '').toUpperCase()) {
    case 'BD': case 'PK': case 'IN': case 'AF': case 'LK': case 'NP': case 'MV': case 'BT':
      return 'karachi';
    case 'SA': case 'AE': case 'QA': case 'KW': case 'BH': case 'OM': case 'YE':
      return 'makkah';
    case 'EG': case 'SD': case 'LY': case 'SY': case 'IQ': case 'LB': case 'JO': case 'PS':
    case 'DZ': case 'TN': case 'MA': case 'SO': case 'ET': case 'NG': case 'NE': case 'ML':
      return 'egypt';
    case 'US': case 'CA': case 'MX':
      return 'isna';
    case 'SG': case 'MY': case 'ID': case 'BN': case 'TH': case 'PH':
      return 'singapore';
    case '':
      // দেশ জানা নেই: মোটা হিসাবে অঞ্চল
      if (lon > 60 && lon < 95 && lat > 5 && lat < 38) return 'karachi';
      if (lon < -50) return 'isna';
      return 'mwl';
    default:
      return 'mwl';
  }
}

class PrayerDay {
  final DateTime fajr, sunrise, dhuhr, asr, maghrib, isha;
  final bool friday; // শুক্রবার হলে যোহরের জায়গায় "জুমা"
  const PrayerDay(this.fajr, this.sunrise, this.dhuhr, this.asr, this.maghrib, this.isha, {this.friday = false});

  /// দুপুরের নামাযের নাম: শুক্রবার জুমা, অন্য দিন যোহর
  String get middayName => friday ? 'জুমা' : 'যোহর';

  List<({String name, DateTime time, bool isPrayer})> get list => [
        (name: 'ফজর', time: fajr, isPrayer: true),
        (name: 'সূর্যোদয়', time: sunrise, isPrayer: false),
        (name: middayName, time: dhuhr, isPrayer: true),
        (name: 'আসর', time: asr, isPrayer: true),
        (name: 'মাগরিব', time: maghrib, isPrayer: true),
        (name: 'ইশা', time: isha, isPrayer: true),
      ];
}

/// tzHours: সেই স্থানের UTC offset (ঘণ্টায়, যেমন বাংলাদেশ = 6.0)
/// asrFactor: ২ = হানাফি, ১ = অন্যান্য
PrayerDay prayerFor(
  DateTime date,
  double lat,
  double lng, {
  required double tzHours,
  int asrFactor = 2,
  PrayerMethod method = const PrayerMethod('karachi', '', 18, 18, 0),
}) {
  final jd = _julian(date.year, date.month, date.day) - lng / (15 * 24);

  double mid(double t) => _fixh(12 - _sun(jd + t).eqt);

  double angleTime(double angle, double t, {bool ccw = false}) {
    final s = _sun(jd + t);
    final noon = mid(t);
    final v = (-_sin(angle) - _sin(s.decl) * _sin(lat)) / (_cos(s.decl) * _cos(lat));
    if (v.isNaN || v.abs() > 1) return double.nan;
    final tt = _d(m.acos(v)) / 15;
    return noon + (ccw ? -tt : tt);
  }

  double asrTime(int f, double t) {
    final s = _sun(jd + t);
    final ang = -_d(m.atan(1 / (f + _tan((lat - s.decl).abs()))));
    return angleTime(ang, t);
  }

  const rs = 0.833;
  var fajr = angleTime(method.fajr, 5 / 24, ccw: true);
  final sunrise = angleTime(rs, 6 / 24, ccw: true);
  final dhuhr = mid(12 / 24);
  final asr = asrTime(asrFactor, 13 / 24);
  final sunset = angleTime(rs, 18 / 24);
  var isha = method.ishaMin > 0 ? sunset + method.ishaMin / 60 : angleTime(method.isha, 18 / 24);

  // উচ্চ অক্ষাংশে কোণ না পৌঁছালে অর্ধরাত্রি-কোণ সমন্বয়
  if (!sunrise.isNaN && !sunset.isNaN) {
    final night = _fixh(sunrise - sunset);
    final fd = method.fajr / 60 * night;
    if (fajr.isNaN || _fixh(sunrise - fajr) > fd) fajr = sunrise - fd;
    if (method.ishaMin == 0) {
      final idf = method.isha / 60 * night;
      if (isha.isNaN || _fixh(isha - sunset) > idf) isha = sunset + idf;
    }
  }

  final adj = tzHours - lng / 15;
  DateTime at(double h) {
    if (h.isNaN) return DateTime.utc(date.year, date.month, date.day);
    final mins = (_fixh(h + adj) * 60).round();
    return DateTime.utc(date.year, date.month, date.day).add(Duration(minutes: mins));
  }

  return PrayerDay(at(fajr), at(sunrise), at(dhuhr), at(asr), at(sunset), at(isha),
      friday: date.weekday == DateTime.friday);
}
