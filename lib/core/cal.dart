// তিন ক্যালেন্ডারের রূপান্তর ও সাহায্যকারী ফাংশন।
// সব তারিখ UTC-তে মধ্যরাতে normalize করা (DST সমস্যা এড়াতে)।
import 'package:hijri/hijri_calendar.dart';
import 'names.dart';

enum CalKind { english, bangla, hijri }

enum DigitStyle { bangla, english, arabic }

class YMD {
  final int y, m, d;
  const YMD(this.y, this.m, this.d);
}

DateTime dayOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);
DateTime addDays(DateTime d, int n) => DateTime.utc(d.year, d.month, d.day + n);

String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseYmd(String s) {
  final p = s.split('-');
  return DateTime.utc(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

bool isLeap(int y) => (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;

String digits(Object n, DigitStyle s) {
  final t = n.toString();
  if (s == DigitStyle.english) return t;
  final map = s == DigitStyle.bangla ? '০১২৩৪৫৬৭৮৯' : '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final c in t.codeUnits) {
    if (c >= 48 && c <= 57) {
      b.write(map[c - 48]);
    } else {
      b.writeCharCode(c);
    }
  }
  return b.toString();
}

String fmtMin(int m, DigitStyle s) =>
    '${digits((m ~/ 60).toString().padLeft(2, '0'), s)}:${digits((m % 60).toString().padLeft(2, '0'), s)}';

// ---------- নাম ----------
const gregMonths = [
  'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
  'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'
];
const banglaMonths = [
  'বৈশাখ', 'জ্যৈষ্ঠ', 'আষাঢ়', 'শ্রাবণ', 'ভাদ্র', 'আশ্বিন',
  'কার্তিক', 'অগ্রহায়ণ', 'পৌষ', 'মাঘ', 'ফাল্গুন', 'চৈত্র'
];
const hijriMonths = [
  'مُحَرَّم', 'صَفَر', 'رَبِيع الأوَّل', 'رَبِيع الثاني', 'جُمادى الأولى', 'جُمادى الآخرة',
  'رَجَب', 'شَعْبان', 'رَمَضان', 'شَوَّال', 'ذو القَعدة', 'ذو الحِجَّة'
];
const weekdaysFull = [
  'রবিবার', 'সোমবার', 'মঙ্গলবার', 'বুধবার', 'বৃহস্পতিবার', 'শুক্রবার', 'শনিবার'
];
const weekdaysShort = ['রবি', 'সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র', 'শনি'];

/// রবি = 0 ... শনি = 6
int sunIdx(DateTime d) => d.weekday % 7;

String kindLabel(CalKind k) {
  switch (k) {
    case CalKind.english:
      return 'ইংরেজি';
    case CalKind.bangla:
      return 'বাংলা';
    case CalKind.hijri:
      return 'আরবি';
  }
}

String monthName(CalKind k, int m) => monthNameL(k, m, partLangResolver(k, 1));

// ---------- রূপান্তর ----------

/// বাংলাদেশের সংশোধিত বাংলা পঞ্জিকা:
/// ১ বৈশাখ = ১৪ এপ্রিল; প্রথম ৫ মাস ৩১ দিন; পরের মাসগুলো ৩০ দিন;
/// ফাল্গুন ৩০ দিন (লিপ ইয়ারে ৩১); চৈত্র ৩০ দিন।
/// adj = দিন সমন্বয় (সেটিংস থেকে)।
YMD banglaOf(DateTime g, [int adj = 0]) {
  final x = addDays(dayOnly(g), adj);
  var gy = x.year;
  var start = DateTime.utc(gy, 4, 14);
  if (x.isBefore(start)) {
    gy -= 1;
    start = DateTime.utc(gy, 4, 14);
  }
  var idx = x.difference(start).inDays;
  final lens = [31, 31, 31, 31, 31, 30, 30, 30, 30, 30, isLeap(gy + 1) ? 31 : 30, 30];
  var m = 0;
  while (m < 11 && idx >= lens[m]) {
    idx -= lens[m];
    m++;
  }
  return YMD(gy - 593, m + 1, idx + 1);
}

/// হিজরি তারিখ। adj = চাঁদ দেখা অনুযায়ী ±দিন সমন্বয়।
YMD hijriOf(DateTime g, [int adj = 0]) {
  final x = addDays(dayOnly(g), adj);
  final h = HijriCalendar.fromDate(x);
  return YMD(h.hYear, h.hMonth, h.hDay);
}

// ---------- উল্টো রূপান্তর (বাংলা / হিজরি → ইংরেজি তারিখ) ----------

/// বাংলা মাসের দিন সংখ্যা (m = ১–১২, y = বাংলা সাল)
int banglaMonthLen(int y, int m) {
  final gy = y + 593;
  final lens = [31, 31, 31, 31, 31, 30, 30, 30, 30, 30, isLeap(gy + 1) ? 31 : 30, 30];
  return lens[(m - 1).clamp(0, 11).toInt()];
}

/// বাংলা তারিখ → ইংরেজি তারিখ। দিন মাসের সীমার বাইরে গেলে মাসের শেষ দিনে আটকায়।
DateTime gregFromBangla(int y, int m, int d, [int adj = 0]) {
  final gy = y + 593;
  var off = 0;
  for (var i = 1; i < m; i++) {
    off += banglaMonthLen(y, i);
  }
  final dd = d.clamp(1, banglaMonthLen(y, m)).toInt();
  return addDays(DateTime.utc(gy, 4, 14), off + dd - 1 - adj);
}

/// হিজরি মাসের প্রথম দিন (ইংরেজি তারিখে)। hijriOf-এর উপর ভিত্তি করে খুঁজে বের করে।
DateTime _hijriMonthStart(int y, int m, int adj) {
  // হিজরি ১ মুহাররম ১ ≈ ১৬ জুলাই ৬২২
  var g = addDays(DateTime.utc(622, 7, 16), (((y - 1) * 12 + (m - 1)) * 29.530588).round());
  for (var i = 0; i < 80; i++) {
    final h = hijriOf(g, adj);
    if (h.y == y && h.m == m) return addDays(g, 1 - h.d);
    final dm = (y * 12 + m) - (h.y * 12 + h.m);
    g = addDays(g, dm == 0 ? 0 : (dm.abs() == 1 ? 15 * dm : dm * 29));
  }
  return g;
}

/// হিজরি মাসের দিন সংখ্যা (২৯ বা ৩০)
int hijriMonthLen(int y, int m, [int adj = 0]) {
  final a = _hijriMonthStart(y, m, adj);
  var n = 0;
  while (n < 31) {
    final h = hijriOf(addDays(a, n), adj);
    if (h.y != y || h.m != m) break;
    n++;
  }
  return n == 0 ? 30 : n;
}

/// হিজরি তারিখ → ইংরেজি তারিখ। দিন মাসের সীমার বাইরে গেলে মাসের শেষ দিনে আটকায়।
DateTime gregFromHijri(int y, int m, int d, [int adj = 0]) {
  final a = _hijriMonthStart(y, m, adj);
  final len = hijriMonthLen(y, m, adj);
  return addDays(a, d.clamp(1, len).toInt() - 1);
}

/// যেকোনো ক্যালেন্ডারের তারিখ → ইংরেজি তারিখ
DateTime gregFromKind(CalKind k, int y, int m, int d, int bAdj, int hAdj) {
  switch (k) {
    case CalKind.english:
      final last = DateTime.utc(y, m + 1, 0).day;
      return DateTime.utc(y, m, d.clamp(1, last).toInt());
    case CalKind.bangla:
      return gregFromBangla(y, m, d, bAdj);
    case CalKind.hijri:
      return gregFromHijri(y, m, d, hAdj);
  }
}

/// যেকোনো ক্যালেন্ডারের মাসের দিন সংখ্যা
int monthLenIn(CalKind k, int y, int m, int hAdj) {
  switch (k) {
    case CalKind.english:
      return DateTime.utc(y, m + 1, 0).day;
    case CalKind.bangla:
      return banglaMonthLen(y, m);
    case CalKind.hijri:
      return hijriMonthLen(y, m, hAdj);
  }
}

/// from তারিখ বা তার পরের প্রথম দিন, যেদিন k-ক্যালেন্ডারে (m, d) পড়ে।
/// মাসে ওই দিন না থাকলে (যেমন ৩০ তারিখ, ২৯ দিনের মাসে) মাসের শেষ দিনে ধরে।
DateTime nextOccurrence(CalKind k, int m, int d, DateTime from, int bAdj, int hAdj) {
  final f = dayOnly(from);
  final cur = ymdIn(k, f, bAdj, hAdj).y;
  for (var y = cur; y <= cur + 3; y++) {
    final g = gregFromKind(k, y, m, d, bAdj, hAdj);
    if (!g.isBefore(f)) return g;
  }
  return gregFromKind(k, cur + 4, m, d, bAdj, hAdj);
}

YMD ymdIn(CalKind k, DateTime g, int bAdj, int hAdj) {
  switch (k) {
    case CalKind.english:
      return YMD(g.year, g.month, g.day);
    case CalKind.bangla:
      return banglaOf(g, bAdj);
    case CalKind.hijri:
      return hijriOf(g, hAdj);
  }
}

/// যেকোনো ক্যালেন্ডারের মাসের প্রথম ও শেষ দিন (ইংরেজি তারিখে)
({DateTime start, DateTime end}) monthRange(CalKind k, DateTime anchor, int bAdj, int hAdj) {
  final a = dayOnly(anchor);
  final cur = ymdIn(k, a, bAdj, hAdj);
  var s = a;
  for (var i = 0; i < 40; i++) {
    final p = addDays(s, -1);
    final q = ymdIn(k, p, bAdj, hAdj);
    if (q.m != cur.m || q.y != cur.y) break;
    s = p;
  }
  var e = a;
  for (var i = 0; i < 40; i++) {
    final n = addDays(e, 1);
    final q = ymdIn(k, n, bAdj, hAdj);
    if (q.m != cur.m || q.y != cur.y) break;
    e = n;
  }
  return (start: s, end: e);
}

String rangeLabel(CalKind k, DateTime s, DateTime e, int bAdj, int hAdj, DigitStyle ds) {
  final a = ymdIn(k, s, bAdj, hAdj), b = ymdIn(k, e, bAdj, hAdj);
  final names = a.m == b.m ? monthName(k, a.m) : '${monthName(k, a.m)}–${monthName(k, b.m)}';
  final yr = a.y == b.y ? digits(a.y, ds) : '${digits(a.y, ds)}–${digits(b.y, ds)}';
  return '$names $yr';
}
