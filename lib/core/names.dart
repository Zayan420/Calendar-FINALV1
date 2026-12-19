// ভাষা (বাংলা / English / العربية), ঋতু ও আরবি দিনের নাম।
// প্রতিটি ক্যালেন্ডারের ভাষা আলাদাভাবে সেটিংস থেকে বদলানো যায়।
import 'cal.dart';

enum Lang { bn, en, ar }

String langLabel(Lang l) => const {Lang.bn: 'বাংলা', Lang.en: 'English', Lang.ar: 'العربية'}[l]!;

/// AppState বসিয়ে দেয় (cal.dart থেকে AppState-এ সরাসরি নির্ভরতা এড়াতে)
Lang Function(CalKind) langResolver = (k) =>
    k == CalKind.english ? Lang.en : (k == CalKind.hijri ? Lang.ar : Lang.bn);

/// অংশভেদে ভাষা: part 0 = সংখ্যা/সাল, 1 = মাসের নাম, 2 = সপ্তাহের দিন (আরবি ক্যালেন্ডারে আলাদা করা যায়; AppState বসিয়ে দেয়)
Lang Function(CalKind, int) partLangResolver = (k, p) => langResolver(k);

String _p(List<String> t, Lang l) => t[l.index];

// ---------- সপ্তাহের দিন (রবি = 0) ----------
const _wdFull = [
  ['রবিবার', 'Sunday', 'الأحد'],
  ['সোমবার', 'Monday', 'الاثنين'],
  ['মঙ্গলবার', 'Tuesday', 'الثلاثاء'],
  ['বুধবার', 'Wednesday', 'الأربعاء'],
  ['বৃহস্পতিবার', 'Thursday', 'الخميس'],
  ['শুক্রবার', 'Friday', 'الجمعة'],
  ['শনিবার', 'Saturday', 'السبت'],
];
const _wdShort = [
  ['রবি', 'Sun', 'أحد'],
  ['সোম', 'Mon', 'اثنين'],
  ['মঙ্গল', 'Tue', 'ثلاثاء'],
  ['বুধ', 'Wed', 'أربعاء'],
  ['বৃহঃ', 'Thu', 'خميس'],
  ['শুক্র', 'Fri', 'جمعة'],
  ['শনি', 'Sat', 'سبت'],
];

String wdFull(CalKind k, int i) => _p(_wdFull[i % 7], partLangResolver(k, 2));

/// নির্দিষ্ট ভাষায় সপ্তাহের দিন (রবি = 0) — রোজা ট্যাবের আলাদা ভাষা-সেটিংসের জন্য
String wdFullL(int i, Lang l) => _p(_wdFull[i % 7], l);
String wdShortL(int i, Lang l) => _p(_wdShort[i % 7], l);
String wdShort(CalKind k, int i) => _p(_wdShort[i % 7], partLangResolver(k, 2));

// ---------- মাসের নাম ----------
const _greg = [
  ['জানুয়ারি', 'January', 'يناير'],
  ['ফেব্রুয়ারি', 'February', 'فبراير'],
  ['মার্চ', 'March', 'مارس'],
  ['এপ্রিল', 'April', 'أبريل'],
  ['মে', 'May', 'مايو'],
  ['জুন', 'June', 'يونيو'],
  ['জুলাই', 'July', 'يوليو'],
  ['আগস্ট', 'August', 'أغسطس'],
  ['সেপ্টেম্বর', 'September', 'سبتمبر'],
  ['অক্টোবর', 'October', 'أكتوبر'],
  ['নভেম্বর', 'November', 'نوفمبر'],
  ['ডিসেম্বর', 'December', 'ديسمبر'],
];
const _bn = [
  ['বৈশাখ', 'Boishakh', 'بيشاخ'],
  ['জ্যৈষ্ঠ', 'Joishtho', 'جيشتو'],
  ['আষাঢ়', 'Asharh', 'أشار'],
  ['শ্রাবণ', 'Srabon', 'شرابون'],
  ['ভাদ্র', 'Bhadro', 'بهادرو'],
  ['আশ্বিন', 'Ashwin', 'أشين'],
  ['কার্তিক', 'Kartik', 'كارتيك'],
  ['অগ্রহায়ণ', 'Ogrohayon', 'أغراهايون'],
  ['পৌষ', 'Poush', 'بوش'],
  ['মাঘ', 'Magh', 'ماغ'],
  ['ফাল্গুন', 'Falgun', 'فالغون'],
  ['চৈত্র', 'Choitro', 'تشيترو'],
];
const _hj = [
  ['মুহাররম', 'Muharram', 'مُحَرَّم'],
  ['সফর', 'Safar', 'صَفَر'],
  ['রবিউল আউয়াল', "Rabi' al-Awwal", 'رَبِيع الأوَّل'],
  ['রবিউস সানি', "Rabi' al-Thani", 'رَبِيع الثاني'],
  ['জুমাদাল উলা', 'Jumada al-Ula', 'جُمادى الأولى'],
  ['জুমাদাস সানি', 'Jumada al-Akhira', 'جُمادى الآخرة'],
  ['রজব', 'Rajab', 'رَجَب'],
  ['শাবান', "Sha'ban", 'شَعْبان'],
  ['রমজান', 'Ramadan', 'رَمَضان'],
  ['শাওয়াল', 'Shawwal', 'شَوَّال'],
  ['জিলকদ', "Dhu al-Qa'dah", 'ذو القَعدة'],
  ['জিলহজ', 'Dhu al-Hijjah', 'ذو الحِجَّة'],
];

String monthNameL(CalKind k, int m, Lang l) {
  final t = k == CalKind.english ? _greg : (k == CalKind.bangla ? _bn : _hj);
  return _p(t[(m - 1) % 12], l);
}

/// ক্যালেন্ডারের শেষে বর্ষের নাম (বঙ্গাব্দ / হিজরি / খ্রিস্টাব্দ)
String eraName(CalKind k) {
  final l = langResolver(k);
  switch (k) {
    case CalKind.english:
      return _p(['খ্রিস্টাব্দ', 'AD', 'م'], l);
    case CalKind.bangla:
      return _p(['বঙ্গাব্দ', 'Bangabda', 'بنغابدا'], l);
    case CalKind.hijri:
      return _p(['হিজরি', 'AH', 'هـ'], l);
  }
}

String calTitle(CalKind k) {
  final l = langResolver(k);
  switch (k) {
    case CalKind.english:
      return _p(['ইংরেজি ক্যালেন্ডার', 'English Calendar', 'التقويم الميلادي'], l);
    case CalKind.bangla:
      return _p(['বাংলা ক্যালেন্ডার', 'Bangla Calendar', 'التقويم البنغالي'], l);
    case CalKind.hijri:
      return _p(['আরবি ক্যালেন্ডার', 'Hijri Calendar', 'التقويم الهجري'], l);
  }
}

// ---------- ঋতু (বাংলাদেশের ৬ ঋতু; প্রতিটি ২ বাংলা মাস) ----------
class Season {
  final List<String> name; // bn, en, ar
  final List<String> months; // কোন কোন মাস (বাংলা)
  final int seed; // গাঢ় থিম রঙ
  final String emoji;
  const Season(this.name, this.months, this.seed, this.emoji);
}

const seasons = <Season>[
  Season(['গ্রীষ্মকাল', 'Summer', 'الصيف'], ['বৈশাখ', 'জ্যৈষ্ঠ'], 0xFFB84A0E, '☀️'),
  Season(['বর্ষাকাল', 'Monsoon', 'موسم الأمطار'], ['আষাঢ়', 'শ্রাবণ'], 0xFF16508F, '🌧️'),
  Season(['শরৎকাল', 'Autumn', 'الخريف'], ['ভাদ্র', 'আশ্বিন'], 0xFF0B7A75, '🌾'),
  Season(['হেমন্তকাল', 'Late Autumn', 'أواخر الخريف'], ['কার্তিক', 'অগ্রহায়ণ'], 0xFF9A6A12, '🍂'),
  Season(['শীতকাল', 'Winter', 'الشتاء'], ['পৌষ', 'মাঘ'], 0xFF2F4D6B, '❄️'),
  Season(['বসন্তকাল', 'Spring', 'الربيع'], ['ফাল্গুন', 'চৈত্র'], 0xFFB0305E, '🌸'),
];

/// বাংলা মাস (১–১২) থেকে ঋতু
Season seasonOfBanglaMonth(int bm) => seasons[((bm - 1) % 12) ~/ 2];

String seasonName(Season s, Lang l) => _p(s.name, l);

/// ক্যালেন্ডারের বাইরের পর্দায় (টুল, আবহাওয়া ইত্যাদি) ব্যবহার: অ্যাপের মূল (বাংলা) ভাষা
String uiWd(int i) => _p(_wdFull[i % 7], langResolver(CalKind.bangla));
String uiMonth(int m) => monthNameL(CalKind.english, m, langResolver(CalKind.bangla));

// ---------- আরবি নামে সপ্তাহের দিন (রবি = 0) ----------
const _arDayAr = ['الأَحَدُ', 'الاثْنَيْنِ', 'الثُّلَاثَاءُ', 'الأَرْبِعَاءُ', 'الخَمِيسُ', 'الجُمُعَةُ', 'السَّبْتُ'];
const _arDayBn = ['আল-আহাদ', 'আল-ইসনাইন', 'আস-সুলাসা', 'আল-আরবিআ', 'আল-খামিস', 'আল-জুমুআ', 'আস-সাবত'];
const _arDayEn = ['al-Ahad', 'al-Ithnayn', 'ath-Thulatha', "al-Arbi'a", 'al-Khamis', "al-Jumu'ah", 'as-Sabt'];

/// আরবি নামে সপ্তাহের দিন — শুধু একটি ভাষায় (আরবি লেখা / বাংলা / English), মিশিয়ে নয়।
/// যেমন শনিবার → السَّبْتُ  /  আস-সাবত  /  as-Sabt
String arabicDayText(int i, Lang l) =>
    l == Lang.ar ? _arDayAr[i % 7] : (l == Lang.en ? _arDayEn[i % 7] : _arDayBn[i % 7]);

/// ডিফল্টভাবে আরবি ক্যালেন্ডারের ভাষা অনুসরণ করে (সেটিংসে আরবি ক্যালেন্ডারের ভাষা বাংলা দিলে বাংলায়, আরবি দিলে আরবিতে)
String arabicDayName(int i, {Lang? lang}) => arabicDayText(i, lang ?? partLangResolver(CalKind.hijri, 2));
