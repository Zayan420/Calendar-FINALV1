import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../core/app_lang.dart';
import '../core/edition.dart';
import '../core/holidays.dart';
import '../core/hindu.dart';
import '../models/event.dart';
import '../models/roster.dart';
import 'package:timezone/timezone.dart' as tz;
import '../core/moon.dart';
import '../core/prayer.dart';
import 'geo_service.dart';
import 'weather_service.dart';

class DayInfo {
  final DateTime date;
  final YMD bn, hj;
  final List<Holiday> holidays;
  final ShiftType? shift;
  final ShiftType? spill;
  final List<CalEvent> events;
  final bool weekend;
  const DayInfo(this.date, this.bn, this.hj, this.holidays, this.shift, this.spill,
      this.events, this.weekend);
}

class AppState extends ChangeNotifier {
  late SharedPreferences prefs;

  AppState() {
    langResolver = langOf;
    partLangResolver = partLang;
    appLangResolver = () => appLang;
    if (isSingleFaithEdition) {
      // একক-ধর্মের সংস্করণ: শুধু সেই ধর্ম চালু, বাকিগুলো বন্ধ ও লুকানো (settings_screen দেখুন)
      faithIslam = editionFaithKey == 'islam';
      faithHindu = editionFaithKey == 'hindu';
      faithChristian = editionFaithKey == 'christian';
      faithBuddhist = editionFaithKey == 'buddhist';
    }
  }

  // ---- ভাষা ও লেখা (প্রতিটি ক্যালেন্ডারের আলাদা) ----
  int langEnglish = Lang.en.index;
  int langBangla = Lang.bn.index;
  int langHijri = Lang.ar.index;
  bool digitsFollowLang = true; // সংখ্যা ভাষা অনুযায়ী (১২৩ / 123 / ١٢٣)
  bool seasonTheme = false; // ঋতু অনুযায়ী অ্যাপের রঙ
  bool faithIslam = true;
  bool faithHindu = false;
  bool faithChristian = false;
  bool faithBuddhist = false;
  // ---- থিম, ভাষা, দুআ, অবস্থান ----
  String uiStyle = 'material'; // material | ios | oneui | glass
  String appLang = 'bn'; // bn | en | ar
  bool showDuaCard = true; // এক নজরে দুআ কার্ড
  bool showAyahCard = true; // এক নজরে আয়াত কার্ড
  bool onlineAyah = true; // ইন্টারনেট থেকে আয়াত
  String preciseLocation = ''; // গ্রাম/ইউনিয়ন/উপজেলা/থানা/জেলা
  double homeLat = 0, homeLon = 0; // বাসার অবস্থান (দুআ সাজেশনের জন্য)
  double lastSpeedMs = 0; // সর্বশেষ আনুমানিক গতি (মি/সে)

  // ---- আকাশ ইফেক্ট ও পঞ্জিকা ----
  bool skyEffects = true; // সূর্য/চাঁদ/মেঘ/বৃষ্টি ইত্যাদির অ্যানিমেশন
  int skyMode = 0; // ০ = লাইভ আবহাওয়া, ১ = বাংলা/ইংরেজি মাস অনুযায়ী, ২ = ম্যানুয়াল
  String skyRegion = 'auto'; // auto | bd | cold
  int skyManual = 0; // ম্যানুয়াল মোডে SkyCond-এর ক্রম
  bool eclipseEffect = true; // চন্দ্রগ্রহণের ইফেক্ট
  bool showArabicDay = true; // শনিবার → ইয়াওমুস সাবত
  bool showPanchang = true; // নক্ষত্র, যোগ, করণ
  bool dateIcon = true; // অ্যাপ আইকনে আজকের তারিখ
  // GitHub ব্যাকআপ (gist) টোকেন — আলাদাভাবে prefs-এ থাকে, exportAll()-এর JSON-এ কখনো যায় না
  String get githubToken => prefs.getString('github_token') ?? '';
  set githubToken(String v) => prefs.setString('github_token', v);
  String githubGistId = ''; // তৈরি হওয়া গিস্টের id (ব্যাকআপ JSON-এর সাথেই সেভ হয়)
  // ---- ক্যালেন্ডারভেদে ইফেক্ট ও ট্যাব ----
  bool fxBangla = true, fxEnglish = true, fxHijri = true;
  Set<String> hiddenTabs = {}; // লুকানো ট্যাবের কী
  Set<String> slotReminders = {}; // নফল/নিষিদ্ধ সময়ের কার্ডে বেল চালু করা স্লটের কী (core/nafl.dart)
  bool fxEnabled(CalKind k) => k == CalKind.bangla ? fxBangla : (k == CalKind.english ? fxEnglish : fxHijri);
  int refreshHz = 0; // স্ক্রিন রিফ্রেশ রেট: 0 = অটো, নইলে ৬০/৯০/১২০/১৬৫
  int dateIconStyle = 0; // 0 ইংরেজি, 1 বাংলা, 2 আরবি সংখ্যা
  int dateIconFont = 0; // অ্যাপ আইকনের রঙ: 0..৫ (নামটি আগের ব্যাকআপের সাথে মিল রাখতে একই)
  bool verticalYear = true; // ক্যালেন্ডারের বাম পাশে সাল লম্বালম্বি
  // আরবি ক্যালেন্ডারের সাল-সংখ্যা / মাসের নাম / সপ্তাহের দিন — প্রতিটির আলাদা ভাষা (চালু থাকলে নিচের ভাষা, বন্ধ থাকলে ক্যালেন্ডারের ভাষা)
  bool hijriNumCustom = false, hijriMonthCustom = false, hijriDayCustom = false;
  int hijriNumLang = 0, hijriMonthLang = 0, hijriDayLang = 0; // Lang.index: 0 বাংলা, 1 English, 2 আরবি
  // রোজা ট্যাবের আলাদা ভাষা: তারিখ-সংখ্যা / মাসের নাম / সপ্তাহের নাম (Lang.index: 0 বাংলা, 1 English, 2 আরবি)
  int rozaNumLang = 0, rozaMonthLang = 0, rozaDayLang = 0;
  bool prayerAlerts = false; // ফরজ নামাযের কার্ডে "সতর্কতা সহ": তাহাজ্জুদ, সাহরি শেষ, মাগরিব/ইফতার শুরুতে নোটিফিকেশন
  bool hijriArabicDays = true; // আরবি ক্যালেন্ডারে সপ্তাহের নাম আরবি-নামে (আস-সাবত / السبت), নইলে সাধারণ (শনি)

  Lang langOf(CalKind k) {
    final i = k == CalKind.english ? langEnglish : (k == CalKind.bangla ? langBangla : langHijri);
    return Lang.values[i.clamp(0, 2)];
  }

  /// অংশভেদে ভাষা (part: 0 সংখ্যা, 1 মাসের নাম, 2 সপ্তাহের দিন); শুধু আরবি ক্যালেন্ডারে আলাদা করা যায়
  Lang partLang(CalKind k, int part) {
    if (k == CalKind.hijri) {
      if (part == 0 && hijriNumCustom) return Lang.values[hijriNumLang.clamp(0, 2)];
      if (part == 1 && hijriMonthCustom) return Lang.values[hijriMonthLang.clamp(0, 2)];
      if (part == 2 && hijriDayCustom) return Lang.values[hijriDayLang.clamp(0, 2)];
    }
    return langOf(k);
  }

  DigitStyle digitsFor(CalKind k) {
    if (k == CalKind.hijri && hijriNumCustom) {
      switch (partLang(k, 0)) {
        case Lang.bn:
          return DigitStyle.bangla;
        case Lang.en:
          return DigitStyle.english;
        case Lang.ar:
          return DigitStyle.arabic;
      }
    }
    if (!digitsFollowLang) return digitStyle;
    switch (langOf(k)) {
      case Lang.bn:
        return DigitStyle.bangla;
      case Lang.en:
        return DigitStyle.english;
      case Lang.ar:
        return DigitStyle.arabic;
    }
  }

  Set<String> get faiths => {
        if (faithIslam) 'islam',
        if (faithHindu) 'hindu',
        if (faithChristian) 'christian',
        if (faithBuddhist) 'buddhist',
      };

  /// বর্তমান বাংলা ঋতু
  Season get currentSeason => seasonOfBanglaMonth(banglaOf(DateTime.now(), banglaAdj).m);

  // ---- সেটিংস ----
  int seedColor = 0xFF00796B;
  ThemeMode themeMode = ThemeMode.system;
  CalKind primary = CalKind.english;
  DigitStyle digitStyle = DigitStyle.bangla;
  int weekStart = 6; // রবি=0 ... শনি=6
  Set<int> weekend = {5, 6}; // শুক্র, শনি
  int hijriAdj = -1; // চাঁদ দেখা অনুযায়ী সমন্বয়
  int banglaAdj = 0;
  Map<String, int> colors = {...holidayDefaultColors, 'weekend': 0xFFE53935};
  /// লেখার রঙ (নিজের পছন্দমতো): dateEn, dateBn, dateAr, duty, sehri, iftar — না থাকলে ডিফল্ট রঙ
  Map<String, int> textColors = {};
  Color? tc(String key) => textColors[key] == null ? null : Color(textColors[key]!);
  Map<String, bool> holidayOn = {for (final k in holidayTypeNames.keys) k: true};
  String holidayUrl = '';
  bool showRoster = true;

  // ---- ফন্ট (Google Fonts নাম; 'system' = ফোনের ডিফল্ট) ----
  String fontEn = 'Poppins';
  String fontBn = 'Anek Bangla';
  String fontAr = 'Amiri';
  // নিজে যোগ করা Google Font (ভাষা অনুযায়ী আলাদা): 'en' / 'bn' / 'ar'
  Map<String, List<String>> customFonts = {'en': [], 'bn': [], 'ar': []};

  // ---- দিন গণনা: "শিরোনাম|yyyy-MM-dd" ----
  List<String> counters = [];

  // ---- বিশ্ব ঘড়ি: "নাম|IANA টাইমজোন" ----
  List<String> clocks = [
    'ঢাকা|Asia/Dhaka',
    'মক্কা|Asia/Riyadh',
    'লন্ডন|Europe/London',
    'নিউ ইয়র্ক|America/New_York',
  ];
  int shiftRemindMin = 60; // -১ = বন্ধ
  bool alarmStyle = true; // রিমাইন্ডার অ্যালার্মের মতো বাজবে (অ্যালার্ম ভলিউম, বারবার, লক স্ক্রিনে পুরো পর্দা)
  bool holidayEve = false; // ছুটির আগের দিন সন্ধ্যা ৮টায় জানান
  int allDayRemindAt = 8 * 60; // সারাদিনের ইভেন্টের রিমাইন্ডার সময়

  // ---- লোকেশন, নামাজ, আবহাওয়া ----
  double lat = 23.8103; // ডিফল্ট: ঢাকা
  double lon = 90.4125;
  String placeName = 'ঢাকা';
  int locIntervalMin = 1; // লোকেশন কত মিনিট পরপর আপডেট (সেটিংস থেকে বদলানো যায়)
  int weatherIntervalMin = 5; // আবহাওয়া কত মিনিট পরপর আপডেট
  bool keepAlive = true; // ব্যাকগ্রাউন্ডেও চালু থাকা (ফোরগ্রাউন্ড সার্ভিস + স্থায়ী নোটিফিকেশন) — লোকেশন/আবহাওয়া/সময় নিজে আপডেট
  bool autoLocDone = false; // একবার: স্বয়ংক্রিয় (GPS) লোকেশন চালু করা হয়েছে কিনা
  bool useGps = false; // অনুমতি চাওয়ার পর সেটিংস থেকে চালু হয়
  int asrFactor = 2; // ২ = হানাফি, ১ = শাফেয়ি
  bool showPrayer = true;
  bool showWeather = true;
  bool prayerRemind = false;
  String countryCode = 'BD'; // বর্তমান স্থানের দেশ (GPS/শহর বাছাই থেকে)
  List<String> adminCodes = []; // ISO 3166-2 কোড (আঞ্চলিক ছুটি মেলাতে)
  List<String> adminNames = []; // জায়গার ইউনিয়ন/উপজেলা/জেলা/বিভাগের নাম
  String tzName = ''; // ম্যানুয়াল শহরের IANA টাইমজোন; GPS হলে ডিভাইসের সময়
  String prayerMethodId = 'auto'; // 'auto' = দেশ অনুযায়ী
  bool showLocalHolidays = true; // বাংলাদেশের বাইরে থাকলে সেই দেশের ছুটিও দেখান
  DateTime? locationAt;
  WeatherData? weather; // সেভ হয় না (আলাদা ক্যাশ)

  void refreshUi() => notifyListeners();

  Future<void> setGpsLocation(double la, double lo) async {
    // আগের জায়গা থেকে প্রায় কত কিমি সরেছে
    final dx = (la - lat) * 111.0;
    final dy = (lo - lon) * 111.0 * math.cos(la * math.pi / 180);
    final movedKm = math.sqrt(dx * dx + dy * dy);
    final wasManual = tzName.isNotEmpty || !useGps;
    final far = movedKm > 15 || wasManual;

    lat = la;
    lon = lo;
    tzName = ''; // GPS হলে ডিভাইসের টাইমজোন
    locationAt = DateTime.now();
    if (far) {
      placeName = 'আপনার বর্তমান অবস্থান';
      countryCode = ''; // নতুন জায়গা — নাম/দেশ পরে বসবে
      adminNames = [];
      adminCodes = [];
    }
    await save();

    if (far || countryCode.isEmpty) {
      final info = await geoService.reverse(la, lo);
      if (info != null) {
        placeName = info.name;
        adminNames = info.admin;
        adminCodes = info.codes;
        if (info.countryCode.isNotEmpty) countryCode = info.countryCode.toUpperCase();
        await save();
      }
    }
    final y = DateTime.now().year;
    ensureHolidays(y);
    ensureHolidays(y + 1);
  }

  Future<void> setManualPlace(String name, double la, double lo,
      {String cc = '', String timezone = '', List<String> admin = const []}) async {
    useGps = false;
    placeName = name;
    adminNames = admin;
    lat = la;
    lon = lo;
    if (cc.isNotEmpty) countryCode = cc.toUpperCase();
    tzName = timezone;
    adminCodes = [];
    await save();
    weatherService.refresh(this, force: true);
    // রাজ্য/প্রদেশের ISO কোড বের করা (আঞ্চলিক ছুটি মেলাতে)
    geoService.reverse(la, lo).then((info) async {
      if (info != null && info.codes.isNotEmpty) {
        adminCodes = info.codes;
        if (adminNames.length <= 1) adminNames = {...adminNames, ...info.admin}.toList();
        await save();
      }
    });
    final y = DateTime.now().year;
    ensureHolidays(y);
    ensureHolidays(y + 1);
  }

  /// অঞ্চল-ভিত্তিক ছুটি (যেমন পার্বত্য জেলা): জায়গার নাম জানা থাকলে মিললে দেখাবে
  bool _inRegion(Holiday h) {
    if (h.regions.isEmpty) return true;
    String norm(String x) => x.toLowerCase().replaceAll(RegExp(r'[\s\-\.]'), '');
    final isCode = RegExp(r'^[A-Za-z]{2}-').hasMatch(h.regions.first);
    if (isCode) {
      // ISO কোড (যেমন US-CA): আমার এলাকার কোড না জানলে আঞ্চলিক ছুটি দেখাব না
      final mine = adminCodes.map(norm).toSet();
      return h.regions.any((r) => mine.contains(norm(r)));
    }
    if (adminNames.isEmpty) return true; // নাম অজানা — দেখানো নিরাপদ
    final here = adminNames.map(norm).toList();
    for (final r in h.regions) {
      final nr = norm(r);
      if (nr.isEmpty) continue;
      if (here.any((a) => a.contains(nr) || nr.contains(a))) return true;
    }
    return false;
  }

  /// এই স্থানের UTC offset (ঘণ্টায়) নির্দিষ্ট দিনে
  double tzHoursFor(DateTime d) {
    try {
      if (tzName.isNotEmpty) {
        final loc = tz.getLocation(tzName);
        return tz.TZDateTime(loc, d.year, d.month, d.day, 12).timeZoneOffset.inMinutes / 60.0;
      }
    } catch (_) {}
    return DateTime(d.year, d.month, d.day, 12).timeZoneOffset.inMinutes / 60.0;
  }

  PrayerMethod get prayerMethod => prayerMethodId == 'auto'
      ? prayerMethods[autoMethodFor(countryCode, lat, lon)]!
      : (prayerMethods[prayerMethodId] ?? prayerMethods['mwl']!);

  /// স্থানের ঘড়ির সময়ে নামাজের তালিকা (UTC-ফ্ল্যাগ DateTime; hour/minute ব্যবহার করুন)
  PrayerDay prayerOn(DateTime d) => prayerFor(
        d,
        lat,
        lon,
        tzHours: tzHoursFor(d),
        asrFactor: asrFactor,
        method: prayerMethod,
      );

  /// ওই দিনের সূর্যোদয়ের মুহূর্ত (UTC)
  DateTime sunriseInstant(DateTime d) {
    final wall = prayerOn(d).sunrise;
    return wall.subtract(Duration(minutes: (tzHoursFor(d) * 60).round()));
  }

  /// ওই দিনের সূর্যাস্তের মুহূর্ত (UTC)
  DateTime sunsetInstant(DateTime d) {
    final wall = prayerOn(d).maghrib;
    return wall.subtract(Duration(minutes: (tzHoursFor(d) * 60).round()));
  }

  // ---- হিন্দু পঞ্জিকা (ক্যাশসহ) ----
  final Map<String, HinduDay> _hinduCache = {};

  DayTimes _dayTimes(DateTime d) =>
      DayTimes(sunriseInstant(d), sunsetInstant(d), sunriseInstant(addDays(d, 1)));

  /// চান্দ্র মাস, রাশি, সংবৎ এবং ওই দিনের ব্রত-পার্বণ
  HinduDay hinduDay(DateTime d) {
    final date = dayOnly(d);
    final key = '${ymd(date)}|${lat.toStringAsFixed(2)}|${lon.toStringAsFixed(2)}|$tzName|${tzHoursFor(date)}';
    final hit = _hinduCache[key];
    if (hit != null) return hit;
    if (_hinduCache.length > 800) _hinduCache.clear();
    final start = DateTime.utc(date.year, date.month, date.day)
        .subtract(Duration(minutes: (tzHoursFor(date) * 60).round()));
    final r = hinduDayOf(
      date: date,
      weekday: sunIdx(date),
      today: _dayTimes(date),
      yesterday: _dayTimes(addDays(date, -1)),
      dayStart: start,
      dayEnd: start.add(const Duration(days: 1)),
    );
    _hinduCache[key] = r;
    return r;
  }

  /// সূর্যোদয়ের সময়ের তিথি (১–৩০)
  int tithiOn(DateTime d) => tithiNumber(sunriseInstant(d));

  /// সূর্যোদয়ের সময় চাঁদের কৌণিক দূরত্ব (আইকন আঁকতে)
  double elongOn(DateTime d) => moonElongation(sunriseInstant(d));

  /// পূর্ণিমা/অমাবস্যা/একাদশী হলে নাম
  String? lunarMark(DateTime d) => lunarMarkOf(tithiOn(d));

  /// বর্তমান সময় সেই স্থানের ঘড়িতে (UTC-ফ্ল্যাগ)
  DateTime nowAtPlace() {
    final n = DateTime.now().toUtc();
    return n.add(Duration(minutes: (tzHoursFor(n) * 60).round()));
  }

  /// সেভ/বদলের পর উইজেট ও নোটিফিকেশন আপডেটের হুক (main.dart-এ বসানো)
  void Function()? onChanged;

  // ---- ডাটা ----
  List<CalEvent> events = [];
  late RosterPattern roster = RosterPattern.defaultPattern(dayOnly(DateTime.now()));
  final HolidayService holidays = HolidayService();

  int colorOfType(String t) => colors[t] ?? 0xFF607D8B;

  Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    final s = prefs.getString('state_v1');
    if (s != null) {
      try {
        importAll(jsonDecode(s) as Map<String, dynamic>);
      } catch (_) {}
    }
    // সরানো ফিচারের (দৈনিক ডায়েরি, জন্মদিন ও বার্ষিকী, যাকাত ক্যালকুলেটর) পুরনো ডেটা — একবারই মোছে।
    // ক্যালেন্ডারের ইভেন্ট (ann_…, hawl_…) এতে মোছে না।
    if (!(prefs.getBool('legacy_features_removed_v1') ?? false)) {
      for (final k in const ['mod_diary', 'mod_diary_mood', 'diary_pin', 'mod_anniversaries', 'mod_zakat']) {
        await prefs.remove(k);
      }
      await prefs.setBool('legacy_features_removed_v1', true);
    }
    // সরানো তাসবিহের (গণনা, দৈনিক লক্ষ্য, ধারা) পুরনো ডেটা — একবারই মোছে।
    if (!(prefs.getBool('legacy_tasbih_removed_v1') ?? false)) {
      await prefs.remove('mod_tasbih');
      await prefs.setBool('legacy_tasbih_removed_v1', true);
    }
    if (isSingleFaithEdition) {
      // রিস্টোরের মাধ্যমেও যেন একক-ধর্মের সংস্করণে অন্য ধর্ম চালু হয়ে না যায়
      faithIslam = editionFaithKey == 'islam';
      faithHindu = editionFaithKey == 'hindu';
      faithChristian = editionFaithKey == 'christian';
      faithBuddhist = editionFaithKey == 'buddhist';
    }
    if (!showIslamFeatures) {
      // হিন্দু/খ্রিস্টান/বৌদ্ধ সংস্করণে আরবি, হিজরি, নামাজ ইত্যাদির কোনো চিহ্ন থাকবে না
      if (appLang == 'ar') appLang = 'bn';
      if (langEnglish >= 2) langEnglish = Lang.en.index;
      if (langBangla >= 2) langBangla = Lang.bn.index;
      if (langHijri >= 2) langHijri = Lang.bn.index;
      if (hijriNumLang >= 2) hijriNumLang = 0;
      if (hijriMonthLang >= 2) hijriMonthLang = 0;
      if (hijriDayLang >= 2) hijriDayLang = 0;
      if (digitStyle == DigitStyle.arabic) digitStyle = DigitStyle.bangla;
      if (dateIconStyle == 2) dateIconStyle = 0;
      showArabicDay = false;
      prayerRemind = false;
      prayerAlerts = false;
      if (rozaNumLang >= 2) rozaNumLang = 0;
      if (rozaMonthLang >= 2) rozaMonthLang = 0;
      if (rozaDayLang >= 2) rozaDayLang = 0;
      slotReminders = {};
      showDuaCard = false;
      clocks = [for (final c in clocks) if (!c.contains('Asia/Riyadh')) c];
      if (clocks.isEmpty) clocks = ['ঢাকা|Asia/Dhaka', 'লন্ডন|Europe/London', 'নিউ ইয়র্ক|America/New_York'];
    }
  }

  Future<void> save() async {
    await prefs.setString('state_v1', jsonEncode(exportAll()));
    notifyListeners();
    onChanged?.call();
  }

  /// ব্যাকআপ (Drive/GitHub) — exportAll()-এর সাথে ডায়েরি, তাসবিহ, যাকাত, অভ্যাস ইত্যাদির মডিউল-ডেটাও
  Map<String, dynamic> exportBackup() => {
        ...exportAll(),
        'modules': {
          for (final k in prefs.getKeys())
            if (k.startsWith('mod_') && prefs.get(k) is String) k: prefs.getString(k),
        },
      };

  Map<String, dynamic> exportAll() => {
        'v': 1,
        'settings': {
          'seedColor': seedColor,
          'themeMode': themeMode.index,
          'primary': primary.index,
          'digitStyle': digitStyle.index,
          'weekStart': weekStart,
          'weekend': weekend.toList(),
          'hijriAdj': hijriAdj,
          'banglaAdj': banglaAdj,
          'colors': colors,
          'textColors': textColors,
          'holidayOn': holidayOn,
          'holidayUrl': holidayUrl,
          'showRoster': showRoster,
          'fontEn': fontEn,
          'fontBn': fontBn,
          'fontAr': fontAr,
          'customFonts': customFonts,
          'clocks': clocks,
          'counters': counters,
          'shiftRemindMin': shiftRemindMin,
          'holidayEve': holidayEve,
          'alarmStyle': alarmStyle,
          'allDayRemindAt': allDayRemindAt,
          'lat': lat,
          'lon': lon,
          'placeName': placeName,
          'githubGistId': githubGistId,
          'useGps': useGps,
          'autoLocDone': autoLocDone,
          'keepAlive': keepAlive,
          'locIntervalMin': locIntervalMin,
          'weatherIntervalMin': weatherIntervalMin,
          'asrFactor': asrFactor,
          'showPrayer': showPrayer,
          'showWeather': showWeather,
          'prayerRemind': prayerRemind,
          'countryCode': countryCode,
          'tzName': tzName,
          'adminNames': adminNames,
          'adminCodes': adminCodes,
          'prayerMethodId': prayerMethodId,
          'showLocalHolidays': showLocalHolidays,
          'langEnglish': langEnglish,
          'langBangla': langBangla,
          'langHijri': langHijri,
          'digitsFollowLang': digitsFollowLang,
          'seasonTheme': seasonTheme,
          'faithIslam': faithIslam,
          'faithHindu': faithHindu,
          'faithChristian': faithChristian,
          'faithBuddhist': faithBuddhist,
          'uiStyle': uiStyle,
          'appLang': appLang,
          'showDuaCard': showDuaCard,
          'showAyahCard': showAyahCard,
          'onlineAyah': onlineAyah,
          'preciseLocation': preciseLocation,
          'homeLat': homeLat,
          'homeLon': homeLon,
          'skyEffects': skyEffects,
          'skyMode': skyMode,
          'skyRegion': skyRegion,
          'skyManual': skyManual,
          'eclipseEffect': eclipseEffect,
          'showArabicDay': showArabicDay,
          'showPanchang': showPanchang,
          'verticalYear': verticalYear,
          'hijriArabicDays': hijriArabicDays,
          'rozaNumLang': rozaNumLang,
          'rozaMonthLang': rozaMonthLang,
          'rozaDayLang': rozaDayLang,
          'prayerAlerts': prayerAlerts,
          'hijriNumCustom': hijriNumCustom,
          'hijriMonthCustom': hijriMonthCustom,
          'hijriDayCustom': hijriDayCustom,
          'hijriNumLang': hijriNumLang,
          'hijriMonthLang': hijriMonthLang,
          'hijriDayLang': hijriDayLang,
          'dateIcon': dateIcon,
          'fxBangla': fxBangla,
          'fxEnglish': fxEnglish,
          'fxHijri': fxHijri,
          'hiddenTabs': hiddenTabs.toList(),
          'slotReminders': slotReminders.toList(),
          'dateIconStyle': dateIconStyle,
          'refreshHz': refreshHz,
          'dateIconFont': dateIconFont,
        },
        'events': events.map((e) => e.toJson()).toList(),
        'roster': roster.toJson(),
        'custom': holidays.custom.map((h) => h.toJson()).toList(),
      };

  void importAll(Map<String, dynamic> j) {
    final mods = j['modules'];
    if (mods is Map) {
      mods.forEach((k, v) {
        if (k is String && k.startsWith('mod_') && v is String) prefs.setString(k, v);
      });
    }
    final s = (j['settings'] ?? <String, dynamic>{}) as Map<String, dynamic>;
    seedColor = s['seedColor'] ?? seedColor;
    themeMode = ThemeMode.values[s['themeMode'] ?? themeMode.index];
    primary = CalKind.values[s['primary'] ?? primary.index];
    digitStyle = DigitStyle.values[s['digitStyle'] ?? digitStyle.index];
    weekStart = s['weekStart'] ?? weekStart;
    weekend = (s['weekend'] as List?)?.map((e) => e as int).toSet() ?? weekend;
    hijriAdj = s['hijriAdj'] ?? hijriAdj;
    banglaAdj = s['banglaAdj'] ?? banglaAdj;
    colors = {...colors, ...Map<String, int>.from(s['colors'] ?? {})};
    textColors = Map<String, int>.from(s['textColors'] ?? {});
    holidayOn = {...holidayOn, ...Map<String, bool>.from(s['holidayOn'] ?? {})};
    holidayUrl = s['holidayUrl'] ?? holidayUrl;
    showRoster = s['showRoster'] ?? showRoster;
    fontEn = s['fontEn'] ?? fontEn;
    fontBn = s['fontBn'] ?? fontBn;
    fontAr = s['fontAr'] ?? fontAr;
    final cf = s['customFonts'];
    if (cf is Map) {
      customFonts = {
        for (final k in const ['en', 'bn', 'ar']) k: [for (final x in (cf[k] is List ? cf[k] as List : const [])) x.toString()],
      };
    }
    clocks = ((s['clocks'] as List?) ?? clocks).cast<String>();
    counters = ((s['counters'] as List?) ?? counters).cast<String>();
    shiftRemindMin = s['shiftRemindMin'] ?? shiftRemindMin;
    holidayEve = s['holidayEve'] ?? holidayEve;
    alarmStyle = s['alarmStyle'] ?? alarmStyle;
    allDayRemindAt = s['allDayRemindAt'] ?? allDayRemindAt;
    lat = (s['lat'] as num?)?.toDouble() ?? lat;
    lon = (s['lon'] as num?)?.toDouble() ?? lon;
    placeName = s['placeName'] ?? placeName;
    githubGistId = s['githubGistId'] ?? githubGistId;
    useGps = s['useGps'] ?? useGps;
    autoLocDone = s['autoLocDone'] ?? autoLocDone;
    keepAlive = s['keepAlive'] ?? keepAlive;
    locIntervalMin = ((s['locIntervalMin'] ?? locIntervalMin) as num).toInt().clamp(1, 43200).toInt();
    weatherIntervalMin = ((s['weatherIntervalMin'] ?? weatherIntervalMin) as num).toInt().clamp(1, 43200).toInt();
    asrFactor = s['asrFactor'] ?? asrFactor;
    showPrayer = s['showPrayer'] ?? showPrayer;
    showWeather = s['showWeather'] ?? showWeather;
    prayerRemind = s['prayerRemind'] ?? prayerRemind;
    countryCode = s['countryCode'] ?? countryCode;
    tzName = s['tzName'] ?? tzName;
    adminNames = ((s['adminNames'] as List?) ?? const []).cast<String>();
    adminCodes = ((s['adminCodes'] as List?) ?? const []).cast<String>();
    prayerMethodId = s['prayerMethodId'] ?? prayerMethodId;
    showLocalHolidays = s['showLocalHolidays'] ?? showLocalHolidays;
    langEnglish = s['langEnglish'] ?? langEnglish;
    langBangla = s['langBangla'] ?? langBangla;
    langHijri = s['langHijri'] ?? langHijri;
    digitsFollowLang = s['digitsFollowLang'] ?? digitsFollowLang;
    seasonTheme = s['seasonTheme'] ?? seasonTheme;
    faithIslam = s['faithIslam'] ?? faithIslam;
    faithHindu = s['faithHindu'] ?? faithHindu;
    faithChristian = s['faithChristian'] ?? faithChristian;
    faithBuddhist = s['faithBuddhist'] ?? faithBuddhist;
    uiStyle = 'material'; // "অ্যাপের সাজ" অপশন সরানো হয়েছে — সবসময় ডিফল্ট
    appLang = s['appLang'] ?? appLang;
    showDuaCard = s['showDuaCard'] ?? showDuaCard;
    showAyahCard = s['showAyahCard'] ?? showAyahCard;
    onlineAyah = s['onlineAyah'] ?? onlineAyah;
    preciseLocation = s['preciseLocation'] ?? preciseLocation;
    homeLat = (s['homeLat'] as num?)?.toDouble() ?? homeLat;
    homeLon = (s['homeLon'] as num?)?.toDouble() ?? homeLon;
    skyEffects = s['skyEffects'] ?? skyEffects;
    skyMode = s['skyMode'] ?? skyMode;
    skyRegion = s['skyRegion'] ?? skyRegion;
    skyManual = s['skyManual'] ?? skyManual;
    eclipseEffect = s['eclipseEffect'] ?? eclipseEffect;
    showArabicDay = s['showArabicDay'] ?? showArabicDay;
    showPanchang = s['showPanchang'] ?? showPanchang;
    verticalYear = s['verticalYear'] ?? verticalYear;
    hijriArabicDays = s['hijriArabicDays'] ?? hijriArabicDays;
    rozaNumLang = ((s['rozaNumLang'] ?? rozaNumLang) as int).clamp(0, 2).toInt();
    rozaMonthLang = ((s['rozaMonthLang'] ?? rozaMonthLang) as int).clamp(0, 2).toInt();
    rozaDayLang = ((s['rozaDayLang'] ?? rozaDayLang) as int).clamp(0, 2).toInt();
    prayerAlerts = s['prayerAlerts'] ?? prayerAlerts;
    refreshHz = s['refreshHz'] ?? refreshHz;
    hijriNumCustom = s['hijriNumCustom'] ?? hijriNumCustom;
    hijriMonthCustom = s['hijriMonthCustom'] ?? hijriMonthCustom;
    hijriDayCustom = s['hijriDayCustom'] ?? hijriDayCustom;
    hijriNumLang = s['hijriNumLang'] ?? hijriNumLang;
    hijriMonthLang = s['hijriMonthLang'] ?? hijriMonthLang;
    hijriDayLang = s['hijriDayLang'] ?? hijriDayLang;
    dateIcon = s['dateIcon'] ?? dateIcon;
    fxBangla = s['fxBangla'] ?? fxBangla;
    fxEnglish = s['fxEnglish'] ?? fxEnglish;
    fxHijri = s['fxHijri'] ?? fxHijri;
    hiddenTabs = (s['hiddenTabs'] as List?)?.map((e) => e.toString()).toSet() ?? hiddenTabs;
    slotReminders = (s['slotReminders'] as List?)?.map((e) => e.toString()).toSet() ?? slotReminders;
    dateIconStyle = s['dateIconStyle'] ?? dateIconStyle;
    dateIconFont = s['dateIconFont'] ?? dateIconFont;

    if (j['events'] != null) {
      events = (j['events'] as List)
          .map((e) => CalEvent.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (j['roster'] != null) {
      roster = RosterPattern.fromJson(j['roster'] as Map<String, dynamic>);
    }
    if (j['custom'] != null) {
      holidays.custom = (j['custom'] as List)
          .map((e) => Holiday.fromJson(e as Map<String, dynamic>))
          .toList();
    }
  }

  // ---- ছুটির তালিকা লোড ----
  Future<void> ensureHolidays(int y) async {
    if (await holidays.ensureLocal(y, prefs)) {
      notifyListeners();
      onChanged?.call();
    }
    if (showLocalHolidays &&
        countryCode.isNotEmpty &&
        countryCode != 'BD' &&
        await holidays.ensureCountry(countryCode, y, prefs)) {
      notifyListeners();
      onChanged?.call();
    }
    if (holidayUrl.isNotEmpty && await holidays.refreshRemote(y, prefs, holidayUrl)) {
      notifyListeners();
      onChanged?.call();
    }
  }

  // ---- ইভেন্ট ----
  Future<void> upsertEvent(CalEvent e) async {
    final i = events.indexWhere((x) => x.id == e.id);
    if (i >= 0) {
      events[i] = e;
    } else {
      events.add(e);
    }
    await save();
  }

  Future<void> deleteEvent(String id) async {
    events.removeWhere((e) => e.id == id);
    await save();
  }

  // ---- একটি দিনের সব তথ্য ----
  DayInfo info(DateTime d) {
    final date = dayOnly(d);
    final hol = holidays
        .on(date, hijriAdj,
            showLocalHolidays && countryCode != 'BD' ? countryCode : null)
        .where((h) => holidayOn[h.type] ?? true)
        .where((h) => holidayTypeAllowed(h.type) && !(h.type != editionHolidayType && (isOtherFaithName(h.name) || isOtherFaithName(h.note))))
        .where(_inRegion)
        .toList();
    if (showTithiFeatures && (holidayOn['hindu'] ?? true)) {
      // তিথি-গণনা থেকে প্রধান হিন্দু পার্বণ (সরকারি তালিকায় না থাকলে) — ছুটি নয়, শুধু বিশেষ দিন
      for (final o in hinduDay(date).festivals) {
        if (hol.any((h) => h.type == 'hindu' && o.match.any((w) => h.name.contains(w)))) continue;
        hol.add(Holiday(key: 'hd_${o.key}', name: o.title, type: 'hindu', date: date, note: o.note, off: false));
      }
    }
    final ev = events.where((e) => e.occursOn(date)).toList()
      ..sort((a, b) => (a.allDay ? -1 : a.startMin).compareTo(b.allDay ? -1 : b.startMin));
    return DayInfo(
      date,
      banglaOf(date, banglaAdj),
      hijriOf(date, hijriAdj),
      hol,
      showRoster ? roster.shiftFor(date) : null,
      showRoster ? roster.spilloverFromYesterday(date) : null,
      ev,
      weekend.contains(sunIdx(date)),
    );
  }
}

final appState = AppState();
