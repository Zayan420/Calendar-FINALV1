// নফল নামাযের সময় ও নামাযের নিষিদ্ধ সময় (হিসাব + বিবরণ)। সব সময় আনুমানিক; ক্যালকুলেশন-পদ্ধতিভেদে কয়েক মিনিট এদিক-ওদিক হতে পারে।
// PrayerDay-এর সময়গুলো "দেয়ালঘড়ির" (wall) সময়, তাই এখানেও wall-সময়েই কাজ হয়।
import 'prayer.dart';
import 'cal.dart';

enum SlotIcon { sun, sunrise, sunset, moon, moonStar, cloudSun }

class TimeSlot {
  final String key; // reminder/ডিটেইলের কী
  final String name;
  final DateTime? start, end; // null = অনির্দিষ্ট ("--:--")
  final SlotIcon icon;
  final bool forbidden;
  final bool special; // ⓘ (বিশেষ নোট আছে)
  final bool badge; // সিল-টিক (বিশেষ মর্যাদা)
  final String summary; // এক-দুই লাইনের সারকথা
  final String detail; // বিস্তারিত (ট্যাপ করলে)
  const TimeSlot({
    required this.key,
    required this.name,
    required this.start,
    required this.end,
    required this.icon,
    required this.summary,
    required this.detail,
    this.forbidden = false,
    this.special = false,
    this.badge = false,
  });

  /// রিমাইন্ডারের মুহূর্ত: শুরুর সময়; শুরু অনির্দিষ্ট হলে (তাহাজ্জুদ) শেষের ৪৫ মিনিট আগে
  DateTime? get remindAt => start ?? end?.subtract(const Duration(minutes: 45));

  String get remindBody {
    if (forbidden) return '$name — এই সময়ে নফল নামায পড়া নিষেধ';
    if (start == null) return '$name-এর সময় শেষ হতে আর প্রায় ৪৫ মিনিট';
    return '$name নামাযের সময় শুরু হয়েছে';
  }
}

DateTime _m(DateTime t, int min) => t.add(Duration(minutes: min));

/// নফল নামায: তাহাজ্জুদ, ইশরাক, চাশত, যাওয়াল, আউয়াবীন
List<TimeSlot> naflSlots(PrayerDay p) {
  final dayMin = p.maghrib.difference(p.sunrise).inMinutes;
  final noonForbiddenStart = _m(p.dhuhr, -6);
  final chashtStart = _m(p.sunrise, (dayMin / 4).round()); // দিনের এক-চতুর্থাংশ পার হওয়ার পর
  return [
    TimeSlot(
      key: 'tahajjud',
      name: 'তাহাজ্জুদ',
      start: null,
      end: _m(p.fajr, -5),
      icon: SlotIcon.moonStar,
      badge: true,
      summary: 'ইশার পর ঘুমিয়ে শেষ রাতে — সুবহে সাদিকের আগে পর্যন্ত',
      detail: 'ইশার নামায ও কিছুক্ষণ ঘুমের পর শেষ রাতে সুবহে সাদিকের (ফজরের ওয়াক্ত শুরুর) আগ পর্যন্ত এই নফল নামায পড়া হয়। '
          'সাধারণত ২ থেকে ১২ রাকাত (২-২ রাকাত করে)।\n\n'
          'রাতের শেষ তৃতীয়াংশ দোয়া কবুলের বিশেষ সময় বলে হাদিসে এসেছে। '
          'এখানে "শেষ" সময়টি সতর্কতার জন্য ফজরের ওয়াক্ত শুরুর ৫ মিনিট আগে দেখানো হয়েছে।',
    ),
    TimeSlot(
      key: 'ishraq',
      name: 'ইশরাক',
      start: _m(p.sunrise, 15),
      end: _m(noonForbiddenStart, -1),
      icon: SlotIcon.sunrise,
      special: true,
      summary: 'সূর্যোদয়ের প্রায় ১৫ মিনিট পর — ২ বা ৪ রাকাত',
      detail: 'সূর্য ওঠার পর মাকরুহ সময় (প্রায় ১৪–১৫ মিনিট) পার হলে ইশরাকের ওয়াক্ত শুরু হয়। সাধারণত ২ বা ৪ রাকাত পড়া হয়।\n\n'
          'ফজরের জামাতের পর একই জায়গায় বসে আল্লাহর জিকির করে সূর্য ওঠার পর ২ রাকাত পড়লে হজ্জ ও উমরার পূর্ণ সওয়াবের কথা '
          'তিরমিযির একটি হাদিসে এসেছে (মুহাদ্দিসগণ হাদিসটিকে হাসান বলেছেন)।\n\n'
          'ওয়াক্ত চাশতের সাথে মিলিত — বিস্তারিত ফিকহি মতভেদ থাকলে আপনার আলেমের নির্দেশনা অনুসরণ করুন।',
    ),
    TimeSlot(
      key: 'chasht',
      name: 'চাশত',
      start: chashtStart,
      end: _m(noonForbiddenStart, -1),
      icon: SlotIcon.cloudSun,
      special: true,
      summary: 'দিনের এক-চতুর্থাংশ পার হলে — দুপুরের আগ পর্যন্ত',
      detail: 'সূর্য কিছুটা ওপরে ওঠার পর থেকে দুপুরের (ইস্তিওয়া/যাওয়ালের) আগ পর্যন্ত চাশতের ওয়াক্ত। দিনের প্রায় এক-চতুর্থাংশ পার হওয়ার পর পড়া উত্তম। '
          'কমপক্ষে ২ রাকাত, সর্বোচ্চ ১২ রাকাত (২-২ করে); ৮ রাকাত বেশি প্রচলিত।\n\n'
          'সহিহ মুসলিমের হাদিস অনুযায়ী, প্রতিদিন সকালে মানুষের প্রতিটি জোড়ার ওপর সদকা ওয়াজিব হয়; দুই রাকাত চাশত তার জন্য যথেষ্ট।',
    ),
    TimeSlot(
      key: 'zawal',
      name: 'যাওয়াল',
      start: p.dhuhr,
      end: null,
      icon: SlotIcon.sun,
      summary: 'সূর্য ঢলার পর — যোহরের ওয়াক্ত শুরু',
      detail: 'সূর্য মধ্য আকাশ থেকে ঢলে পড়ার সময়কে যাওয়াল বলে; এখান থেকেই যোহরের ওয়াক্ত শুরু। '
          'যোহরের আগে ৪ রাকাত সুন্নাত/নফল পড়ার কথা হাদিসে আছে।\n\n'
          'যাওয়ালের সময় আলাদা কোনো নফল নামায নিয়ে আলেমদের মধ্যে মতভেদ আছে — আপনার মাযহাব ও আলেমের নির্দেশনা অনুসরণ করুন।',
    ),
    TimeSlot(
      key: 'awwabin',
      name: 'আউয়াবীন',
      start: _m(p.maghrib, 10),
      end: p.isha,
      icon: SlotIcon.moon,
      summary: 'মাগরিবের পর থেকে ইশার আগ পর্যন্ত',
      detail: 'মাগরিবের ফরজ ও সুন্নাতের পর থেকে ইশার ওয়াক্তের আগ পর্যন্ত এই নফল পড়া হয়। অনেক আলেম ৬ রাকাত (২-২ করে) পড়ার কথা বলেছেন; কেউ কেউ ২ থেকে ২০ রাকাত পর্যন্ত বলেছেন। '
          'একে সালাতুল আউয়াবীনও বলা হয়।',
    ),
  ];
}

/// নামাযের নিষিদ্ধ সময়: সূর্যোদয়, দুপুর (ইস্তিওয়া), সূর্যাস্ত
List<TimeSlot> forbiddenSlots(PrayerDay p) {
  return [
    TimeSlot(
      key: 'f_sunrise',
      name: 'সূর্যোদয়',
      start: p.sunrise,
      end: _m(p.sunrise, 14),
      icon: SlotIcon.sunrise,
      forbidden: true,
      summary: 'সূর্য ওঠা শুরু থেকে পুরোপুরি ওপরে ওঠা পর্যন্ত',
      detail: 'সূর্য ওঠার শুরু থেকে পুরোপুরি ওপরে ওঠা পর্যন্ত (প্রায় ১৪–১৫ মিনিট) নফল নামায পড়া নিষেধ।\n\n'
          'সহিহ মুসলিমের হাদিসে (উকবা ইবনে আমির রা.) তিন সময়ে নামায পড়া ও মৃতদের দাফন করা থেকে নিষেধ করার কথা আছে: '
          'সূর্যোদয়ের সময়, ঠিক দুপুরে সূর্য মাথার ওপর থাকার সময় এবং সূর্যাস্তের সময়। '
          'বিস্তারিত বিধান (ফরজ কাযা, জানাযা, তিলাওয়াতের সিজদা ইত্যাদি) মাযহাবভেদে ভিন্ন — আপনার আলেমের সাথে মিলিয়ে নিন।',
    ),
    TimeSlot(
      key: 'f_noon',
      name: 'দুপুর',
      start: _m(p.dhuhr, -6),
      end: _m(p.dhuhr, -1),
      icon: SlotIcon.sun,
      forbidden: true,
      summary: 'সূর্য ঠিক মাথার ওপরে থাকার সময় (ইস্তিওয়া)',
      detail: 'সূর্য ঠিক মধ্য আকাশে স্থির থাকার সময় (ইস্তিওয়া) — যোহরের ওয়াক্ত শুরুর কয়েক মিনিট আগ পর্যন্ত — নফল নামায পড়া নিষেধ।\n\n'
          'কোনো কোনো মাযহাবে শুক্রবার জুমার দিনে এ সময়ের বিধানে ভিন্নতা আছে; আপনার আলেমের নির্দেশনা অনুসরণ করুন।',
    ),
    TimeSlot(
      key: 'f_sunset',
      name: 'সূর্যাস্ত',
      start: _m(p.maghrib, -15),
      end: p.maghrib,
      icon: SlotIcon.sunset,
      forbidden: true,
      special: true,
      summary: 'সূর্য ডোবার আগের প্রায় ১৫ মিনিট থেকে ডোবা পর্যন্ত',
      detail: 'সূর্য ডোবার ঠিক আগের প্রায় ১৫ মিনিট থেকে পুরোপুরি ডোবা পর্যন্ত নফল নামায পড়া নিষেধ।\n\n'
          'বিশেষ নোট: হানাফি মাযহাব অনুযায়ী সেদিনের আসরের নামায তখনও না পড়া থাকলে সূর্যাস্তের সময়ও সেটি পড়ে নেওয়া যায় '
          '(যদিও ইচ্ছাকৃত দেরি করা গুনাহ)। অন্য মাযহাবে বিধান ভিন্ন হতে পারে — আলেমের সাথে মিলিয়ে নিন।',
    ),
  ];
}

/// বর্তমান বা ঠিক পরের স্লটের ক্রম; সব শেষ হলে -1
int currentOrNextSlot(List<TimeSlot> slots, DateTime nowWall) {
  for (var i = 0; i < slots.length; i++) {
    final s = slots[i];
    final st = s.start, en = s.end;
    if (st != null && en != null) {
      if (nowWall.isBefore(en)) return i;
    } else if (st != null) {
      // শেষ অনির্দিষ্ট (যাওয়াল): শুরুর পরে দেড় ঘণ্টা পর্যন্ত "বর্তমান" ধরা যায়
      if (nowWall.isBefore(st.add(const Duration(minutes: 90)))) return i;
    } else if (en != null) {
      if (nowWall.isBefore(en)) return i;
    }
  }
  return -1;
}

/// ক্রম অনুযায়ী অবস্থা: 0 = ভবিষ্যৎ, 1 = চলছে, 2 = পার হয়ে গেছে
int slotState(TimeSlot s, DateTime nowWall) {
  final st = s.start, en = s.end;
  if (en != null && !nowWall.isBefore(en)) return 2;
  if (st != null && nowWall.isBefore(st)) return 0;
  if (st == null && en != null) return 1; // তাহাজ্জুদ: শুরু অনির্দিষ্ট
  return 1;
}

String formatSlotTime(DateTime? t, DigitStyle ds) {
  if (t == null) return '--:--';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '${digits(h, ds)}:${digits(m, ds)}';
}

/// ফরজ নামায (ফজর, যোহর, আসর, মাগরিব, ইশা) — ওয়াক্তের শুরু-শেষ।
/// শেষ = পরের ওয়াক্তের শুরুর ১ মিনিট আগে; আসরের শেষ = সূর্যাস্তের ৩ মিনিট আগে; ইশার শেষ = পরদিনের সাহরি শেষ (ফজরের ৫ মিনিট আগে)।
/// [nextFajr] = পরদিনের ফজরের শুরু।
List<TimeSlot> fardSlots(PrayerDay p, DateTime nextFajr) {
  return [
    TimeSlot(
      key: 'p_fajr',
      name: 'ফজর',
      start: p.fajr,
      end: _m(p.sunrise, -1),
      icon: SlotIcon.sunrise,
      summary: 'সুবহে সাদিক থেকে সূর্যোদয়ের আগ পর্যন্ত',
      detail: 'সুবহে সাদিক (ফজরের ওয়াক্ত শুরু) থেকে সূর্যোদয়ের আগ পর্যন্ত ফজরের ওয়াক্ত। ২ রাকাত সুন্নাত ও ২ রাকাত ফরজ।\n\n'
          'সূর্য ওঠা শুরু হলে (প্রায় ১৪–১৫ মিনিট) নামায পড়া নিষেধ, তাই সূর্যোদয়ের আগেই ফজর শেষ করা উচিত।',
    ),
    TimeSlot(
      key: 'p_dhuhr',
      name: p.friday ? 'জুমা' : 'যুহর',
      start: p.dhuhr,
      end: _m(p.asr, -1),
      icon: SlotIcon.sun,
      summary: p.friday
          ? 'সূর্য ঢলার পর থেকে আসরের ওয়াক্ত শুরুর আগ পর্যন্ত — আজ জুমার দিন'
          : 'সূর্য ঢলার পর থেকে আসরের ওয়াক্ত শুরুর আগ পর্যন্ত',
      detail: p.friday
          ? 'শুক্রবার যুহরের বদলে জুমার নামায পড়া হয়। সূর্য মধ্য আকাশ থেকে ঢলে পড়ার পর থেকে আসরের ওয়াক্ত শুরুর আগ পর্যন্ত জুমার ওয়াক্ত। জুমার ২ রাকাত ফরজ (খুতবাসহ), আগে ৪ রাকাত ও পরে ৪+২ রাকাত সুন্নাত — মাযহাবভেদে কিছু ভিন্নতা আছে।'
          : 'সূর্য মধ্য আকাশ থেকে ঢলে পড়ার পর থেকে আসরের ওয়াক্ত শুরুর আগ পর্যন্ত যুহরের ওয়াক্ত। ৪ রাকাত সুন্নাত, ৪ রাকাত ফরজ, ২ রাকাত সুন্নাত ও ২ রাকাত নফল।\n\n'
              'শুক্রবার যুহরের বদলে জুমার নামায পড়া হয়।',
    ),
    TimeSlot(
      key: 'p_asr',
      name: 'আসর',
      start: p.asr,
      end: _m(p.maghrib, -3),
      icon: SlotIcon.cloudSun,
      special: true,
      summary: 'আসরের ওয়াক্ত — শেষ ভাগে মাকরুহ হওয়ার সতর্কতা',
      detail: 'ছায়া নির্দিষ্ট দৈর্ঘ্যে পৌঁছালে আসরের ওয়াক্ত শুরু হয় (হানাফি মতে ছায়া দ্বিগুণ হলে, অন্যান্য মাযহাবে একগুণ হলে — সেটিংসের আসর-পদ্ধতি অনুযায়ী)। ৪ রাকাত ফরজ।\n\n'
          'ⓘ বিশেষ নোট: সূর্যাস্তের কিছু আগে সূর্য হলদে হয়ে গেলে আসর পড়া মাকরুহ হয়ে যায়; তাই আসর দেরি না করে আগেভাগে পড়ে নেওয়া উচিত। '
          'এখানে শেষ সময় সতর্কতাস্বরূপ সূর্যাস্তের ৩ মিনিট আগে দেখানো হয়েছে। বিস্তারিত বিধান মাযহাবভেদে ভিন্ন — আলেমের নির্দেশনা অনুসরণ করুন।',
    ),
    TimeSlot(
      key: 'p_maghrib',
      name: 'মাগরিব',
      start: p.maghrib,
      end: _m(p.isha, -1),
      icon: SlotIcon.sunset,
      summary: 'সূর্যাস্তের পর — ইফতারের সময়, ওয়াক্ত সংক্ষিপ্ত',
      detail: 'সূর্য সম্পূর্ণ ডোবার সঙ্গে সঙ্গে মাগরিবের ওয়াক্ত শুরু হয় এবং পশ্চিম আকাশের লালিমা মিলিয়ে ইশার ওয়াক্ত শুরুর আগ পর্যন্ত থাকে। ৩ রাকাত ফরজ ও ২ রাকাত সুন্নাত।\n\n'
          'ⓘ রোজাদারের জন্য এটাই ইফতারের সময়। মাগরিবের ওয়াক্ত তুলনামূলক সংক্ষিপ্ত, তাই বিলম্ব না করাই উত্তম।',
    ),
    TimeSlot(
      key: 'p_isha',
      name: 'ইশা',
      start: p.isha,
      end: _m(nextFajr, -5),
      icon: SlotIcon.moon,
      summary: 'পশ্চিম আকাশের আভা মিলিয়ে যাওয়ার পর থেকে শেষ রাত পর্যন্ত',
      detail: 'পশ্চিম আকাশের আভা মিলিয়ে যাওয়ার পর থেকে সুবহে সাদিকের আগ পর্যন্ত ইশার ওয়াক্ত। ৪ রাকাত সুন্নাত (গায়রে মুয়াক্কাদা), ৪ রাকাত ফরজ, ২ রাকাত সুন্নাত, ৩ রাকাত বিতর ও ২ রাকাত নফল।\n\n'
          'রাতের প্রথম অর্ধেকের মধ্যে পড়া উত্তম। এখানে শেষ সময় সাহরি শেষ (ফজরের ৫ মিনিট আগে) ধরা হয়েছে।',
    ),
  ];
}

/// এখন কোন ফরজ ওয়াক্ত চলছে: (ক্রম, শুরু, শেষ)। দুই ওয়াক্তের মাঝের ফাঁকে বা কোনোটিই না চললে null।
/// ভোরের আগে হলে আগের দিনের ইশা ধরা হয় ([yesterdayIsha] দরকার)।
({int index, DateTime start, DateTime end})? currentFard(
    List<TimeSlot> today, DateTime now, DateTime yesterdayIsha, DateTime yesterdayIshaEnd) {
  if (now.isBefore(today.first.start!)) {
    if (!now.isBefore(yesterdayIsha) && !now.isAfter(yesterdayIshaEnd)) {
      return (index: 4, start: yesterdayIsha, end: yesterdayIshaEnd);
    }
    return null;
  }
  for (var i = 0; i < today.length; i++) {
    final st = today[i].start!, en = today[i].end!;
    if (!now.isBefore(st) && !now.isAfter(en)) return (index: i, start: st, end: en);
  }
  return null;
}
