// হিন্দু পঞ্জিকার হিসাব: চান্দ্র মাস, রাশি, সংবৎ, অয়ন, বিভিন্ন কাল, চৌঘড়িয়া, হোরা,
// এবং তিথি-ভিত্তিক ব্রত ও পার্বণ। সব হিসাব অফলাইনে ও আনুমানিক —
// ছাপা পঞ্জিকাভেদে ১ দিন পর্যন্ত তফাত হতে পারে।
import 'moon.dart';
import 'panchang.dart';

const rashiNames = [
  'মেষ', 'বৃষ', 'মিথুন', 'কর্কট', 'সিংহ', 'কন্যা', 'তুলা', 'বৃশ্চিক', 'ধনু', 'মকর', 'কুম্ভ', 'মীন'
];

/// চান্দ্র মাসের নাম — ক্রম ০ = চৈত্র
const hinduMonthNames = [
  'চৈত্র', 'বৈশাখ', 'জ্যৈষ্ঠ', 'আষাঢ়', 'শ্রাবণ', 'ভাদ্র', 'আশ্বিন', 'কার্তিক', 'অগ্রহায়ণ', 'পৌষ', 'মাঘ', 'ফাল্গুন'
];

const weekdayNames = ['রবিবার', 'সোমবার', 'মঙ্গলবার', 'বুধবার', 'বৃহস্পতিবার', 'শুক্রবার', 'শনিবার'];
const weekdayGraha = ['সূর্য', 'চন্দ্র', 'মঙ্গল', 'বুধ', 'বৃহস্পতি', 'শুক্র', 'শনি'];
const weekdayDeva = [
  'সূর্যদেব', 'শিব', 'হনুমান ও মঙ্গলচণ্ডী', 'গণেশ ও বিষ্ণু', 'লক্ষ্মী-নারায়ণ', 'দুর্গা ও সন্তোষী মা', 'শনিদেব ও হনুমান'
];
const weekdayVrata = [
  'রবিবার ব্রত — সূর্যকে জলদান (অর্ঘ্য) ও সূর্যপূজা',
  'সোমবার ব্রত — শিবপূজা, জলাভিষেক ও উপবাস',
  'মঙ্গলবার ব্রত — হনুমান ও মঙ্গলচণ্ডীর পূজা',
  'বুধবার ব্রত — গণেশ ও বিষ্ণুপূজা',
  'বৃহস্পতিবার (লক্ষ্মীবার) — লক্ষ্মীপূজা ও বিষ্ণুর আরাধনা',
  'শুক্রবার ব্রত — দুর্গা ও সন্তোষী মাতার পূজা',
  'শনিবার ব্রত — শনিদেব ও হনুমানের পূজা; তিল-তেল দান',
];

double _sid(double lon, DateTime t) => (((lon - lahiriAyanamsa(t)) % 360) + 360) % 360;

/// সূর্যের নিরয়ন রাশি (০ = মেষ)
int sunRashiOf(DateTime t) => (_sid(sunLongitude(t), t) / 30).floor() % 12;

/// চাঁদের নিরয়ন রাশি (০ = মেষ)
int moonRashiOf(DateTime t) => (_sid(moonLongitude(t), t) / 30).floor() % 12;

/// উত্তরায়ণ (মকর সংক্রান্তি থেকে কর্কট সংক্রান্তি) নাকি দক্ষিণায়ন
bool isUttarayana(DateTime t) {
  final a = _sid(sunLongitude(t), t);
  return a >= 270 || a < 90;
}

const _moonRate = 12.190749; // ডিগ্রি/দিন (চাঁদ − সূর্যের গড় গতি)

/// আগের সর্বশেষ অমাবস্যার (নতুন চাঁদ) মুহূর্ত
DateTime lastNewMoon(DateTime t) {
  final base = t.toUtc();
  var x = base.subtract(Duration(minutes: (moonElongation(base) / _moonRate * 1440).round()));
  for (var i = 0; i < 6; i++) {
    var d = moonElongation(x);
    if (d > 180) d -= 360;
    x = x.subtract(Duration(minutes: (d / _moonRate * 1440).round()));
  }
  return x;
}

class LunarMonth {
  final int amanta; // অমান্ত মাসের ক্রম (০ = চৈত্র)
  final int purnimanta; // বাংলার প্রচলিত (পূর্ণিমান্ত) নাম অনুযায়ী ক্রম
  final bool adhika; // অধিক মাস কিনা
  const LunarMonth(this.amanta, this.purnimanta, this.adhika);
  String get name => hinduMonthNames[purnimanta];
  String get label => adhika ? 'অধিক ${hinduMonthNames[amanta]}' : hinduMonthNames[purnimanta];
}

LunarMonth lunarMonthOf(DateTime t) {
  final nm = lastNewMoon(t);
  final r0 = sunRashiOf(nm);
  final idx = (r0 + 1) % 12;
  final next = lastNewMoon(nm.add(const Duration(days: 32)));
  final adhika = sunRashiOf(next) == r0; // মাসের মধ্যে সংক্রান্তি না থাকলে অধিক মাস
  final n = tithiNumber(t);
  return LunarMonth(idx, n <= 15 ? idx : (idx + 1) % 12, adhika);
}

class Samvat {
  final int vikram, shaka, kali;
  const Samvat(this.vikram, this.shaka, this.kali);
}

Samvat samvatOf(DateTime date, int amanta) {
  final y = date.year;
  final old = date.month <= 4 && amanta >= 9; // পৌষ–ফাল্গুন (জানু–এপ্রিলে) = আগের সংবৎ
  return Samvat(y + (old ? 56 : 57), y - (old ? 79 : 78), y + (old ? 3100 : 3101));
}

// ───────────── সময়-খণ্ড (কাল) ─────────────

enum Nature { good, mid, bad, special }

String natureLabel(Nature n) => switch (n) {
      Nature.good => 'শুভ',
      Nature.mid => 'মধ্যম',
      Nature.bad => 'অশুভ',
      Nature.special => 'বিশেষ',
    };

class KaalSlot {
  final String name, note;
  final String? tag;
  final DateTime a, b; // স্থানীয় ঘড়ির সময় (UTC-ফ্ল্যাগ)
  final Nature nature;
  const KaalSlot(this.name, this.a, this.b, this.nature, {this.note = '', this.tag});
  Duration get length => b.difference(a);
  bool contains(DateTime t) => !t.isBefore(a) && t.isBefore(b);
  String get label => tag ?? natureLabel(nature);
}

/// দিনের গুরুত্বপূর্ণ কাল: ব্রাহ্মমুহূর্ত, অভিজিৎ, গোধূলি, প্রদোষ, নিশীথ, রাহু, যমঘণ্ট, গুলিক
List<KaalSlot> dayKaals(DateTime sunrise, DateTime sunset, DateTime nextSunrise, int wd) {
  final len = sunset.difference(sunrise).inSeconds;
  final night = nextSunrise.difference(sunset).inSeconds;
  DateTime d(double secs) => sunrise.add(Duration(seconds: secs.round()));
  DateTime n(double secs) => sunset.add(Duration(seconds: secs.round()));
  KaalSlot part(String name, int k, Nature nat, String note, {String? tag}) =>
      KaalSlot(name, d(len * (k - 1) / 8), d(len * k / 8), nat, note: note, tag: tag);
  final out = <KaalSlot>[
    KaalSlot('ব্রাহ্মমুহূর্ত', sunrise.subtract(const Duration(minutes: 96)),
        sunrise.subtract(const Duration(minutes: 48)), Nature.good,
        note: 'জপ, ধ্যান ও অধ্যয়নের শ্রেষ্ঠ সময়'),
    KaalSlot('অভিজিৎ মুহূর্ত', d(len * 7 / 15), d(len * 8 / 15), Nature.good,
        note: wd == 3
            ? 'দিনের মধ্যভাগের শুভক্ষণ (বুধবারে অনেক পঞ্জিকায় ধরা হয় না)'
            : 'দিনের মধ্যভাগের শুভক্ষণ — বেশিরভাগ দোষ কাটে বলে ধরা হয়'),
    KaalSlot('গোধূলি লগ্ন', sunset.subtract(const Duration(minutes: 24)),
        sunset.add(const Duration(minutes: 24)), Nature.good,
        note: 'সূর্যাস্তের আগে-পরের পবিত্র সন্ধিক্ষণ — প্রদীপ ও শঙ্খধ্বনির সময়'),
    KaalSlot('প্রদোষকাল', sunset, sunset.add(const Duration(minutes: 144)), Nature.good,
        note: 'সন্ধ্যা আরতি ও প্রদোষ-ব্রতের শিবপূজার সময়'),
    KaalSlot('নিশীথ কাল', n(night * 7 / 15), n(night * 8 / 15), Nature.special,
        note: 'মধ্যরাতের পূজাকাল — জন্মাষ্টমী, কালীপূজা, শিবরাত্রি'),
    part('রাহুকাল', rahuPart[wd % 7], Nature.bad, 'শুভ কাজ ও নতুন যাত্রা এড়ানো হয়'),
    part('যমঘণ্ট', yamaPart[wd % 7], Nature.bad, 'শুভ কাজ ও দূরযাত্রা এড়ানো হয়'),
    part('গুলিককাল', gulikaPart[wd % 7], Nature.mid, 'এ সময়ের কাজ বারবার ঘটে — অশুভ কাজ ছাড়া শুভ কাজ এড়ানো হয়',
        tag: 'সতর্ক'),
  ];
  out.sort((x, y) => x.a.compareTo(y.a));
  return out;
}

const dayPartNames = ['প্রাতঃকাল', 'সঙ্গবকাল', 'মধ্যাহ্নকাল', 'অপরাহ্ণকাল', 'সায়াহ্নকাল'];
const _dayPartNotes = [
  'প্রাতঃকৃত্য, নিত্যপূজা ও সূর্যার্ঘ্য',
  'দান-ধ্যান ও সাধারণ দেবকার্য',
  'মধ্যাহ্ন-সন্ধ্যা; রামনবমী, গণেশ চতুর্থী প্রভৃতির মূল পূজাকাল',
  'পিতৃকার্য, তর্পণ ও শ্রাদ্ধের প্রশস্ত সময়',
  'সন্ধ্যা-আরতি ও প্রদীপ-দান',
];

/// দিনমানের পাঁচ ভাগ
List<KaalSlot> dayFiveParts(DateTime sunrise, DateTime sunset) {
  final len = sunset.difference(sunrise).inSeconds;
  return [
    for (var i = 0; i < 5; i++)
      KaalSlot(
        dayPartNames[i],
        sunrise.add(Duration(seconds: (len * i / 5).round())),
        sunrise.add(Duration(seconds: (len * (i + 1) / 5).round())),
        Nature.special,
        note: _dayPartNotes[i],
      ),
  ];
}

// চৌঘড়িয়া: চক্রের ক্রম (উদ্বেগ→চর→লাভ→অমৃত→কাল→শুভ→রোগ)
const _cgNames = ['উদ্বেগ', 'চর', 'লাভ', 'অমৃত', 'কাল', 'শুভ', 'রোগ'];
const _cgNature = [Nature.bad, Nature.mid, Nature.good, Nature.good, Nature.bad, Nature.good, Nature.bad];
const _cgNote = [
  'অশুভ — শুভ কাজ এড়ানো হয়',
  'মধ্যম — ভ্রমণ ও চলাচলের কাজে চলে',
  'শুভ — ব্যবসা, লেনদেন ও শিক্ষা',
  'সবচেয়ে শুভ — সব শুভ কাজে',
  'অশুভ — নতুন কাজ এড়ানো হয়',
  'শুভ — পূজা, বিবাহ ও মাঙ্গলিক কাজ',
  'অশুভ — নতুন কাজ ও যাত্রা এড়ানো হয়',
];
// রবি…শনি: দিনের প্রথম চৌঘড়িয়ার ক্রম-সূচক (উদ্বেগ, অমৃত, রোগ, লাভ, শুভ, চর, কাল)
const _cgStart = [0, 3, 6, 2, 5, 1, 4];

List<KaalSlot> choghadiya(DateTime sunrise, DateTime sunset, DateTime nextSunrise, int wd, {required bool night}) {
  final start = night ? sunset : sunrise;
  final end = night ? nextSunrise : sunset;
  final part = end.difference(start).inSeconds / 8.0;
  final first = _cgStart[wd % 7];
  final out = <KaalSlot>[];
  for (var i = 0; i < 8; i++) {
    final idx = night ? (first + 5 - 2 * i) % 7 : (first + i) % 7;
    out.add(KaalSlot(
      _cgNames[idx],
      start.add(Duration(seconds: (part * i).round())),
      start.add(Duration(seconds: (part * (i + 1)).round())),
      _cgNature[idx],
      note: _cgNote[idx],
    ));
  }
  return out;
}

// হোরা: গ্রহ-চক্রের ক্রম (সূর্য→শুক্র→বুধ→চন্দ্র→শনি→বৃহস্পতি→মঙ্গল)
const _horaNames = ['সূর্য', 'শুক্র', 'বুধ', 'চন্দ্র', 'শনি', 'বৃহস্পতি', 'মঙ্গল'];
const _horaNature = [Nature.mid, Nature.good, Nature.good, Nature.good, Nature.bad, Nature.good, Nature.bad];
const _horaNote = [
  'কর্তৃত্ব, সরকারি কাজ ও স্বাস্থ্য',
  'সুখ, বিবাহ ও শিল্প-সৌন্দর্য',
  'ব্যবসা, বিদ্যা ও যোগাযোগ',
  'মনের শান্তি, যাত্রা ও পারিবারিক কাজ',
  'শ্রমসাধ্য ও ধীর কাজ; শুভ কাজে সতর্কতা',
  'শিক্ষা, ধর্মকর্ম, দান ও গুরুজন',
  'সাহস ও শক্তির কাজ; বিবাদে সতর্কতা',
];

List<KaalSlot> horas(DateTime sunrise, DateTime sunset, DateTime nextSunrise, int wd, {required bool night}) {
  final start = night ? sunset : sunrise;
  final end = night ? nextSunrise : sunset;
  final part = end.difference(start).inSeconds / 12.0;
  final base = _cgStart[wd % 7] + (night ? 12 : 0);
  final out = <KaalSlot>[];
  for (var i = 0; i < 12; i++) {
    final idx = (base + i) % 7;
    out.add(KaalSlot(
      _horaNames[idx],
      start.add(Duration(seconds: (part * i).round())),
      start.add(Duration(seconds: (part * (i + 1)).round())),
      _horaNature[idx],
      note: _horaNote[idx],
    ));
  }
  return out;
}

// ───────────── ব্রত ও পার্বণ ─────────────

/// একটি দিনের সূর্যোদয়/সূর্যাস্ত (UTC মুহূর্ত) ও পরদিনের সূর্যোদয়
class DayTimes {
  final DateTime sunrise, sunset, nextSunrise;
  const DayTimes(this.sunrise, this.sunset, this.nextSunrise);
}

class HinduObs {
  final String key, title, kind, emoji, note, label;
  final List<String> match;

  /// kind: 'festival' (প্রধান পার্বণ) | 'observe' (পালনীয় দিন) | 'vrata' (মাসিক তিথি-ব্রত)
  const HinduObs(this.key, this.title, this.kind, this.emoji,
      {this.note = '', this.label = '', this.match = const []});
  bool get isFestival => kind == 'festival';
  String get shortLabel => label.isEmpty ? title : label;
}

class _R {
  final int month; // পূর্ণিমান্ত মাস (০–১১); -১ = যেকোনো মাস
  final int tithi; // ১–৩০
  final int basis; // ০ সূর্যোদয়, ১ মধ্যাহ্ন, ২ প্রদোষ, ৩ নিশীথ, ৪ চন্দ্রোদয়ের সময়
  final String key, title, kind, emoji, note, label;
  final List<String> match;
  const _R(this.month, this.tithi, this.basis, this.key, this.title, this.kind, this.emoji, this.note,
      {this.label = '', this.match = const []});
}

const _rules = <_R>[
  // চৈত্র
  _R(0, 1, 0, 'new_year', 'হিন্দু নববর্ষ — চৈত্র শুক্ল প্রতিপদা', 'observe', '🌼',
      'বিক্রম সংবৎ ও শকাব্দের নতুন বছর (উগাদি, গুড়ি পাড়োয়া)', label: 'হিন্দু নববর্ষ'),
  _R(0, 8, 0, 'ashokashtami', 'অশোকাষ্টমী', 'observe', '🌿', 'চৈত্র শুক্লা অষ্টমী — দেবী দুর্গা/অন্নপূর্ণার আরাধনা'),
  _R(0, 9, 1, 'ram_navami', 'রামনবমী', 'festival', '🏹', 'চৈত্র শুক্লা নবমী — শ্রীরামচন্দ্রের আবির্ভাব তিথি',
      match: ['রামনবমী']),
  _R(0, 15, 0, 'hanuman_jayanti', 'হনুমান জয়ন্তী', 'observe', '🙏', 'চৈত্র পূর্ণিমা — হনুমানজির আবির্ভাব তিথি'),
  // বৈশাখ
  _R(1, 3, 0, 'akshaya', 'অক্ষয় তৃতীয়া', 'festival', '✨', 'বৈশাখ শুক্লা তৃতীয়া — দান ও শুভ সূচনার দিন; পরশুরাম জয়ন্তী',
      match: ['অক্ষয়']),
  _R(1, 14, 2, 'narasimha', 'নৃসিংহ জয়ন্তী', 'observe', '🦁', 'বৈশাখ শুক্লা চতুর্দশী — সন্ধ্যায় নৃসিংহ অবতারের পূজা'),
  // জ্যৈষ্ঠ
  _R(2, 6, 0, 'jamai_shashthi', 'জামাইষষ্ঠী', 'festival', '🍚', 'জ্যৈষ্ঠ শুক্লা ষষ্ঠী — অরণ্য ষষ্ঠী; জামাই-আপ্যায়নের রীতি',
      match: ['জামাইষষ্ঠী', 'জামাই ষষ্ঠী']),
  _R(2, 10, 0, 'dashahara', 'গঙ্গা দশহরা', 'observe', '🌊', 'জ্যৈষ্ঠ শুক্লা দশমী — গঙ্গাপূজা ও পুণ্যস্নান'),
  _R(2, 15, 0, 'snana_yatra', 'স্নানযাত্রা', 'observe', '🛕', 'জ্যৈষ্ঠ পূর্ণিমা — জগন্নাথদেবের স্নানযাত্রা'),
  // আষাঢ়
  _R(3, 2, 0, 'rath_yatra', 'রথযাত্রা', 'festival', '🛕', 'আষাঢ় শুক্লা দ্বিতীয়া — জগন্নাথ, বলরাম ও সুভদ্রার রথযাত্রা',
      match: ['রথযাত্রা', 'রথ']),
  _R(3, 10, 0, 'ulto_rath', 'উল্টোরথ (পুনর্যাত্রা)', 'observe', '🛕', 'আষাঢ় শুক্লা দশমী — রথের ফিরতি যাত্রা'),
  _R(3, 15, 0, 'guru_purnima', 'গুরু পূর্ণিমা (ব্যাস পূর্ণিমা)', 'observe', '🙏', 'আষাঢ় পূর্ণিমা — গুরুপূজা ও ব্যাসদেবের স্মরণ'),
  // শ্রাবণ
  _R(4, 5, 0, 'nag_panchami', 'নাগপঞ্চমী', 'observe', '🐍', 'শ্রাবণ শুক্লা পঞ্চমী — নাগ ও মনসাদেবীর পূজা'),
  _R(4, 11, 0, 'jhulan_start', 'ঝুলন যাত্রা শুরু', 'observe', '🎠', 'শ্রাবণ শুক্লা একাদশী থেকে পূর্ণিমা — রাধাকৃষ্ণের ঝুলন'),
  _R(4, 15, 0, 'raksha_bandhan', 'রাখী বন্ধন / ঝুলন পূর্ণিমা', 'festival', '🧵', 'শ্রাবণ পূর্ণিমা — ভাই-বোনের রাখী বন্ধন',
      match: ['রাখী', 'ঝুলন']),
  // ভাদ্র
  _R(5, 4, 1, 'ganesh_chaturthi', 'গণেশ চতুর্থী', 'festival', '🐘', 'ভাদ্র শুক্লা চতুর্থী — গণেশের আবির্ভাব তিথি',
      match: ['গণেশ']),
  _R(5, 8, 1, 'radhashtami', 'রাধাষ্টমী', 'observe', '🌸', 'ভাদ্র শুক্লা অষ্টমী — শ্রীরাধার আবির্ভাব তিথি'),
  _R(5, 14, 0, 'ananta', 'অনন্ত চতুর্দশী', 'observe', '🧿', 'ভাদ্র শুক্লা চতুর্দশী — অনন্তদেবের ব্রত'),
  _R(5, 23, 3, 'janmashtami', 'জন্মাষ্টমী', 'festival', '🦚', 'ভাদ্র কৃষ্ণা অষ্টমী — শ্রীকৃষ্ণের আবির্ভাব; মধ্যরাতে পূজা',
      match: ['জন্মাষ্টমী']),
  _R(5, 24, 0, 'nandotsav', 'নন্দোৎসব', 'observe', '🪈', 'জন্মাষ্টমীর পরদিন — নন্দ মহারাজের উৎসব'),
  // আশ্বিন
  _R(6, 16, 0, 'pitru_paksha', 'পিতৃপক্ষ শুরু', 'observe', '🕯️', 'আশ্বিন কৃষ্ণ প্রতিপদা থেকে অমাবস্যা (মহালয়া) পর্যন্ত পিতৃতর্পণ'),
  _R(6, 30, 0, 'mahalaya', 'মহালয়া (সর্বপিতৃ অমাবস্যা)', 'festival', '🪔', 'পিতৃপক্ষের অবসান ও দেবীপক্ষের সূচনা; তর্পণ ও চণ্ডীপাঠ',
      match: ['মহালয়া']),
  _R(6, 1, 0, 'devi_paksha', 'দেবীপক্ষ শুরু (প্রতিপদা)', 'observe', '🪔', 'আশ্বিন শুক্ল প্রতিপদা — শারদীয় দেবীপক্ষ/নবরাত্রির শুরু'),
  _R(6, 6, 0, 'durga_sashthi', 'দুর্গাষষ্ঠী (বোধন)', 'festival', '🌺', 'আশ্বিন শুক্লা ষষ্ঠী — দেবীর বোধন ও আমন্ত্রণ',
      match: ['ষষ্ঠী', 'বোধন']),
  _R(6, 7, 0, 'durga_saptami', 'মহাসপ্তমী', 'festival', '🪔', 'কলাবউ স্নান ও দুর্গাপূজার শুরু', match: ['সপ্তমী']),
  _R(6, 8, 0, 'durga_ashtami', 'মহাঅষ্টমী', 'festival', '🔱', 'কুমারীপূজা ও সন্ধিপূজা', match: ['অষ্টমী']),
  _R(6, 9, 0, 'durga_navami', 'মহানবমী', 'festival', '🪔', 'আশ্বিন শুক্লা নবমী — পূজার শেষ দিন', match: ['নবমী']),
  _R(6, 10, 0, 'durga_dashami', 'বিজয়া দশমী', 'festival', '🪔', 'আশ্বিন শুক্লা দশমী — প্রতিমা বিসর্জন ও বিজয়ার শুভেচ্ছা',
      match: ['বিজয়া', 'দশমী']),
  _R(6, 15, 3, 'lakshmi_puja', 'কোজাগরী লক্ষ্মীপূজা', 'festival', '🪙', 'আশ্বিন পূর্ণিমার রাতে ধন-সমৃদ্ধির দেবী লক্ষ্মীর আরাধনা',
      match: ['লক্ষ্মী']),
  // কার্তিক
  _R(7, 29, 2, 'bhoot_chaturdashi', 'ভূতচতুর্দশী (চৌদ্দ প্রদীপ)', 'observe', '🕯️', 'কার্তিক কৃষ্ণা চতুর্দশী — চৌদ্দ শাক ও চৌদ্দ প্রদীপ'),
  _R(7, 30, 3, 'kali_puja', 'শ্যামাপূজা / কালীপূজা (দীপাবলি)', 'festival', '🪔', 'কার্তিকী অমাবস্যার রাতে মা কালীর পূজা; ঘরে ঘরে প্রদীপ',
      match: ['শ্যামা', 'কালী', 'দীপাবলি', 'দিওয়ালি']),
  _R(7, 2, 1, 'bhai_phota', 'ভাইফোঁটা (ভ্রাতৃদ্বিতীয়া)', 'festival', '🙏', 'কার্তিক শুক্লা দ্বিতীয়া — ভাইয়ের কপালে বোনের মঙ্গলতিলক',
      match: ['ভাইফোঁটা', 'ভ্রাতৃদ্বিতীয়া']),
  _R(7, 6, 2, 'chhath', 'ছট পূজা (সন্ধ্যা অর্ঘ্য)', 'observe', '🌅', 'কার্তিক শুক্লা ষষ্ঠী — সূর্য উপাসনা'),
  _R(7, 9, 0, 'jagaddhatri', 'জগদ্ধাত্রী পূজা', 'festival', '🪔', 'কার্তিক শুক্লা নবমী — চন্দননগর ও কৃষ্ণনগরের বিখ্যাত পূজা',
      match: ['জগদ্ধাত্রী']),
  _R(7, 15, 0, 'rash_purnima', 'রাস পূর্ণিমা (কার্তিক পূর্ণিমা)', 'observe', '🌕', 'রাসযাত্রা, দেব-দীপাবলি ও গঙ্গাস্নান'),
  // অগ্রহায়ণ
  _R(8, 15, 0, 'dattatreya', 'দত্তাত্রেয় জয়ন্তী (অগ্রহায়ণ পূর্ণিমা)', 'observe', '🙏', 'অগ্রহায়ণ পূর্ণিমা — দত্তাত্রেয় ও অন্নপূর্ণার আরাধনা'),
  // মাঘ
  _R(10, 5, 0, 'saraswati', 'সরস্বতী পূজা (বসন্ত পঞ্চমী)', 'festival', '📚', 'মাঘ শুক্লা পঞ্চমী — বিদ্যা ও সংগীতের দেবীর আরাধনা; হাতেখড়ি',
      match: ['সরস্বতী']),
  _R(10, 6, 0, 'sheetala', 'শীতলা ষষ্ঠী', 'observe', '🌿', 'মাঘ শুক্লা ষষ্ঠী — শীতলা মায়ের পূজা'),
  _R(10, 7, 0, 'rathasaptami', 'রথসপ্তমী', 'observe', '☀️', 'মাঘ শুক্লা সপ্তমী — সূর্যদেবের আবির্ভাব তিথি'),
  _R(10, 15, 0, 'magh_purnima', 'মাঘী পূর্ণিমা', 'observe', '🌕', 'মাঘের পূর্ণিমা — পুণ্যস্নান ও দান'),
  // ফাল্গুন
  _R(11, 2, 0, 'ramakrishna', 'শ্রীরামকৃষ্ণ জন্মতিথি', 'observe', '🙏', 'ফাল্গুন শুক্লা দ্বিতীয়া'),
  _R(11, 14, 2, 'nera_pora', 'নেড়াপোড়া (হোলিকা দহন)', 'observe', '🔥', 'ফাল্গুন শুক্লা চতুর্দশীর সন্ধ্যায়; দোলের আগের দিন'),
  _R(11, 15, 0, 'dol', 'দোলযাত্রা / গৌর পূর্ণিমা', 'festival', '🎨', 'ফাল্গুন পূর্ণিমা — রঙের উৎসব ও শ্রীচৈতন্য মহাপ্রভুর আবির্ভাব',
      match: ['দোল', 'হোলি']),
  _R(11, 29, 3, 'shivaratri', 'মহাশিবরাত্রি', 'festival', '🔱', 'ফাল্গুন কৃষ্ণা চতুর্দশীর রাতে উপবাস, রাত্রিজাগরণ ও শিবপূজা',
      match: ['শিবরাত্রি']),
  // প্রতি মাসের তিথি-ব্রত
  _R(-1, 11, 0, 'ekadashi_s', 'শুক্লা একাদশী', 'vrata', '🪷', 'বিষ্ণুর উদ্দেশে উপবাস; পরদিন দ্বাদশীতে পারণ', label: 'একাদশী'),
  _R(-1, 26, 0, 'ekadashi_k', 'কৃষ্ণা একাদশী', 'vrata', '🪷', 'বিষ্ণুর উদ্দেশে উপবাস; পরদিন দ্বাদশীতে পারণ', label: 'একাদশী'),
  _R(-1, 13, 2, 'pradosh', 'প্রদোষ ব্রত', 'vrata', '🔱', 'ত্রয়োদশীর সন্ধ্যায় শিবপূজা', label: 'প্রদোষ'),
  _R(-1, 28, 2, 'pradosh', 'প্রদোষ ব্রত', 'vrata', '🔱', 'ত্রয়োদশীর সন্ধ্যায় শিবপূজা', label: 'প্রদোষ'),
  _R(-1, 19, 4, 'sankashti', 'সংকষ্টী চতুর্থী', 'vrata', '🐘', 'গণেশের উদ্দেশে ব্রত; চন্দ্রোদয়ে অর্ঘ্য ও পারণ', label: 'সংকষ্টী'),
  _R(-1, 4, 1, 'vinayaka', 'বিনায়ক চতুর্থী', 'vrata', '🐘', 'শুক্লা চতুর্থীতে গণেশপূজা', label: 'বিনায়ক'),
  _R(-1, 15, 0, 'purnima', 'পূর্ণিমা', 'vrata', '🌕', 'সত্যনারায়ণ পূজা, গঙ্গাস্নান ও দান', label: 'পূর্ণিমা'),
  _R(-1, 30, 0, 'amavasya', 'অমাবস্যা', 'vrata', '🌑', 'পিতৃতর্পণ ও দান', label: 'অমাবস্যা'),
  _R(-1, 29, 3, 'masik_shivaratri', 'মাসিক শিবরাত্রি', 'vrata', '🔱', 'কৃষ্ণা চতুর্দশীর রাতে শিবপূজা', label: 'শিবরাত্রি'),
];

const _ekadashiNames = [
  ['পাপমোচনী', 'কামদা'],
  ['বরূথিনী', 'মোহিনী'],
  ['অপরা', 'নির্জলা (ভীমসেনী)'],
  ['যোগিনী', 'দেবশয়নী'],
  ['কামিকা', 'পুত্রদা (পবিত্রা)'],
  ['অজা', 'পার্শ্ব (পরিবর্তিনী)'],
  ['ইন্দিরা', 'পাপাঙ্কুশা'],
  ['রমা', 'প্রবোধিনী (উত্থান)'],
  ['উৎপন্না', 'মোক্ষদা (গীতা জয়ন্তী)'],
  ['সফলা', 'পুত্রদা'],
  ['ষট্তিলা', 'জয়া (ভৈমী)'],
  ['বিজয়া', 'আমলকী'],
];

const _sankrantiNotes = {
  9: 'উত্তরায়ণের শুরু — পৌষ পার্বণ, পিঠে-পুলি ও গঙ্গাসাগর স্নান',
  3: 'দক্ষিণায়নের শুরু',
  0: 'সৌর নববর্ষ — সূর্যের মেষ রাশিতে প্রবেশ',
  5: 'বিশ্বকর্মা পূজা — যন্ত্র ও কারিগরদের দেবতার আরাধনা',
};

class HinduDay {
  final int tithi; // সূর্যোদয়ের তিথি (১–৩০)
  final LunarMonth month;
  final int moonRashi, sunRashi;
  final bool uttarayana;
  final Samvat samvat;
  final List<HinduObs> items;
  const HinduDay(this.tithi, this.month, this.moonRashi, this.sunRashi, this.uttarayana, this.samvat, this.items);

  List<HinduObs> get festivals => items.where((o) => o.isFestival).toList();
  List<HinduObs> get others => items.where((o) => !o.isFestival).toList();
  HinduObs? get firstLabelled => items.isEmpty ? null : items.first;

  String get monthLabel => '${month.label} মাস';
  String get summary => '${month.label} মাস • ${pakshaName(tithi)} পক্ষ • ${tithiName(tithi)} তিথি';
}

List<List<DateTime>> _basisPoints(DayTimes t) {
  final day = t.sunset.difference(t.sunrise).inSeconds;
  final night = t.nextSunrise.difference(t.sunset).inSeconds;
  DateTime d(double f) => t.sunrise.add(Duration(seconds: (day * f).round()));
  DateTime n(double f) => t.sunset.add(Duration(seconds: (night * f).round()));
  return [
    [t.sunrise],
    [d(2 / 5), d(2.5 / 5), d(3 / 5)],
    [t.sunset, t.sunset.add(const Duration(minutes: 72)), t.sunset.add(const Duration(minutes: 144))],
    [n(7 / 15), n(7.5 / 15), n(8 / 15)],
    [t.sunset.add(const Duration(minutes: 90)), t.sunset.add(const Duration(minutes: 180)), t.sunset.add(const Duration(minutes: 270))],
  ];
}

int _hit(List<int> tithis, int want) => tithis.indexOf(want);

/// একটি দিনের হিন্দু পঞ্জিকা-তথ্য ও ব্রত-পার্বণ।
/// [dayStart]/[dayEnd] = স্থানীয় দিনের শুরু/শেষ (UTC মুহূর্ত) — সংক্রান্তি ধরার জন্য।
HinduDay hinduDayOf({
  required DateTime date,
  required int weekday, // ০ = রবি
  required DayTimes today,
  required DayTimes yesterday,
  required DateTime dayStart,
  required DateTime dayEnd,
}) {
  final sr = today.sunrise;
  final tSr = tithiNumber(sr);
  final month = lunarMonthOf(sr);
  final pts = _basisPoints(today);
  final ptsY = _basisPoints(yesterday);
  final tith = [for (final l in pts) [for (final p in l) tithiNumber(p)]];
  final tithY = [for (final l in ptsY) [for (final p in l) tithiNumber(p)]];

  final items = <HinduObs>[];
  var hasShivaratri = false;

  for (final r in _rules) {
    final h = _hit(tith[r.basis], r.tithi);
    if (h < 0) continue;
    final at = pts[r.basis][h];
    LunarMonth? m;
    if (r.month >= 0 || r.key.startsWith('ekadashi')) {
      m = lunarMonthOf(at);
      if (r.month >= 0 && m.purnimanta != r.month) continue;
    }
    // আগের দিনও একই তিথি মিললে প্রথম দিনটিই ধরা হয়
    final hy = _hit(tithY[r.basis], r.tithi);
    if (hy >= 0) {
      if (r.month < 0) continue;
      if (lunarMonthOf(ptsY[r.basis][hy]).purnimanta == r.month) continue;
    }
    if (r.key == 'masik_shivaratri' && hasShivaratri) continue;
    if (r.key == 'shivaratri') hasShivaratri = true;

    var title = r.title;
    var note = r.note;
    if (r.key.startsWith('ekadashi') && m != null) {
      final shukla = r.key == 'ekadashi_s';
      final nm = m.adhika ? (shukla ? 'পদ্মিনী' : 'পরমা') : _ekadashiNames[m.purnimanta][shukla ? 1 : 0];
      title = '${shukla ? 'শুক্লা' : 'কৃষ্ণা'} একাদশী — $nm';
    } else if (r.key == 'pradosh') {
      title = switch (weekday) {
        1 => 'সোম প্রদোষ ব্রত',
        2 => 'ভৌম প্রদোষ ব্রত',
        6 => 'শনি প্রদোষ ব্রত',
        _ => 'প্রদোষ ব্রত',
      };
    } else if (r.key == 'sankashti' && weekday == 2) {
      title = 'অঙ্গারকী সংকষ্টী চতুর্থী';
    }
    if (m != null && m.adhika && r.month >= 0) note = '$note (অধিক মাস)';
    items.add(HinduObs(r.key, title, r.kind, r.emoji, note: note, label: r.label, match: r.match));
  }

  // সংক্রান্তি: সূর্য নতুন রাশিতে ঢুকলে
  final r0 = sunRashiOf(dayStart);
  final r1 = sunRashiOf(dayEnd);
  if (r0 != r1) {
    final special = r1 == 9 || r1 == 5;
    final title = switch (r1) {
      9 => 'মকর সংক্রান্তি (পৌষ পার্বণ)',
      5 => 'কন্যা সংক্রান্তি — বিশ্বকর্মা পূজা',
      0 => 'মেষ সংক্রান্তি (সৌর নববর্ষ)',
      _ => '${rashiNames[r1]} সংক্রান্তি',
    };
    items.add(HinduObs('sankranti_$r1', title, special ? 'festival' : 'observe', special ? '🪁' : '☀️',
        note: _sankrantiNotes[r1] ?? 'সূর্য ${rashiNames[r1]} রাশিতে প্রবেশ করেছেন — স্নান-দান ও সূর্যপূজা',
        label: '${rashiNames[r1]} সংক্রান্তি',
        match: r1 == 9 ? const ['সংক্রান্তি'] : (r1 == 5 ? const ['বিশ্বকর্মা'] : const [])));
  }

  int rank(HinduObs o) => o.kind == 'festival' ? 0 : (o.kind == 'observe' ? 1 : 2);
  final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
  indexed.sort((a, b) {
    final c = rank(a.$2).compareTo(rank(b.$2));
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });

  return HinduDay(
    tSr,
    month,
    moonRashiOf(sr),
    sunRashiOf(sr),
    isUttarayana(sr),
    samvatOf(date, month.amanta),
    [for (final e in indexed) e.$2],
  );
}

/// বারো মাসের পার্বণ-তালিকা (পূর্ণিমান্ত মাস অনুযায়ী) — "কখন কী পালন" গাইডের জন্য
List<(String, String)> festivalsOfMonth(int purnimantaMonth) {
  final rows = <(int, String, String)>[];
  for (final r in _rules) {
    if (r.month != purnimantaMonth) continue;
    rows.add((r.tithi, '${pakshaName(r.tithi)} ${tithiName(r.tithi)}', r.title));
  }
  rows.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final e in rows) (e.$2, e.$3)];
}
