// ধর্মীয় দিবস, রোজা/উপবাস, নিষিদ্ধ দিন-সময় ও তার বিবরণ।
// তারিখ: সরকারি তালিকা (assets) + হিজরি/তিথি/ইস্টার হিসাব। সব আনুমানিক — ছাপা পঞ্জিকা/স্থানীয় আলেম-পুরোহিতের সাথে মিলিয়ে নিন।
import '../core/cal.dart';
import 'app_state.dart';

const faithNames = {
  'islam': 'ইসলাম',
  'hindu': 'হিন্দু',
  'christian': 'খ্রিস্টান',
  'buddhist': 'বৌদ্ধ',
};
const faithEmoji = {'islam': '🕌', 'hindu': '🪔', 'christian': '⛪', 'buddhist': '🪷'};

/// holiday service-এর type → ধর্ম
const _typeToFaith = {'muslim': 'islam', 'hindu': 'hindu', 'christian': 'christian', 'buddhist': 'buddhist'};

class ReligiousDay {
  final String faith, key, title, kind; // kind: festival | fast | observe | forbidden
  final String emoji;
  final DateTime date;
  final String note;
  const ReligiousDay(this.faith, this.key, this.title, this.kind, this.date,
      {this.emoji = '✨', this.note = ''});
}

class ReligionInfo {
  final String about;
  final List<String> dos, donts;
  const ReligionInfo(this.about, {this.dos = const [], this.donts = const []});
}

/// কী → বিবরণ (সংক্ষিপ্ত; নিয়মের খুঁটিনাটি মাজহাব/সম্প্রদায়ভেদে ভিন্ন হতে পারে)
const religionInfo = <String, ReligionInfo>{
  'ramadan': ReligionInfo(
    'রমজান হিজরি নবম মাস। সুবহে সাদিক থেকে সূর্যাস্ত পর্যন্ত রোজা ফরজ। চাঁদ দেখার উপর মাসের শুরু-শেষ নির্ভর করে।',
    dos: ['সাহরি খাওয়া (সুন্নত)', 'সময়মতো ইফতার', 'তারাবিহ ও কুরআন তিলাওয়াত', 'দান-সদকা ও যাকাত'],
    donts: ['দিনের বেলা পানাহার ও দাম্পত্য মিলন', 'মিথ্যা, গিবত, ঝগড়া', 'ইচ্ছাকৃত বমি'],
  ),
  'eid_fitr': ReligionInfo(
    'রমজান শেষে পহেলা শাওয়াল ঈদুল ফিতর। ঈদের নামাজ ও সাদাকাতুল ফিতর (ফিতরা) আদায় করা হয়।',
    dos: ['গোসল, পরিচ্ছন্নতা, নতুন/পরিষ্কার পোশাক', 'নামাজের আগে কিছু খেজুর/মিষ্টি খাওয়া', 'ফিতরা ঈদের নামাজের আগে দেওয়া', 'আত্মীয়-প্রতিবেশীর সাথে সাক্ষাৎ'],
    donts: ['এই দিনে রোজা রাখা নিষিদ্ধ'],
  ),
  'eid_adha': ReligionInfo(
    'যিলহজ্বের ১০ তারিখ ঈদুল আযহা। সামর্থ্যবানদের জন্য কোরবানি। ঈদের নামাজের পর কোরবানি করা হয় (১০–১২ যিলহজ্ব)।',
    dos: ['ঈদের নামাজ আদায়', 'কোরবানি (শরিয়তের শর্ত মেনে)', 'গোশত তিন ভাগ: নিজের, আত্মীয়, গরিব', 'তাকবিরে তাশরিক (৯ যিলহজ্ব ফজর থেকে ১৩ যিলহজ্ব আসর)'],
    donts: ['এই দিনে রোজা রাখা নিষিদ্ধ', 'কোরবানির আগে নামাজ ছাড়া কোরবানি'],
  ),
  'arafah': ReligionInfo(
    '৯ যিলহজ্ব আরাফার দিন। হাজিগণ আরাফার ময়দানে অবস্থান করেন; যারা হজে নেই তাদের জন্য এই দিনে রোজা রাখা অত্যন্ত ফজিলতপূর্ণ নফল।',
    dos: ['নফল রোজা', 'দুআ, ইস্তিগফার ও যিকির', 'তাকবিরে তাশরিক শুরু (ফজর থেকে)'],
  ),
  'tashriq': ReligionInfo(
    '১১–১৩ যিলহজ্ব আইয়ামে তাশরিক। এই তিন দিন খাওয়া-দাওয়া ও আল্লাহর যিকিরের দিন।',
    dos: ['প্রতি ফরজ নামাজের পর তাকবিরে তাশরিক'],
    donts: ['এই তিন দিন রোজা রাখা নিষিদ্ধ'],
  ),
  'ashura': ReligionInfo(
    '১০ মুহাররম আশুরা। মূসা (আ.)-এর মুক্তির স্মরণে রোজা রাখা সুন্নত; ৯ ও ১০ অথবা ১০ ও ১১ তারিখ দুই দিন রাখা উত্তম।',
    dos: ['নফল রোজা (৯–১০ বা ১০–১১)', 'পরিবারকে আপ্যায়ন, দান-সদকা'],
    donts: ['শোক-মাতম, বিদআতি রীতি বর্জনীয়'],
  ),
  'shab_barat': ReligionInfo(
    '১৫ শাবান (১৪ শাবান দিবাগত রাত) শবে বরাত। রাতে ইবাদত ও পরদিন নফল রোজার প্রচলন আছে।',
    dos: ['নফল নামাজ, তিলাওয়াত, তওবা-ইস্তিগফার', 'কবর জিয়ারত', '১৫ শাবান রোজা (নফল)'],
    donts: ['আতশবাজি, অপচয় ও অশালীন আচরণ'],
  ),
  'shab_miraj': ReligionInfo(
    '২৭ রজব (২৬ রজব দিবাগত রাত) শবে মি\'রাজ — নবীজি (সা.)-এর মি\'রাজের স্মরণ।',
    dos: ['নফল ইবাদত, দুরূদ ও তিলাওয়াত'],
  ),
  'qadr': ReligionInfo(
    'রমজানের শেষ দশকের বেজোড় রাতগুলোতে লাইলাতুল কদর তালাশ করা হয় (২১, ২৩, ২৫, ২৭, ২৯ রমজানের রাত)। এক রাতের ইবাদত হাজার মাসের চেয়ে উত্তম।',
    dos: ['কিয়ামুল লাইল, কুরআন তিলাওয়াত', 'দুআ: اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي', 'ই\'তিকাফ (সম্ভব হলে)'],
  ),
  'forbid_fast': ReligionInfo(
    'দুই ঈদের দিন (১ শাওয়াল ও ১০ যিলহজ্ব) রোজা রাখা হারাম/নিষিদ্ধ। এই দিনগুলো খাওয়া-দাওয়া ও আনন্দের।',
    donts: ['এই দুই দিন রোজা রাখা'],
  ),
  'shawwal6': ReligionInfo(
    'ঈদুল ফিতরের পর শাওয়াল মাসে ৬টি নফল রোজা রাখলে পুরো বছর রোজা রাখার সওয়াবের কথা হাদিসে এসেছে।',
    dos: ['শাওয়ালের যেকোনো ৬ দিন (ঈদের দিন বাদে)'],
  ),
  'milad': ReligionInfo(
    '১২ রবিউল আউয়াল — নবীজি (সা.)-এর জন্ম ও ওফাতের তারিখ হিসেবে পরিচিত। বাংলাদেশে সরকারি ছুটি।',
    dos: ['সিরাত আলোচনা, দুরূদ পাঠ, দান-সদকা'],
  ),
  'hijri_new_year': ReligionInfo('১ মুহাররম হিজরি নববর্ষ। নতুন বছরের শুরুতে আত্মসমালোচনা ও দুআর সুযোগ।'),
  'white_days': ReligionInfo(
    'প্রতি চান্দ্র মাসের ১৩, ১৪, ১৫ তারিখ আইয়ামে বীযের নফল রোজা সুন্নত।',
    dos: ['প্রতি হিজরি মাসের ১৩–১৫ তারিখ রোজা'],
    donts: ['যিলহজ্বের ১৩ তারিখে রোজা নয় (তাশরিক)'],
  ),
  'weekly_fast': ReligionInfo(
    'সোমবার ও বৃহস্পতিবার নফল রোজা রাখা সুন্নত — এই দুই দিন আমল আল্লাহর কাছে পেশ করা হয় (হাদিস)।',
    dos: ['সোম ও বৃহস্পতিবার নফল রোজা'],
  ),
  'forbidden_prayer': ReligionInfo(
    'তিন সময়ে নফল নামাজ মাকরুহ/নিষিদ্ধ: ১) সূর্যোদয়ের সময় (উদয় থেকে প্রায় ১৫–২০ মিনিট), ২) ঠিক দুপুরে সূর্য মাথার ওপরে থাকার সময় (যাওয়ালের আগে কিছুক্ষণ), ৩) সূর্যাস্তের আগে প্রায় ১৫–২০ মিনিট (সেদিনের আসর বাকি থাকলে তা পড়া যায়)।',
    dos: ['এই সময়ে যিকির, দুআ, তিলাওয়াত করা যায়'],
    donts: ['নফল নামাজ, তিলাওয়াতের সিজদা ও জানাজা (সময়ের বিশেষ ব্যতিক্রম ছাড়া)'],
  ),
  'ekadashi': ReligionInfo(
    'একাদশী — শুক্ল ও কৃষ্ণ পক্ষের ১১শ তিথি, বিষ্ণুর উদ্দেশে উপবাস ও ব্রতের দিন। (মাসে দুইবার)',
    dos: ['উপবাস/ফলাহার, বিষ্ণুপূজা, হরিনাম, জপ', 'পরদিন দ্বাদশীতে পারণ'],
    donts: ['অনেক সম্প্রদায়ে চাল-ডাল-শস্য ও আমিষ বর্জন', 'ঝগড়া-বিবাদ ও অসংযম'],
  ),
  'purnima': ReligionInfo(
    'পূর্ণিমা — চাঁদ পূর্ণ হওয়ার তিথি। সত্যনারায়ণ ব্রত, গঙ্গাস্নান, দান ও উপবাসের প্রচলন আছে।',
    dos: ['ব্রত-উপবাস, দান, পূজা, স্নান'],
  ),
  'amavasya': ReligionInfo(
    'অমাবস্যা — চাঁদ দেখা যায় না। পিতৃতর্পণ, কালী/শ্যামাপূজা (কার্তিকে) ও ব্রতের প্রচলন আছে।',
    dos: ['পিতৃপুরুষের তর্পণ ও দান', 'কার্তিকী অমাবস্যায় শ্যামাপূজা'],
    donts: ['অনেকে শুভ কাজ (বিবাহ/গৃহপ্রবেশ) এড়ান'],
  ),
  'saraswati': ReligionInfo(
    'মাঘ মাসের শুক্লা পঞ্চমী — বসন্ত পঞ্চমী/সরস্বতী পূজা। বিদ্যা, জ্ঞান ও সংগীতের দেবীর আরাধনা।',
    dos: ['পুষ্পাঞ্জলি, বই-খাতা-বাদ্যযন্ত্র পূজায় রাখা', 'হাতেখড়ি'],
  ),
  'shivaratri': ReligionInfo(
    'ফাল্গুনী কৃষ্ণা চতুর্দশী — মহাশিবরাত্রি। উপবাস ও রাত্রিজাগরণ করে শিবপূজা করা হয়।',
    dos: ['উপবাস, রাত্রিজাগরণ, বেলপাতা-জল অর্পণ'],
  ),
  'dol': ReligionInfo(
    'ফাল্গুনী পূর্ণিমা — দোলযাত্রা/হোলি। রঙ ও আবিরের উৎসব, বসন্তের আগমন।',
    dos: ['রাধাকৃষ্ণ পূজা, আবির খেলা, মিষ্টি বিতরণ'],
  ),
  'janmashtami': ReligionInfo(
    'ভাদ্র মাসের কৃষ্ণা অষ্টমী — শ্রীকৃষ্ণের জন্মাষ্টমী। বাংলাদেশে সরকারি ছুটি।',
    dos: ['উপবাস, মধ্যরাতে পূজা, কীর্তন, শোভাযাত্রা'],
  ),
  'durga': ReligionInfo(
    'আশ্বিনের শুক্লা ষষ্ঠী–দশমী দুর্গাপূজা (মহালয়া থেকে প্রস্তুতি)। বিজয়া দশমীতে প্রতিমা বিসর্জন।',
    dos: ['অঞ্জলি, পূজা, ঢাক-আরতি, বিজয়ার শুভেচ্ছা'],
  ),
  'lakshmi': ReligionInfo(
    'আশ্বিনী পূর্ণিমা — কোজাগরী লক্ষ্মীপূজা। রাত জেগে ধন-সমৃদ্ধির দেবী লক্ষ্মীর আরাধনা।',
    dos: ['আলপনা, প্রদীপ, নারকেল নাড়ু-খই ভোগ'],
  ),
  'kali': ReligionInfo(
    'কার্তিকী অমাবস্যা — শ্যামাপূজা/কালীপূজা ও দীপাবলি।',
    dos: ['প্রদীপ জ্বালানো, পূজা, প্রসাদ বিতরণ'],
  ),
  'rahu': ReligionInfo(
    'রাহুকাল, যমঘণ্ট, গুলিককাল — দিনমানকে ৮ ভাগ করে বার অনুযায়ী অশুভ ধরা সময়। (নিয়ম পঞ্জিকাভেদে সামান্য আলাদা)',
    dos: ['নিত্যকর্ম ও ইবাদত/পূজা চলতে পারে'],
    donts: ['নতুন শুভ কাজ, যাত্রা শুরু, চুক্তি-বিবাহ ইত্যাদি এড়ানোর রীতি'],
  ),
  'christmas': ReligionInfo(
    '২৫ ডিসেম্বর বড়দিন — যীশু খ্রিস্টের জন্মোৎসব। আগের রাত (২৪ ডিসেম্বর) খ্রিস্টমাস ইভ।',
    dos: ['গির্জায় প্রার্থনা, ক্যারল, পরিবারের মিলন, দান ও সেবা'],
  ),
  'advent': ReligionInfo(
    'আগমনকাল — বড়দিনের আগের চার রবিবার ধরে প্রস্তুতি ও প্রতীক্ষার সময়।',
    dos: ['প্রার্থনা, মোমবাতি জ্বালানো, দান ও মন পরিবর্তন'],
  ),
  'epiphany': ReligionInfo('৬ জানুয়ারি এপিফ্যানি — পূর্বদেশীয় পণ্ডিতদের যীশুকে দর্শনের স্মরণ।'),
  'ash_wed': ReligionInfo(
    'ভস্ম বুধবার — তপস্যাকাল (লেন্ট) শুরু; ইস্টারের আগের প্রায় ৪০ দিন।',
    dos: ['প্রার্থনা, উপবাস, দান ও অনুতাপ'],
    donts: ['অনেকে এই সময়ে আমিষ/বিলাসিতা সংযত রাখেন (বিশেষত ভস্ম বুধবার ও শুভ শুক্রবারে উপবাস)'],
  ),
  'palm_sunday': ReligionInfo('তালপত্র রবিবার — যীশুর জেরুজালেমে প্রবেশের স্মরণ; পবিত্র সপ্তাহ শুরু।'),
  'good_friday': ReligionInfo(
    'শুভ শুক্রবার — যীশুর ক্রুশবিদ্ধ হওয়ার স্মরণ। বাংলাদেশে সরকারি ছুটি।',
    dos: ['গির্জায় বিশেষ প্রার্থনা, উপবাস ও নীরব ধ্যান'],
  ),
  'easter': ReligionInfo(
    'ইস্টার সানডে — যীশুর পুনরুত্থানের উৎসব।',
    dos: ['ভোরের প্রার্থনা, পরিবারের সাথে ভোজ, ডিম সাজানো (অনেক দেশে)'],
  ),
  'buddha_purnima': ReligionInfo(
    'বৈশাখী পূর্ণিমা — বুদ্ধ পূর্ণিমা: গৌতম বুদ্ধের জন্ম, বুদ্ধত্বলাভ ও মহাপরিনির্বাণ একই তিথিতে।',
    dos: ['পঞ্চশীল গ্রহণ, বুদ্ধপূজা, ধর্মদেশনা, দান, প্রদীপ/ফানুস'],
  ),
  'asarhi': ReligionInfo('আষাঢ়ী পূর্ণিমা — বর্ষাবাস (বর্ষাব্রত) শুরু; ভিক্ষুগণ তিন মাস এক বিহারে অবস্থান করেন।'),
  'probarona': ReligionInfo(
    'আশ্বিনী পূর্ণিমা — প্রবারণা পূর্ণিমা: বর্ষাবাস সমাপ্তি; ফানুস উড্ডয়ন ও কঠিন চীবর দানের মৌসুম শুরু।',
    dos: ['প্রবারণা অনুষ্ঠান, প্রদীপ-ফানুস, দান'],
  ),
  'uposatha': ReligionInfo(
    'উপোসথ — অমাবস্যা, অষ্টমী, পূর্ণিমা প্রভৃতি তিথিতে বৌদ্ধ উপাসকদের শীল পালন, ধ্যান ও ধর্মশ্রবণের দিন।',
    dos: ['অষ্টশীল পালন, ধ্যান, ধর্মশ্রবণ, সংযম'],
    donts: ['প্রাণিহত্যা, মাদক, অতিভোজন ও বিনোদনে আসক্তি এড়ানো'],
  ),
  'full_moon': ReligionInfo('পূর্ণিমা — বৌদ্ধ উপাসকদের জন্য শীল ও ধ্যানের দিন।'),
};

DateTime easterOf(int y) {
  final a = y % 19, b = y ~/ 100, c = y % 100;
  final d = b ~/ 4, e = b % 4, f = (b + 8) ~/ 25, g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4, k = c % 4;
  final l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final month = (h + l - 7 * m + 114) ~/ 31;
  final day = ((h + l - 7 * m + 114) % 31) + 1;
  return DateTime.utc(y, month, day);
}

DateTime adventStart(int y) {
  final xmas = DateTime.utc(y, 12, 25);
  final wd = xmas.weekday % 7; // রবি = 0
  final lastSun = wd == 0 ? xmas.subtract(const Duration(days: 7)) : xmas.subtract(Duration(days: wd));
  return lastSun.subtract(const Duration(days: 21));
}

String _keyOfName(String n) {
  const map = {
    'আশুরা': 'ashura',
    'শবে বরাত': 'shab_barat',
    'শবে মেরাজ': 'shab_miraj',
    'শবে মিরাজ': 'shab_miraj',
    'ঈদুল ফিতর': 'eid_fitr',
    'ঈদুল আযহা': 'eid_adha',
    'ঈদুল আজহা': 'eid_adha',
    'মিলাদুন্নবী': 'milad',
    'জন্মাষ্টমী': 'janmashtami',
    'দুর্গা': 'durga',
    'বিজয়া': 'durga',
    'লক্ষ্মী': 'lakshmi',
    'শ্যামা': 'kali',
    'কালী': 'kali',
    'সরস্বতী': 'saraswati',
    'শিবরাত্রি': 'shivaratri',
    'দোল': 'dol',
    'বুদ্ধ': 'buddha_purnima',
    'বৈশাখী': 'buddha_purnima',
    'প্রবারণা': 'probarona',
    'আষাঢ়ী': 'asarhi',
    'বড়দিন': 'christmas',
    'শুভ শুক্র': 'good_friday',
    'ইস্টার': 'easter',
    'হিজরি': 'hijri_new_year',
  };
  for (final e in map.entries) {
    if (n.contains(e.key)) return e.value;
  }
  return '';
}

String _emojiOf(String faith, String key) {
  const m = {
    'ramadan': '🌙', 'eid_fitr': '🌙', 'eid_adha': '🐄', 'arafah': '🕋', 'tashriq': '🍽️', 'ashura': '🤲',
    'shab_barat': '🌌', 'shab_miraj': '🌠', 'qadr': '✨', 'shawwal6': '🌙', 'milad': '🌹', 'hijri_new_year': '🌙',
    'ekadashi': '🪷', 'purnima': '🌕', 'amavasya': '🌑', 'saraswati': '📚', 'shivaratri': '🔱', 'dol': '🎨',
    'janmashtami': '🦚', 'durga': '🪔', 'lakshmi': '🪙', 'kali': '🪔',
    'christmas': '🎄', 'advent': '🕯️', 'epiphany': '⭐', 'ash_wed': '✝️', 'palm_sunday': '🌿',
    'good_friday': '✝️', 'easter': '🐣', 'buddha_purnima': '☸️', 'asarhi': '☸️', 'probarona': '🏮',
    'uposatha': '🪷', 'full_moon': '🌕',
  };
  return m[key] ?? faithEmoji[faith] ?? '✨';
}

/// [from, to] সীমার মধ্যে ধর্মীয় দিবস। faiths = চালু ধর্মগুলো
List<ReligiousDay> religiousDays(AppState s, DateTime from, DateTime to, Set<String> faiths) {
  final out = <ReligiousDay>[];
  final seen = <String>{};
  void add(ReligiousDay r) {
    final id = '${r.faith}|${r.key}|${ymd(r.date)}';
    if (seen.add(id)) out.add(r);
  }

  final days = to.difference(from).inDays;
  for (var k = 0; k <= days; k++) {
    final d = addDays(from, k);
    final i = s.info(d);
    // ১) সরকারি/ডেটাভিত্তিক তালিকা
    for (final h in i.holidays) {
      final f = _typeToFaith[h.type];
      if (f == null || !faiths.contains(f)) continue;
      final key = _keyOfName(h.name);
      add(ReligiousDay(f, key.isEmpty ? 'h_${h.key}' : key, h.name, 'festival', d,
          emoji: _emojiOf(f, key), note: h.note));
    }
    String has(String f, List<String> words) =>
        i.holidays.any((h) => _typeToFaith[h.type] == f && words.any(h.name.contains)) ? 'y' : '';

    // ২) ইসলাম (হিজরি তারিখ)
    if (faiths.contains('islam')) {
      final h = i.hj;
      void isl(String key, String title, String kind, {String note = ''}) =>
          add(ReligiousDay('islam', key, title, kind, d, emoji: _emojiOf('islam', key), note: note));
      if (h.m == 1 && h.d == 1 && has('islam', ['হিজরি']).isEmpty) isl('hijri_new_year', 'হিজরি নববর্ষ', 'observe');
      if (h.m == 1 && h.d == 10 && has('islam', ['আশুরা']).isEmpty) isl('ashura', 'আশুরা (নফল রোজা)', 'fast');
      if (h.m == 1 && h.d == 10) isl('ashura', 'আশুরা (নফল রোজা)', 'fast');
      if (h.m == 7 && h.d == 27 && has('islam', ['মেরাজ', 'মিরাজ']).isEmpty) {
        isl('shab_miraj', 'শবে মি\'রাজ', 'observe', note: '২৬ রজব দিবাগত রাত');
      }
      if (h.m == 8 && h.d == 15 && has('islam', ['বরাত']).isEmpty) {
        isl('shab_barat', 'শবে বরাত', 'observe', note: '১৪ শাবান দিবাগত রাত');
      }
      if (h.m == 9 && h.d == 1) isl('ramadan', 'রমজানের প্রথম রোজা (সম্ভাব্য)', 'fast');
      if (h.m == 9 && const [21, 23, 25, 27, 29].contains(h.d)) {
        isl('qadr', 'কদরের রাত খোঁজার রাত (সম্ভাব্য)', 'observe', note: '${digits(h.d, DigitStyle.bangla)} রমজানের রাত');
      }
      if (h.m == 10 && h.d == 1 && has('islam', ['ফিতর']).isEmpty) isl('eid_fitr', 'ঈদুল ফিতর', 'festival');
      if (h.m == 10 && h.d == 2) isl('shawwal6', 'শাওয়ালের ৬ রোজা শুরু করতে পারেন', 'fast');
      if (h.m == 12 && h.d == 9) isl('arafah', 'আরাফার দিন (নফল রোজা)', 'fast');
      if (h.m == 12 && h.d == 10 && has('islam', ['আযহা', 'আজহা']).isEmpty) isl('eid_adha', 'ঈদুল আযহা', 'festival');
      if (h.m == 12 && h.d >= 11 && h.d <= 13) isl('tashriq', 'আইয়ামে তাশরিক (রোজা নিষিদ্ধ)', 'forbidden');
      if ((h.m == 10 && h.d == 1) || (h.m == 12 && h.d == 10)) {
        isl('forbid_fast', 'ঈদের দিন — রোজা রাখা নিষিদ্ধ', 'forbidden');
      }
    }

    // ৩) হিন্দু (তিথি + বাংলা মাস)
    if (faiths.contains('hindu')) {
      final t = s.tithiOn(d);
      final b = i.bn.m;
      void hin(String key, String title, String kind) =>
          add(ReligiousDay('hindu', key, title, kind, d, emoji: _emojiOf('hindu', key)));
      if (t == 11 || t == 26) hin('ekadashi', t == 11 ? 'শুক্লা একাদশী' : 'কৃষ্ণা একাদশী', 'fast');
      if (t == 15) hin('purnima', 'পূর্ণিমা', 'observe');
      if (t == 30) hin('amavasya', 'অমাবস্যা', 'observe');
      if (b == 10 && t == 5 && has('hindu', ['সরস্বতী']).isEmpty) hin('saraswati', 'সরস্বতী পূজা (বসন্ত পঞ্চমী)', 'festival');
      if (b == 11 && t == 29 && has('hindu', ['শিব']).isEmpty) hin('shivaratri', 'মহাশিবরাত্রি', 'festival');
      if (b == 11 && t == 15 && has('hindu', ['দোল']).isEmpty) hin('dol', 'দোলযাত্রা (হোলি)', 'festival');
    }

    // ৪) বৌদ্ধ (পূর্ণিমা/উপোসথ)
    if (faiths.contains('buddhist')) {
      final t = s.tithiOn(d);
      final b = i.bn.m;
      void bud(String key, String title, String kind) =>
          add(ReligiousDay('buddhist', key, title, kind, d, emoji: _emojiOf('buddhist', key)));
      if (t == 15) {
        final nm = {1: 'বৈশাখী (বুদ্ধ) পূর্ণিমা', 3: 'আষাঢ়ী পূর্ণিমা', 6: 'আশ্বিনী (প্রবারণা) পূর্ণিমা'}[b];
        final key = {1: 'buddha_purnima', 3: 'asarhi', 6: 'probarona'}[b] ?? 'full_moon';
        if (has('buddhist', ['বুদ্ধ', 'বৈশাখী', 'প্রবারণা', 'আষাঢ়ী']).isEmpty) bud(key, nm ?? 'পূর্ণিমা (উপোসথ)', 'observe');
      } else if (t == 30) {
        bud('uposatha', 'অমাবস্যা উপোসথ', 'observe');
      } else if (t == 8 || t == 23) {
        bud('uposatha', 'অষ্টমী উপোসথ', 'observe');
      }
    }
  }

  // ৫) খ্রিস্টান (নির্দিষ্ট তারিখ + ইস্টার)
  if (faiths.contains('christian')) {
    for (var y = from.year; y <= to.year; y++) {
      final e = easterOf(y);
      void ch(String key, String title, DateTime dt, [String kind = 'festival']) {
        if (!dt.isBefore(from) && !dt.isAfter(to)) {
          add(ReligiousDay('christian', key, title, kind, dt, emoji: _emojiOf('christian', key)));
        }
      }

      ch('epiphany', 'এপিফ্যানি', DateTime.utc(y, 1, 6), 'observe');
      ch('ash_wed', 'ভস্ম বুধবার (লেন্ট শুরু)', e.subtract(const Duration(days: 46)), 'fast');
      ch('palm_sunday', 'তালপত্র রবিবার', e.subtract(const Duration(days: 7)), 'observe');
      ch('good_friday', 'শুভ শুক্রবার', e.subtract(const Duration(days: 2)), 'fast');
      ch('easter', 'ইস্টার সানডে', e);
      ch('advent', 'আগমনকাল (অ্যাডভেন্ট) শুরু', adventStart(y), 'observe');
      ch('christmas', 'খ্রিস্টমাস ইভ', DateTime.utc(y, 12, 24), 'observe');
      ch('christmas', 'বড়দিন (খ্রিস্টমাস)', DateTime.utc(y, 12, 25));
    }
  }

  out.sort((a, b) => a.date.compareTo(b.date));
  return out;
}

/// প্রতি ধর্মের নিষিদ্ধ/সংযমের সাধারণ নিয়ম (তালিকা আকারে; বিস্তারিত religionInfo-তে)
const forbiddenSummary = <String, List<({String key, String title, String short})>>{
  'islam': [
    (key: 'forbidden_prayer', title: 'নামাজের নিষিদ্ধ তিন সময়', short: 'সূর্যোদয়, ঠিক দুপুর, সূর্যাস্ত'),
    (key: 'tashriq', title: 'রোজা নিষিদ্ধ দিন', short: 'দুই ঈদের দিন ও ১১–১৩ যিলহজ্ব'),
  ],
  'hindu': [
    (key: 'rahu', title: 'রাহুকাল/যমঘণ্ট/গুলিক', short: 'দিনের ৮ ভাগের অশুভ অংশ'),
    (key: 'ekadashi', title: 'একাদশী নিয়ম', short: 'উপবাস/শস্য-আমিষ বর্জন'),
    (key: 'amavasya', title: 'অমাবস্যা', short: 'শুভ কাজ এড়ানোর রীতি'),
  ],
  'christian': [
    (key: 'ash_wed', title: 'লেন্ট (তপস্যাকাল)', short: 'ভস্ম বুধবার থেকে ইস্টার'),
    (key: 'good_friday', title: 'শুভ শুক্রবার', short: 'উপবাস ও নীরবতা'),
  ],
  'buddhist': [
    (key: 'uposatha', title: 'উপোসথ দিবস', short: 'শীল পালন, প্রাণিহত্যা-মাদক এড়ানো'),
  ],
};
