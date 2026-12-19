// ধর্মভিত্তিক সংস্করণ (আলাদা Apk): বিল্ড টাইমে --dart-define=FAITH_EDITION=xxx দিয়ে ঠিক হয়।
// এখানে কিছু না দিলে ডিফল্ট 'all' — সব ধর্মের ফিচার একসাথে (আগের মতো)।
const String kEdition = String.fromEnvironment('FAITH_EDITION', defaultValue: 'all');

bool get isSingleFaithEdition => kEdition != 'all';

String get editionFaithKey => switch (kEdition) {
      'islam' => 'islam',
      'hindu' => 'hindu',
      'christian' => 'christian',
      'buddhist' => 'buddhist',
      _ => '',
    };

String editionLabel() => switch (kEdition) {
      'islam' => 'ইসলামিক সংস্করণ',
      'hindu' => 'হিন্দু সংস্করণ',
      'christian' => 'খ্রিস্টান সংস্করণ',
      'buddhist' => 'বৌদ্ধ সংস্করণ',
      _ => '',
    };

// ---- একক-ধর্মের সংস্করণে অন্য ধর্মের ছুটি/তিথি/মুহূর্ত লুকানো ----

/// ছুটির ধরনের কী (holidays.dart) — এই সংস্করণের নিজের ধর্ম
String get editionHolidayType => switch (kEdition) {
      'islam' => 'muslim',
      'hindu' => 'hindu',
      'christian' => 'christian',
      'buddhist' => 'buddhist',
      _ => '',
    };

const _faithHolidayTypes = {'muslim', 'hindu', 'buddhist', 'christian'};

/// এই ধরনের ছুটি এই সংস্করণে দেখানো হবে কি? (সরকারি/স্থানীয়/অন্যান্য সব সময় থাকে)
bool holidayTypeAllowed(String type) =>
    !isSingleFaithEdition || !_faithHolidayTypes.contains(type) || type == editionHolidayType;

/// তিথি, পঞ্জিকা, মুহূর্ত — শুধু "সব ধর্ম" ও হিন্দু সংস্করণে
bool get showTithiFeatures => !isSingleFaithEdition || editionFaithKey == 'hindu';

/// হিন্দু পঞ্জিকা (তিথি, মুহূর্ত, চৌঘড়িয়া, ব্রত-পার্বণ) — শুধু "সব ধর্ম" ও হিন্দু সংস্করণে
bool get showHinduFeatures => showTithiFeatures;

/// আরবি/হিজরি ক্যালেন্ডার, নামাজ, দোয়া-আয়াত, কিবলা, আরবি ভাষা/ফন্ট/সংখ্যা — শুধু "সব ধর্ম" ও ইসলামিক সংস্করণে।
/// হিন্দু, খ্রিস্টান ও বৌদ্ধ সংস্করণে এসবের কিছুই থাকে না।
bool get showIslamFeatures => !isSingleFaithEdition || editionFaithKey == 'islam';

// ইংরেজি/ল্যাটিন শব্দ শব্দের শুরুতে মিলবে (\b), যাতে "Holiday"-এর ভেতরের "Holi" ভুলে না ধরে।
// বাংলা শব্দ নামের যেকোনো জায়গায় মিললেই হবে।
const _faithWords = <String, List<String>>{
  'islam': ['ঈদ', 'আশুরা', 'শবে ', 'মিলাদ', 'রমজান', 'রমাদান', 'Eid', 'Ramadan', 'Ashura', 'Mawlid'],
  'hindu': [
    'পূজা', 'দুর্গা', 'দীপাবলি', 'দিওয়ালি', 'জন্মাষ্টমী', 'হোলি', 'দোল', 'রথযাত্রা', 'কালী', 'লক্ষ্মী', 'সরস্বতী',
    'বিজয়া', 'মহালয়া', 'শিবরাত্রি', 'রাখি', 'গণেশ',
    'Diwali', r'Holi\b', 'Durga', 'Janmashtami', 'Navratri', 'Dussehra', 'Deepavali', 'Ganesh', 'Shivaratri',
    'Sankranti', 'Pongal', 'Raksha', 'Vijayadashami', 'Rama Navami', 'Hanuman', 'Onam', 'Vaisakhi', 'Thaipusam',
  ],
  'buddhist': [
    'বুদ্ধ', 'বৌদ্ধ', 'প্রবারণা', 'মাঘী পূর্ণিমা', 'আষাঢ়ী পূর্ণিমা', 'কঠিন চীবর', 'উপোসথ',
    'Buddha', 'Vesak', 'Wesak', 'Visakha', 'Magha Puja', 'Asalha', 'Asanha', 'Songkran', 'Bodhi', 'Poya',
  ],
  'christian': [
    'বড়দিন', 'ইস্টার', 'ঈস্টার', 'ইষ্টার', 'গুড ফ্রাইডে', 'খ্রিস্ট', 'খ্রিষ্ট', 'ক্রিসমাস', 'পাম সানডে',
    'Christmas', 'Xmas', 'Easter', 'Good Friday', 'Maundy', 'Holy Thursday', 'Holy Saturday', 'Ash Wednesday', 'Palm Sunday',
    'Epiphany', 'Pentecost', 'Whit Monday', 'Whitsun', 'Ascension', 'Assumption', 'All Saints', 'All Souls', 'Corpus Christi',
    'Reformation', 'Immaculate', 'Annunciation', 'Advent', 'Candlemas', 'Boxing Day', 'Saint', r'St\.', 'Trinity', 'Nativity',
    'Weihnacht', 'Ostern', 'Karfreitag', 'Pfingst', 'Himmelfahrt', 'Fronleichnam', 'Allerheiligen', 'Dreikönig', 'Stefanitag',
    'Navidad', 'Natal', 'Noël', 'Pâques', 'Pascua', 'Páscoa', 'Viernes Santo', 'Reyes', 'Natale', 'Pasqua', 'Toussaint',
    'Assomption', 'Pentecôte', 'Immacolata', 'Epifan', 'Santo', 'Santa ',
  ],
};

bool _asciiOnly(String w) => w.codeUnits.every((c) => c < 128);

final _faithRegex = <String, RegExp>{
  for (final e in _faithWords.entries)
    e.key: RegExp(
      e.value.map((w) => _asciiOnly(w) ? r'\b' + w : RegExp.escape(w)).join('|'),
      caseSensitive: false,
    ),
};

/// নাম (ও ইংরেজি টীকা) দেখে অন্য ধর্মের দিবস চেনা — সরকারি/স্থানীয়/অন্যান্য ধরনের ভেতরের ধর্মীয় ছুটি বাদ দিতে
bool isOtherFaithName(String name) {
  if (!isSingleFaithEdition || name.isEmpty) return false;
  for (final e in _faithRegex.entries) {
    if (e.key == editionFaithKey) continue;
    if (e.value.hasMatch(name)) return true;
  }
  return false;
}
