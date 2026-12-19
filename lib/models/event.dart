import '../core/cal.dart';

enum Repeat { none, daily, weekly, monthly, yearly }

const repeatNames = {
  Repeat.none: 'একবার',
  Repeat.daily: 'প্রতিদিন',
  Repeat.weekly: 'প্রতি সপ্তাহ',
  Repeat.monthly: 'প্রতি মাস',
  Repeat.yearly: 'প্রতি বছর',
};

/// রিমাইন্ডার: -১ = নেই, ০ = ঠিক সময়ে, বাকিগুলো মিনিট আগে
const remindNames = {
  -1: 'নেই',
  0: 'সময়ে',
  5: '৫ মি.',
  10: '১০ মি.',
  30: '৩০ মি.',
  60: '১ ঘণ্টা',
  1440: '১ দিন আগে',
};

class CalEvent {
  String id;
  String title;
  String note;
  DateTime date; // UTC midnight
  bool allDay;
  int startMin;
  int endMin;
  int color;
  Repeat repeat;
  int remind;

  CalEvent({
    required this.id,
    required this.title,
    this.note = '',
    required this.date,
    this.allDay = true,
    this.startMin = 9 * 60,
    this.endMin = 10 * 60,
    this.color = 0xFF3F51B5,
    this.repeat = Repeat.none,
    this.remind = -1,
  });

  bool occursOn(DateTime d) {
    final a = dayOnly(date), b = dayOnly(d);
    if (b.isBefore(a)) return false;
    switch (repeat) {
      case Repeat.none:
        return a == b;
      case Repeat.daily:
        return true;
      case Repeat.weekly:
        return b.difference(a).inDays % 7 == 0;
      case Repeat.monthly:
        return b.day == a.day;
      case Repeat.yearly:
        return b.month == a.month && b.day == a.day;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'note': note,
        'date': ymd(date),
        'allDay': allDay,
        'startMin': startMin,
        'endMin': endMin,
        'color': color,
        'repeat': repeat.index,
        'remind': remind,
      };

  factory CalEvent.fromJson(Map<String, dynamic> j) => CalEvent(
        id: j['id'],
        title: j['title'],
        note: j['note'] ?? '',
        date: parseYmd(j['date']),
        allDay: j['allDay'] ?? true,
        startMin: j['startMin'] ?? 540,
        endMin: j['endMin'] ?? 600,
        color: j['color'] ?? 0xFF3F51B5,
        repeat: Repeat.values[j['repeat'] ?? 0],
        remind: j['remind'] ?? -1,
      );
}
