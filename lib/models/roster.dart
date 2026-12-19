// lib/models/roster.dart
// সম্পূর্ণ কাস্টমাইজযোগ্য Duty Roster মডেল (pure Dart, JSON সেভ/লোড সহ)

/// একটি শিফটের ধরন (নাম, সময়, রঙ) — সবই ইউজার এডিট করতে পারবে
class ShiftType {
  final String id;
  String name;
  int startMin; // মধ্যরাত থেকে মিনিট, যেমন 22:00 = 1320
  int endMin; // end <= start হলে পরের দিন পর্যন্ত ধরা হবে
  int colorValue; // 0xFFRRGGBB
  bool isOff;

  ShiftType({
    required this.id,
    required this.name,
    this.startMin = 0,
    this.endMin = 0,
    required this.colorValue,
    this.isOff = false,
  });

  bool get crossesMidnight => !isOff && endMin <= startMin;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'startMin': startMin,
        'endMin': endMin,
        'colorValue': colorValue,
        'isOff': isOff,
      };

  factory ShiftType.fromJson(Map<String, dynamic> j) => ShiftType(
        id: j['id'],
        name: j['name'],
        startMin: j['startMin'],
        endMin: j['endMin'],
        colorValue: j['colorValue'],
        isOff: j['isOff'] ?? false,
      );
}

/// প্যাটার্নের একটি ধাপ: কোন শিফট কত দিন
class PatternStep {
  String shiftId;
  int days;
  PatternStep(this.shiftId, this.days);

  Map<String, dynamic> toJson() => {'shiftId': shiftId, 'days': days};
  factory PatternStep.fromJson(Map<String, dynamic> j) =>
      PatternStep(j['shiftId'], j['days']);
}

/// একটি রোস্টার: শুরুর তারিখ + ধাপগুলো (চক্র নিজে নিজে repeat হবে)
class RosterPattern {
  String name;
  DateTime startDate;
  List<PatternStep> steps;
  Map<String, ShiftType> shifts;

  /// নির্দিষ্ট তারিখের জন্য আলাদা override (যেমন শিফট বদল/ছুটি নেওয়া)
  /// key = 'yyyy-MM-dd', value = shiftId
  Map<String, String> overrides;

  RosterPattern({
    required this.name,
    required this.startDate,
    required this.steps,
    required this.shifts,
    Map<String, String>? overrides,
  }) : overrides = overrides ?? {};

  int get cycleLength => steps.fold(0, (s, e) => s + e.days);

  static String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// যেকোনো তারিখে কোন শিফট
  ShiftType? shiftFor(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    final o = overrides[_key(d)];
    if (o != null) return shifts[o];

    final start = DateTime(startDate.year, startDate.month, startDate.day);
    // DST-সেফ দিন গণনা
    final diff = DateTime.utc(d.year, d.month, d.day)
        .difference(DateTime.utc(start.year, start.month, start.day))
        .inDays;
    if (diff < 0 || cycleLength == 0) return null;

    var pos = diff % cycleLength;
    for (final s in steps) {
      if (pos < s.days) return shifts[s.shiftId];
      pos -= s.days;
    }
    return null;
  }

  /// আগের দিনের নাইট শিফট আজ সকালে শেষ হচ্ছে কিনা (UI-তে দেখানোর জন্য)
  ShiftType? spilloverFromYesterday(DateTime date) {
    final prev = shiftFor(date.subtract(const Duration(days: 1)));
    return (prev != null && prev.crossesMidnight) ? prev : null;
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'startDate': startDate.toIso8601String(),
        'steps': steps.map((e) => e.toJson()).toList(),
        'shifts': shifts.map((k, v) => MapEntry(k, v.toJson())),
        'overrides': overrides,
      };

  factory RosterPattern.fromJson(Map<String, dynamic> j) => RosterPattern(
        name: j['name'],
        startDate: DateTime.parse(j['startDate']),
        steps: (j['steps'] as List).map((e) => PatternStep.fromJson(e)).toList(),
        shifts: (j['shifts'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, ShiftType.fromJson(v))),
        overrides: Map<String, String>.from(j['overrides'] ?? {}),
      );

  /// আপনার ডিফল্ট প্যাটার্ন: ৩ রাত → ৩ দুপুর → ৩ সকাল → ৩ ছুটি
  factory RosterPattern.defaultPattern(DateTime start) {
    final night = ShiftType(
        id: 'night', name: 'রাত', startMin: 22 * 60, endMin: 7 * 60, colorValue: 0xFF3F51B5);
    final afternoon = ShiftType(
        id: 'afternoon', name: 'দুপুর', startMin: 14 * 60, endMin: 22 * 60, colorValue: 0xFFFF9800);
    final morning = ShiftType(
        id: 'morning', name: 'সকাল', startMin: 7 * 60, endMin: 14 * 60, colorValue: 0xFF4CAF50);
    final off = ShiftType(id: 'off', name: 'ছুটি', colorValue: 0xFF9E9E9E, isOff: true);

    return RosterPattern(
      name: 'আমার ডিউটি',
      startDate: start,
      shifts: {for (final s in [night, afternoon, morning, off]) s.id: s},
      steps: [
        PatternStep('night', 3),
        PatternStep('afternoon', 3),
        PatternStep('morning', 3),
        PatternStep('off', 3),
      ],
    );
  }
}
