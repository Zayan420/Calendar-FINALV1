// নদীর জোয়ার-ভাটা (ডাকাতিয়া, মেঘনা, পদ্মা ইত্যাদি) — চাঁদের হিসাবে আনুমানিক।
// নীতি: জোয়ার প্রতিটি জায়গায় চাঁদ মাথার ওপর (বা ঠিক উল্টো দিকে) আসার একটা নির্দিষ্ট সময় পরে হয়।
// তাই  জোয়ার = চাঁদের মধ্য-গগনে আসার সময় + জায়গাভেদে ব্যবধান (lag)। ব্যবধানটা জায়গা অনুযায়ী আলাদা — ঘাটের আসল জোয়ারের
// সময় দিয়ে একবার মিলিয়ে নিলে (calibrateLag) পরের সব দিনের সময় ওই ঘাটের জন্য মিলে যায়।
// ভরা কটাল (অমাবস্যা/পূর্ণিমা) ও মরা কটাল (অষ্টমী) অনুযায়ী জোয়ারের জোরও (আপেক্ষিক) দেওয়া হয়।
// বৃষ্টি, উজানের পানি, বাতাস ও নদীর গভীরতার প্রভাব এখানে নেই — তাই কয়েক মিনিট থেকে এক-দেড় ঘণ্টা তফাত হতে পারে।
import 'dart:math' as math;
import 'cal.dart';
import 'moon.dart';

const lunarDayMin = 24.8417 * 60; // চান্দ্র দিন (মিনিট)
const halfLunarMin = lunarDayMin / 2; // দুই জোয়ারের ব্যবধান ≈ ১২ ঘণ্টা ২৫ মিনিট

class RiverTide {
  final DateTime time; // স্থানীয় ঘড়ির সময় (UTC-ফ্ল্যাগ)
  final bool high;
  final double strength; // ০–১ আপেক্ষিক জোর (ভরা কটালে ~১, মরা কটালে ~০)
  const RiverTide(this.time, this.high, this.strength);
}

DateTime _inst(DateTime wall, double tz) => wall.subtract(Duration(minutes: (tz * 60).round()));

/// wall সময়ে চাঁদ-সূর্যের কোণ (০–৩৬০)
double elongAt(DateTime wall, double tz) => moonElongation(_inst(wall, tz));

/// আপেক্ষিক জোর: অমাবস্যা/পূর্ণিমায় ১, অষ্টমীতে ০
double strengthAt(DateTime wall, double tz) => 0.5 + 0.5 * math.cos(2 * elongAt(wall, tz) * math.pi / 180);

/// ওই দিনের (সৌর-দুপুর [noon] ধরে) চাঁদের মধ্য-গগনে আসার সময়
DateTime moonTransit(DateTime noon, double tz) {
  var t = noon;
  for (var i = 0; i < 3; i++) {
    final e = elongAt(t, tz);
    t = noon.add(Duration(minutes: (e / 360 * lunarDayMin).round()));
  }
  return t;
}

/// [startDay] থেকে [days] দিনের জোয়ার-ভাটা। [noonOf] = ওই দিনের সৌর-দুপুর (যোহরের ওয়াক্ত), [lagMin] = জায়গাভেদে ব্যবধান।
List<RiverTide> riverTides({
  required DateTime startDay,
  required int days,
  required DateTime Function(DateTime day) noonOf,
  required double tz,
  required double lagMin,
}) {
  final highs = <DateTime>[];
  for (var k = -2; k <= days + 1; k++) {
    final tu = moonTransit(noonOf(addDays(startDay, k)), tz);
    for (final off in [-halfLunarMin, 0.0, halfLunarMin]) {
      highs.add(tu.add(Duration(minutes: (lagMin + off).round())));
    }
  }
  highs.sort();
  final uniq = <DateTime>[];
  for (final h in highs) {
    if (uniq.isEmpty || h.difference(uniq.last).inMinutes > 180) uniq.add(h);
  }
  final all = <RiverTide>[];
  for (var i = 0; i < uniq.length; i++) {
    all.add(RiverTide(uniq[i], true, strengthAt(uniq[i], tz)));
    if (i + 1 < uniq.length) {
      final mid = uniq[i].add(Duration(minutes: uniq[i + 1].difference(uniq[i]).inMinutes ~/ 2));
      all.add(RiverTide(mid, false, strengthAt(mid, tz)));
    }
  }
  final end = addDays(startDay, days);
  return all.where((x) => !x.time.isBefore(startDay) && x.time.isBefore(end)).toList()
    ..sort((a, b) => a.time.compareTo(b.time));
}

/// ঘাটের আসল জোয়ারের সময় [observed] থেকে ব্যবধান (মিনিট, ০..৭৪৫) বের করা
int calibrateLag({
  required DateTime observed,
  required DateTime Function(DateTime day) noonOf,
  required double tz,
}) {
  final day = dayOnly(observed);
  DateTime? best;
  for (var k = -2; k <= 2; k++) {
    final tu = moonTransit(noonOf(addDays(day, k)), tz);
    for (final off in [-halfLunarMin, 0.0, halfLunarMin]) {
      final c = tu.add(Duration(minutes: off.round()));
      if (best == null || (c.difference(observed).inMinutes).abs() < (best.difference(observed).inMinutes).abs()) {
        best = c;
      }
    }
  }
  final diff = observed.difference(best!).inMinutes;
  final h = halfLunarMin.round();
  return ((diff % h) + h) % h;
}

/// আজকের কটালের অবস্থা
String katalLabel(double strength) {
  if (strength >= 0.85) return 'ভরা কটাল — বড় জোয়ার';
  if (strength <= 0.3) return 'মরা কটাল — ছোট জোয়ার';
  return strength > 0.5 ? 'কটাল বাড়ছে/কমছে — মাঝারি জোয়ার' : 'মাঝারি-ছোট জোয়ার';
}
