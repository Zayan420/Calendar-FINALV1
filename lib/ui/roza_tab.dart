// "রোজা" ট্যাব — সারা বছরের সাহরি-ইফতারের ক্যালেন্ডার + রমজান মোড:
//  • সারা বছর: আজকের কাউন্টডাউন, সাহরি/ইফতারের ঘড়ি, মাস ধরে প্রতিদিনের সাহরি-ইফতার (আগে/পরের মাসে যাওয়া যায়)
//  • রমজান চলাকালে "রমজান মোড" অপশন আসে — চালু থাকলে সারা বছরের তালিকা লুকিয়ে শুধু রমজান মাস (আশরাসহ) দেখায়
//  • সাহরির চাঁদ-তারা ও ইফতারের সূর্যাস্ত আইকন (assets/roza/)
//  • জেলা/অবস্থান স্বয়ংক্রিয় (ঢাকার তুলনায় ±মিনিটসহ), মিনিট সমন্বয়
// সময় অ্যাপের নামাজ-সময়ের হিসাব (কারাচি পদ্ধতি, বাংলাদেশের জেলায়; অন্যত্র অবস্থান অনুযায়ী স্বয়ংক্রিয় পদ্ধতি) থেকে আসে।
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/edition.dart';
import '../core/names.dart';
import '../core/prayer.dart';
import '../services/app_state.dart';
import '../services/location_service.dart';
import '../services/religion.dart';
import 'info_card.dart';
import 'lang_pill.dart';

// বাংলাদেশের ৬৪ জেলা (সদর, আনুমানিক স্থানাঙ্ক)
const _districts = <(String, double, double)>[
  ('ঢাকা', 23.8103, 90.4125), ('গাজীপুর', 24.00, 90.43), ('নারায়ণগঞ্জ', 23.62, 90.50), ('মুন্সিগঞ্জ', 23.54, 90.53),
  ('মানিকগঞ্জ', 23.86, 90.00), ('নরসিংদী', 23.92, 90.72), ('কিশোরগঞ্জ', 24.43, 90.78), ('টাঙ্গাইল', 24.25, 89.92),
  ('ফরিদপুর', 23.60, 89.84), ('মাদারীপুর', 23.17, 90.20), ('শরীয়তপুর', 23.21, 90.35), ('রাজবাড়ী', 23.76, 89.64),
  ('গোপালগঞ্জ', 23.01, 89.83), ('চট্টগ্রাম', 22.36, 91.78), ('কক্সবাজার', 21.43, 92.01), ('কুমিল্লা', 23.46, 91.18),
  ('ব্রাহ্মণবাড়িয়া', 23.96, 91.11), ('চাঁদপুর', 23.23, 90.67), ('নোয়াখালী', 22.87, 91.10), ('ফেনী', 23.02, 91.40),
  ('লক্ষ্মীপুর', 22.94, 90.84), ('খাগড়াছড়ি', 23.12, 91.98), ('রাঙ্গামাটি', 22.65, 92.17), ('বান্দরবান', 22.19, 92.22),
  ('সিলেট', 24.90, 91.87), ('মৌলভীবাজার', 24.48, 91.77), ('হবিগঞ্জ', 24.38, 91.42), ('সুনামগঞ্জ', 25.07, 91.40),
  ('রাজশাহী', 24.37, 88.60), ('নাটোর', 24.41, 89.00), ('নওগাঁ', 24.80, 88.93), ('চাঁপাইনবাবগঞ্জ', 24.60, 88.28),
  ('পাবনা', 24.00, 89.23), ('সিরাজগঞ্জ', 24.45, 89.70), ('বগুড়া', 24.85, 89.37), ('জয়পুরহাট', 25.10, 89.02),
  ('খুলনা', 22.82, 89.55), ('যশোর', 23.17, 89.21), ('সাতক্ষীরা', 22.72, 89.07), ('বাগেরহাট', 22.65, 89.79),
  ('নড়াইল', 23.17, 89.50), ('মাগুরা', 23.49, 89.42), ('ঝিনাইদহ', 23.54, 89.17), ('কুষ্টিয়া', 23.90, 89.12),
  ('চুয়াডাঙ্গা', 23.64, 88.85), ('মেহেরপুর', 23.76, 88.63), ('বরিশাল', 22.70, 90.37), ('পটুয়াখালী', 22.36, 90.33),
  ('ভোলা', 22.69, 90.65), ('পিরোজপুর', 22.58, 89.97), ('ঝালকাঠি', 22.64, 90.20), ('বরগুনা', 22.15, 90.13),
  ('রংপুর', 25.75, 89.25), ('দিনাজপুর', 25.63, 88.64), ('গাইবান্ধা', 25.33, 89.53), ('কুড়িগ্রাম', 25.81, 89.65),
  ('লালমনিরহাট', 25.99, 89.28), ('নীলফামারী', 25.93, 88.86), ('পঞ্চগড়', 26.34, 88.55), ('ঠাকুরগাঁও', 26.03, 88.46),
  ('ময়মনসিংহ', 24.75, 90.40), ('জামালপুর', 24.92, 89.95), ('নেত্রকোণা', 24.87, 90.73), ('শেরপুর', 25.02, 90.02),
];

const _chNames = ['রহমত', 'মাগফিরাত', 'নাজাত'];
int _chOf(int day) => day <= 10 ? 0 : (day <= 20 ? 1 : 2);

const _sehriColor = Color(0xFF3F51B5);
const _iftarColor = Color(0xFF2E7D32);

class RozaTab extends StatefulWidget {
  const RozaTab({super.key});
  @override
  State<RozaTab> createState() => _RozaTabState();
}

class _RozaTabState extends State<RozaTab> {
  AppState get s => appState;
  Timer? _tick;
  DateTime? _selDate; // null = আজ
  DateTime? _openDate; // বিস্তারিত খোলা দিন
  DateTime _month = DateTime.utc(2000, 1, 1); // সারা বছর মোডে দেখানো মাস (১ তারিখ)
  int? _chapter; // রমজান মোডে: null = চলতি অধ্যায় অনুসরণ
  int _total = 30;
  int _adj = 0; // মিনিট সমন্বয়
  int _district = -1; // -১ = অ্যাপের অবস্থান (স্বয়ংক্রিয়)
  bool _ramadanMode = true; // রমজান চলাকালে শুধু রমজান মাস দেখানো

  String _key = '';
  List<ReligiousDay> _list = const [];
  DateTime? _nextStart;

  @override
  void initState() {
    super.initState();
    for (final y in {DateTime.now().year, DateTime.now().year + 1}) {
      appState.ensureHolidays(y);
    }
    final n = s.nowAtPlace();
    _month = DateTime.utc(n.year, n.month, 1);
    try {
      _ramadanMode = s.prefs.getBool('roza_ramadan_mode') ?? true;
      _adj = (s.prefs.getInt('roza_adj') ?? 0).clamp(-15, 15).toInt();
    } catch (_) {}
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _saveMode(bool v) {
    try {
      s.prefs.setBool('roza_ramadan_mode', v);
    } catch (_) {}
  }

  void _saveAdj(int v) {
    try {
      s.prefs.setInt('roza_adj', v);
    } catch (_) {}
  }

  // ---------- হিসাব ----------
  List<ReligiousDay> _upcoming(DateTime today) {
    final k = '${ymd(today)}|${s.lat}|${s.lon}';
    if (k != _key) {
      _key = k;
      _list = religiousDays(s, today, addDays(today, 400), {'islam'})
          .where((r) => r.kind == 'fast' || r.kind == 'forbidden' || r.key == 'qadr')
          .toList();
      final rm = _list.where((r) => r.key == 'ramadan').toList();
      _nextStart = rm.isEmpty ? null : rm.first.date;
    }
    return _list;
  }

  PrayerDay _prayerAt(double lat, double lon, DateTime d) =>
      prayerFor(d, lat, lon, tzHours: 6.0, asrFactor: s.asrFactor, method: prayerMethods['karachi']!);

  PrayerDay _prayer(DateTime d) =>
      _district < 0 ? s.prayerOn(d) : _prayerAt(_districts[_district].$2, _districts[_district].$3, d);

  DateTime _nowWall() => _district < 0 ? s.nowAtPlace() : DateTime.now().toUtc().add(const Duration(hours: 6));

  /// ঢাকার তুলনায় জেলার মাগরিবের পার্থক্য (মিনিট)
  int _offsetMin(int i, DateTime d) {
    final base = _prayerAt(_districts[0].$2, _districts[0].$3, d).maghrib;
    final p = _prayerAt(_districts[i].$2, _districts[i].$3, d).maghrib;
    return p.difference(base).inMinutes;
  }

  /// বাংলাদেশে আছেন কি (দেশের কোড, না থাকলে স্থানাঙ্ক দেখে)
  bool get _inBD {
    final cc = s.countryCode.toUpperCase();
    if (cc.isNotEmpty) return cc == 'BD';
    return s.lat > 20.5 && s.lat < 26.7 && s.lon > 88.0 && s.lon < 92.8;
  }

  /// স্থানাঙ্কের সবচেয়ে কাছের জেলা
  int _nearest(double la, double lo) {
    var best = 0;
    var bd = double.infinity;
    final k = math.cos(la * math.pi / 180);
    for (var i = 0; i < _districts.length; i++) {
      final dx = _districts[i].$2 - la;
      final dy = (_districts[i].$3 - lo) * k;
      final d = dx * dx + dy * dy;
      if (d < bd) {
        bd = d;
        best = i;
      }
    }
    return best;
  }

  /// আমার আসল অবস্থানের মাগরিব ঢাকার তুলনায় কত মিনিট আগে/পরে
  int _autoOffset(DateTime d) {
    final base = _prayerAt(_districts[0].$2, _districts[0].$3, d).maghrib;
    return _prayerAt(s.lat, s.lon, d).maghrib.difference(base).inMinutes;
  }

  /// সময়সূচীর স্থানের নাম: বাছা জেলা, নয়তো (বাংলাদেশে) কাছের জেলা, নয়তো অ্যাপের জায়গার নাম
  String get _placeLabel =>
      _district >= 0 ? _districts[_district].$1 : (_inBD ? _districts[_nearest(s.lat, s.lon)].$1 : s.placeName);

  /// বাংলাদেশে: ঢাকার তুলনায় ±মিনিট; বিদেশে: UTC অফসেট
  String _offsetText(DateTime d, DigitStyle ds) {
    if (_district >= 0 || _inBD) {
      final off = _district >= 0 ? _offsetMin(_district, d) : _autoOffset(d);
      return 'ঢাকার তুলনায় ${_sign(off, ds)} মি.';
    }
    final tz = s.tzHoursFor(d);
    final a = tz.abs();
    final t = a == a.roundToDouble() ? a.toInt().toString() : a.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '');
    return 'UTC${tz >= 0 ? '+' : '−'}${digits(t, ds)}';
  }

  Future<void> _locate() async {
    final m = ScaffoldMessenger.of(context);
    if (!s.useGps) {
      s.useGps = true;
      await s.save();
    }
    final err = await locationService.refresh(s, askPermission: true);
    if (!mounted) return;
    setState(() => _district = -1);
    m.showSnackBar(SnackBar(content: Text(err ?? 'অবস্থান হালনাগাদ হয়েছে: ${s.placeName}')));
  }

  void _resetDay() {
    setState(() {
      _selDate = null;
      _chapter = null;
      _openDate = null;
    });
  }

  /// দিনের রোজার ধরন (হিজরি তারিখ ও বার দেখে) — ছোট ট্যাগ
  (String, Color)? _tagOf(DateTime d, YMD h) {
    const green = Color(0xFF2E7D32);
    const red = Color(0xFFC62828);
    if ((h.m == 10 && h.d == 1) || (h.m == 12 && h.d == 10)) return ('ঈদ — রোজা নিষিদ্ধ', red);
    if (h.m == 12 && h.d >= 11 && h.d <= 13) return ('আইয়ামে তাশরিক — রোজা নিষিদ্ধ', red);
    if (h.m == 9) return ('রমজান — ফরজ রোজা', green);
    if (h.m == 1 && h.d == 10) return ('আশুরা — নফল রোজা', green);
    if (h.m == 12 && h.d == 9) return ('আরাফার দিন — নফল রোজা', green);
    if (h.d >= 13 && h.d <= 15) return ('আইয়ামে বীয — নফল রোজা', green);
    final wd = d.weekday % 7;
    if (wd == 1 || wd == 4) return ('সুন্নত রোজার দিন', green);
    return null;
  }

  // ---------- লেখা ----------
  // রোজা ট্যাবের আলাদা ভাষা-সেটিংস (সেটিংস আইকন → তারিখ / মাস / সপ্তাহের নাম)
  Lang get _numL => Lang.values[s.rozaNumLang.clamp(0, 2).toInt()];
  Lang get _monL => Lang.values[s.rozaMonthLang.clamp(0, 2).toInt()];
  Lang get _dayL => Lang.values[s.rozaDayLang.clamp(0, 2).toInt()];
  DigitStyle get _ds => switch (_numL) {
        Lang.bn => DigitStyle.bangla,
        Lang.en => DigitStyle.english,
        Lang.ar => DigitStyle.arabic,
      };
  String _gMonth(int m) => monthNameL(CalKind.english, m, _monL);
  String _hMonth(int m) => monthNameL(CalKind.hijri, m, _monL);

  String _tm(DateTime t, DigitStyle ds) {
    final am = t.hour < 12;
    final suffix = switch (_numL) {
      Lang.bn => am ? 'এএম' : 'পিএম',
      Lang.en => am ? 'AM' : 'PM',
      Lang.ar => am ? 'ص' : 'م',
    };
    return '${fmt12(t, ds)} $suffix';
  }

  String _dur(Duration d, DigitStyle ds) {
    final m = d.inMinutes < 0 ? 0 : d.inMinutes;
    final h = m ~/ 60, mm = m % 60;
    if (h == 0) return '${digits(mm, ds)} মিনিট';
    return '${digits(h, ds)} ঘণ্টা ${digits(mm, ds)} মিনিট';
  }

  String _sign(int v, DigitStyle ds) => '${v >= 0 ? '+' : '−'}${digits(v.abs(), ds)}';

  String _chRange(int c, DigitStyle ds) {
    final a = c * 10 + 1;
    final b = c == 2 ? _total : (c + 1) * 10;
    return '${digits(a, ds)}–${digits(b, ds)} দিন';
  }

  String _dateText(DateTime d) {
    final ds = _ds;
    return '${wdShortL(d.weekday % 7, _dayL)}, ${digits(d.day, ds)} ${_gMonth(d.month)}';
  }

  void _openInfo(ReligiousDay r) {
    final info = religionInfo[r.key];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${r.emoji} ${r.title}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(_dateText(r.date) + (r.note.isEmpty ? '' : ' • ${r.note}'),
                  style: TextStyle(color: Theme.of(ctx).colorScheme.outline)),
              const SizedBox(height: 12),
              if (info == null) const Text('বিস্তারিত তথ্য নেই।'),
              if (info != null) ...[
                Text(info.about, style: const TextStyle(height: 1.5)),
                if (info.dos.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('করণীয়', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF2E7D32))),
                  for (final d in info.dos) Padding(padding: const EdgeInsets.only(top: 4), child: Text('• $d')),
                ],
                if (info.donts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('বর্জনীয়', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFC62828))),
                  for (final d in info.donts) Padding(padding: const EdgeInsets.only(top: 4), child: Text('• $d')),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---------- রোজা সেটিংস (ভাষা + রমজান মোড) ----------
  void _openSettings(bool inRamadan) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => ListenableBuilder(
          listenable: appState,
          builder: (ctx, _) {
            final cs = Theme.of(ctx).colorScheme;
            final ar = showIslamFeatures;
            Widget row(String title, String sub, int v, void Function(int) set) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            Text(sub, style: TextStyle(fontSize: 12, color: cs.outline)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      LangPill(
                        value: v,
                        allowArabic: ar,
                        onChanged: (x) {
                          set(x);
                          s.save();
                        },
                      ),
                    ],
                  ),
                );
            final dt = dayOnly(s.nowAtPlace());
            final preview =
                '${wdFullL(dt.weekday % 7, _dayL)}, ${digits(dt.day, _ds)} ${_gMonth(dt.month)} ${digits(dt.year, _ds)}';
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('রোজা সেটিংস', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text('কোনটা কোন ভাষায় দেখাবে — আলাদা আলাদা বাছুন',
                        style: TextStyle(fontSize: 12.5, color: cs.outline)),
                    const SizedBox(height: 8),
                    row('তারিখ ও সংখ্যা', '১২৩ / 123 / ١٢٣', s.rozaNumLang, (x) => s.rozaNumLang = x),
                    row('মাসের নাম', 'অক্টোবর / October / أكتوبر', s.rozaMonthLang, (x) => s.rozaMonthLang = x),
                    row('সপ্তাহের নাম', 'শনিবার / Saturday / السبت', s.rozaDayLang, (x) => s.rozaDayLang = x),
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: cs.primaryContainer.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(preview,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w800, color: cs.primary, fontSize: 15)),
                    ),
                    const Divider(height: 28),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _ramadanMode,
                      onChanged: (v) {
                        setState(() {
                          _ramadanMode = v;
                          _selDate = null;
                          _openDate = null;
                          _chapter = null;
                        });
                        setSheet(() {});
                        _saveMode(v);
                      },
                      title: const Text('রমজান মোড', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      subtitle: Text(inRamadan
                          ? 'চালু থাকলে সারা বছরের ক্যালেন্ডার লুকিয়ে শুধু রমজান মাস দেখাবে — ১০ দিন করে তিন ভাগে: রহমত, মাগফিরাত, নাজাত। বন্ধ করলে আবার সারা বছর দেখাবে।'
                          : 'চালু থাকলে রমজান শুরু হওয়ামাত্র সারা বছরের ক্যালেন্ডার লুকিয়ে শুধু রমজান মাস দেখাবে — ১০ দিন করে তিন ভাগে: রহমত, মাগফিরাত, নাজাত। বন্ধ থাকলে সারা বছরই দেখাবে।'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ---------- ইউআই ----------
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final ds = _ds;
        final today = dayOnly(s.nowAtPlace());
        final hjT = s.info(today).hj;
        final inRamadan = hjT.m == 9;
        final ramadanOn = inRamadan && _ramadanMode;
        final all = _upcoming(today);
        final adjD = Duration(minutes: _adj);

        // রমজান মোডের পরিসর
        final start = addDays(today, -(hjT.d - 1));
        final last = addDays(start, _total - 1);
        var sd = _selDate ?? today;
        if (ramadanOn) {
          if (sd.isBefore(start)) sd = start;
          if (sd.isAfter(last)) sd = last;
        }
        final sel = sd.difference(start).inDays + 1; // রমজান মোডে দিন নম্বর
        final hjS = s.info(sd).hj;

        // নির্বাচিত দিনের সময় ও কাউন্টডাউন
        final p = _prayer(sd);
        final sehri = p.fajr.add(adjD);
        final iftar = p.maghrib.add(adjD);
        final n = _nowWall();
        final simNow = DateTime.utc(sd.year, sd.month, sd.day, n.hour, n.minute);
        String cdLabel;
        Duration cd;
        if (simNow.isBefore(sehri)) {
          cdLabel = 'সাহরি শেষ হতে বাকি';
          cd = sehri.difference(simNow);
        } else if (simNow.isBefore(iftar)) {
          cdLabel = 'ইফতারের বাকি';
          cd = iftar.difference(simNow);
        } else {
          cdLabel = 'পরের সাহরি শেষ হতে বাকি';
          cd = _prayer(addDays(sd, 1)).fajr.add(adjD).difference(simNow);
        }

        final curCh = _chOf(sel);
        final showCh = _chapter ?? curCh;
        final preview = sd != today;

        // রমজান কত দিন পর (রমজান না চললে)
        int? toRamadan;
        if (!inRamadan && _nextStart != null) toRamadan = _nextStart!.difference(today).inDays;

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
              children: [
                // ===== রমজান মোড অপশন (শুধু রমজান চলাকালে) =====
                if (inRamadan)
                  Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 12),
                    color: cs.primaryContainer.withOpacity(0.55),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20), side: BorderSide(color: cs.primary.withOpacity(0.35))),
                    child: SwitchListTile(
                      value: _ramadanMode,
                      onChanged: (v) {
                        setState(() {
                          _ramadanMode = v;
                          _selDate = null;
                          _openDate = null;
                          _chapter = null;
                        });
                        _saveMode(v);
                      },
                      secondary: Image.asset('assets/roza/roza_tab.png', width: 36, height: 36, filterQuality: FilterQuality.high),
                      title: const Text('রমজান মোড', style: TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: const Text('রমজান চলছে — চালু থাকলে সারা বছরের ক্যালেন্ডার লুকিয়ে শুধু রমজান মাস দেখাবে'),
                    ),
                  ),
                // ===== মূল কার্ড =====
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [cs.primaryContainer.withOpacity(0.55), cs.surface]),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _chip(cs, Icons.location_on_outlined,
                                    (_district < 0 && !_inBD) ? '$_placeLabel সময়সূচী' : '$_placeLabel জেলা সময়সূচী'),
                                _chip(cs, Icons.swap_vert, _offsetText(sd, ds)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(ramadanOn ? 'রমজান ক্যালেন্ডার' : 'রোজার ক্যালেন্ডার',
                                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                                ),
                                IconButton(
                                  tooltip: 'রোজা সেটিংস',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _openSettings(inRamadan),
                                  icon: Icon(Icons.tune_rounded, color: cs.primary),
                                ),
                                const SizedBox(width: 2),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                      color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)),
                                  child: Text(ramadanOn ? '${digits(_total, ds)} দিন' : 'সারা বছর',
                                      style: TextStyle(fontWeight: FontWeight.w700, color: cs.outline)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _chip(cs, Icons.access_time,
                                '${preview ? 'সিমুলেটেড সময়' : 'এখনকার সময়'}:  ${_tm(simNow, ds)}',
                                strong: true),
                            const SizedBox(height: 12),
                            // কাউন্টডাউন কার্ড
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [cs.primary, Color.lerp(cs.primary, Colors.black, 0.18)!]),
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${preview ? 'নির্বাচিত দিনের' : 'আজকের'} প্রগতিশীল কাউন্টডাউন ($cdLabel)',
                                      style: TextStyle(color: cs.onPrimary.withOpacity(0.9), fontSize: 13)),
                                  const SizedBox(height: 6),
                                  Text(_dur(cd, ds),
                                      style: TextStyle(color: cs.onPrimary, fontSize: 26, fontWeight: FontWeight.w900)),
                                  const SizedBox(height: 10),
                                  if (ramadanOn || inRamadan || toRamadan != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.18), borderRadius: BorderRadius.circular(8)),
                                      child: Text(
                                          ramadanOn
                                              ? 'চলতি অধ্যায়: ${_chNames[curCh]}'
                                              : (inRamadan
                                                  ? 'রমজানের ${digits(hjT.d, ds)}-তম দিন'
                                                  : 'রমজান শুরু প্রায় ${digits(toRamadan!, ds)} দিন পর'),
                                          style: TextStyle(color: cs.onPrimary, fontWeight: FontWeight.w700)),
                                    ),
                                  if (ramadanOn || inRamadan || toRamadan != null) const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                    decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.16), borderRadius: BorderRadius.circular(14)),
                                    child: Row(
                                      children: [
                                        Text(ramadanOn ? 'রমজান দিন:' : 'হিজরি তারিখ:',
                                            style: TextStyle(color: cs.onPrimary, fontWeight: FontWeight.w600)),
                                        const Spacer(),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(9)),
                                          child: Text(
                                              ramadanOn
                                                  ? digits(sel, ds)
                                                  : '${digits(hjS.d, ds)} ${_hMonth(hjS.m)} ${digits(hjS.y, ds)}',
                                              style: TextStyle(color: cs.primary, fontWeight: FontWeight.w900, fontSize: 15)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_selDate != null)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: _resetDay,
                                  icon: const Icon(Icons.today, size: 18),
                                  label: const Text('আজকে ফিরুন'),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: cs.outlineVariant),
                      // ===== সাহরি (চাঁদ-তারা) / ইফতার (সূর্যাস্ত) — আইকন =====
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _timeCell('সাহরি (শেষ সময়)', _tm(sehri, ds), _sehriColor, 'assets/roza/sehri.png'),
                            ),
                            VerticalDivider(width: 1, color: cs.outlineVariant),
                            Expanded(
                              child: _timeCell('ইফতার (শুরু সময়)', _tm(iftar, ds), _iftarColor, 'assets/roza/iftar.png'),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: cs.outlineVariant),
                      // ===== সেটিংস =====
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(Icons.location_on_outlined, size: 18, color: cs.primary),
                              const SizedBox(width: 6),
                              const Text('স্বয়ংক্রিয় জেলা নির্বাচন', style: TextStyle(fontWeight: FontWeight.w600)),
                            ]),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                  border: Border.all(color: cs.outlineVariant), borderRadius: BorderRadius.circular(14)),
                              child: DropdownButton<int>(
                                isExpanded: true,
                                underline: const SizedBox.shrink(),
                                value: _district,
                                menuMaxHeight: 360,
                                items: [
                                  DropdownMenuItem(
                                      value: -1,
                                      child: Text(_inBD
                                          ? '${_districts[_nearest(s.lat, s.lon)].$1} (${_sign(_autoOffset(sd), ds)} মি.) • স্বয়ংক্রিয়'
                                          : '${s.placeName} • স্বয়ংক্রিয়')),
                                  for (var i = 0; i < _districts.length; i++)
                                    DropdownMenuItem(
                                        value: i,
                                        child: Text('${_districts[i].$1} (${_sign(_offsetMin(i, sd), ds)} মি.)')),
                                ],
                                onChanged: (v) => setState(() => _district = v ?? -1),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: _locate,
                                icon: const Icon(Icons.my_location, size: 18),
                                label: const Text('আমার বর্তমান অবস্থান নিন'),
                              ),
                            ),
                            if (ramadanOn) ...[
                              const SizedBox(height: 8),
                              Row(children: [
                                Icon(Icons.calendar_today_outlined, size: 18, color: cs.primary),
                                const SizedBox(width: 6),
                                const Text('রমজানের মোট দিন', style: TextStyle(fontWeight: FontWeight.w600)),
                              ]),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: SegmentedButton<int>(
                                  showSelectedIcon: false,
                                  segments: [
                                    ButtonSegment(value: 29, label: Text('${digits(29, ds)} দিন')),
                                    ButtonSegment(value: 30, label: Text('${digits(30, ds)} দিন')),
                                  ],
                                  selected: {_total},
                                  onSelectionChanged: (v) => setState(() {
                                    _total = v.first;
                                    if (_selDate != null && _selDate!.isAfter(addDays(start, _total - 1))) _selDate = null;
                                  }),
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Row(children: [
                              const Expanded(
                                  child: Text('সময় সূক্ষ্ম সমন্বয় (মিনিট)', style: TextStyle(fontWeight: FontWeight.w600))),
                              Text('${_sign(_adj, ds)} মি.', style: TextStyle(color: cs.primary, fontWeight: FontWeight.w800)),
                            ]),
                            Slider(
                              value: _adj.toDouble(),
                              min: -15,
                              max: 15,
                              divisions: 30,
                              onChanged: (v) => setState(() => _adj = v.round()),
                              onChangeEnd: (v) => _saveAdj(v.round()),
                            ),
                            Text.rich(TextSpan(children: [
                              const TextSpan(text: 'মোট সমন্বিত ব্যবধান: '),
                              TextSpan(
                                  text: '${_sign(_adj, ds)} মিনিট', style: const TextStyle(fontWeight: FontWeight.w800)),
                            ])),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: cs.outlineVariant),
                      // ===== তালিকা =====
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: ramadanOn ? _ramadanList(start, sd, showCh, curCh, ds, cs) : _yearList(today, sd, ds, cs),
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withOpacity(0.6),
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
                        ),
                        child: Text(
                          (_district < 0
                                  ? 'আপনার অবস্থান অনুযায়ী ${s.prayerMethod.name} পদ্ধতির হিসাবে সিমুলেটেড। স্থানীয় সময়সূচির সাথে মিলিয়ে নিন।'
                                  : 'কারাচি পদ্ধতির হিসাবে সিমুলেটেড; জেলার ব্যবধান ঢাকার তুলনায়। ইসলামিক ফাউন্ডেশনের ছাপা সময়সূচির সাথে মিলিয়ে নিন।') +
                              (inRamadan ? '' : '\nরমজান শুরু হলে এখানে "রমজান মোড" অপশন আসবে।'),
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: cs.outline, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
                // ===== সামনের নফল/নিষিদ্ধ রোজা =====
                const SizedBox(height: 14),
                Card(
                  elevation: 0,
                  clipBehavior: Clip.antiAlias,
                  color: cs.surfaceContainerHighest.withOpacity(0.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  child: ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    title: const Text('সামনের নফল ও নিষিদ্ধ রোজার দিন', style: TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: const Text('সোম-বৃহস্পতি, আইয়ামে বীয, আশুরা, আরাফা ইত্যাদি'),
                    children: [
                      for (final r in all.where((r) => r.key != 'ramadan').take(25))
                        ListTile(
                          onTap: () => _openInfo(r),
                          leading: Text(r.emoji, style: const TextStyle(fontSize: 24)),
                          title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(_dateText(r.date) + (r.note.isEmpty ? '' : ' • ${r.note}')),
                          trailing: _tag(r),
                        ),
                      _ruleTile('📅', 'সোম ও বৃহস্পতিবার', 'প্রতি সপ্তাহে নফল রোজা', 'weekly_fast'),
                      _ruleTile('🌕', 'আইয়ামে বীয (১৩–১৫)', 'প্রতি হিজরি মাসে তিন দিন', 'white_days'),
                      _ruleTile('🚫', 'রোজা নিষিদ্ধ দিন', 'দুই ঈদ ও ১১–১৩ যিলহজ্ব', 'forbid_fast'),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(6, 12, 6, 0),
                  child: Text('তারিখ আনুমানিক — চাঁদ দেখার ঘোষণা ও স্থানীয় আলেমের সাথে মিলিয়ে নিন।',
                      style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ===== রমজান মোডের তালিকা: আশরা + দিন =====
  Widget _ramadanList(DateTime start, DateTime sd, int showCh, int curCh, DigitStyle ds, ColorScheme cs) {
    final endDay = showCh == 2 ? _total : (showCh + 1) * 10;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('১০ দিন করে বিভক্ত অধ্যায় (আশরা)', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text('সর্বমোট ${digits(_total, ds)} দিন', style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (var c = 0; c < 3; c++) ButtonSegment(value: c, label: Text(_chNames[c])),
            ],
            selected: {showCh},
            onSelectionChanged: (v) => setState(() => _chapter = v.first),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
          decoration: BoxDecoration(
            color: cs.primaryContainer.withOpacity(0.55),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cs.primary.withOpacity(0.35)),
          ),
          child: Text('চলতি অধ্যায়: ${_chNames[curCh]} (${_chRange(curCh, ds)})',
              textAlign: TextAlign.center, style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 6),
        for (var d = showCh * 10 + 1; d <= endDay; d++)
          _dayCard(addDays(start, d - 1), digits(d, ds), 'রমজান ${digits(d, ds)}', null, null, ds, cs,
              addDays(start, d - 1) == sd),
      ],
    );
  }

  // ===== সারা বছর মোডের তালিকা: মাস ধরে প্রতিদিন =====
  Widget _yearList(DateTime today, DateTime sd, DigitStyle ds, ColorScheme cs) {
    final first = _month;
    final dim = DateTime.utc(first.year, first.month + 1, 0).day;
    final h1 = s.info(first).hj;
    final h2 = s.info(DateTime.utc(first.year, first.month, dim)).hj;
    final hijriSpan = h1.m == h2.m
        ? _hMonth(h1.m)
        : '${_hMonth(h1.m)} – ${_hMonth(h2.m)}';
    final isThisMonth = first.year == today.year && first.month == today.month;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => setState(() {
                _month = DateTime.utc(first.year, first.month - 1, 1);
                _openDate = null;
              }),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Column(
                children: [
                  Text('${_gMonth(first.month)} ${digits(first.year, ds)}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  Text('$hijriSpan ${digits(h2.y, ds)} হি.', style: TextStyle(fontSize: 12.5, color: cs.outline)),
                ],
              ),
            ),
            IconButton(
              onPressed: () => setState(() {
                _month = DateTime.utc(first.year, first.month + 1, 1);
                _openDate = null;
              }),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        if (!isThisMonth)
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              onPressed: () => setState(() {
                _month = DateTime.utc(today.year, today.month, 1);
                _openDate = null;
              }),
              icon: const Icon(Icons.today, size: 18),
              label: const Text('এই মাসে ফিরুন'),
            ),
          ),
        const SizedBox(height: 4),
        for (var d = 1; d <= dim; d++) _yearRow(DateTime.utc(first.year, first.month, d), today, sd, ds, cs),
      ],
    );
  }

  Widget _yearRow(DateTime date, DateTime today, DateTime sd, DigitStyle ds, ColorScheme cs) {
    final h = s.info(date).hj;
    final wd = wdFullL(date.weekday % 7, _dayL);
    final title = date == today ? '$wd • আজ' : wd;
    final sub = '${digits(h.d, ds)} ${_hMonth(h.m)}';
    return _dayCard(date, digits(date.day, ds), title, sub, _tagOf(date, h), ds, cs, date == sd);
  }

  // ===== একটি দিনের কার্ড (সাহরি/ইফতার, ট্যাপে বিস্তারিত) =====
  Widget _dayCard(DateTime date, String lead, String title, String? sub, (String, Color)? tag, DigitStyle ds,
      ColorScheme cs, bool selected) {
    final p = _prayer(date);
    final adjD = Duration(minutes: _adj);
    final se = p.fajr.add(adjD), ie = p.maghrib.add(adjD);
    final open = _openDate == date;
    final h = s.info(date).hj;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: selected ? cs.primaryContainer.withOpacity(0.55) : cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: selected ? cs.primary : cs.outlineVariant, width: selected ? 1.5 : 1),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() {
              _selDate = date;
              _openDate = (open && selected) ? null : date;
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? cs.primary : cs.surfaceContainerHighest),
                    child: Text(lead,
                        style: TextStyle(fontWeight: FontWeight.w800, color: selected ? cs.onPrimary : cs.onSurface)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w700, color: selected ? cs.primary : null)),
                        if (sub != null)
                          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: cs.outline)),
                        if (tag != null)
                          Text(tag.$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: tag.$2, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  _miniTime('সাহরি', _tm(se, ds), null, cs),
                  const SizedBox(width: 12),
                  _miniTime('ইফতার', _tm(ie, ds), _iftarColor, cs),
                  Icon(open ? Icons.expand_more : Icons.chevron_right, size: 22, color: cs.outline),
                ],
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(color: cs.outlineVariant),
                  Text(
                      '${wdFullL(date.weekday % 7, _dayL)}, ${digits(date.day, ds)} ${_gMonth(date.month)} ${digits(date.year, ds)}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('${digits(h.d, ds)} ${_hMonth(h.m)} ${digits(h.y, ds)} হি.',
                      style: TextStyle(color: cs.outline, fontSize: 12.5)),
                  const SizedBox(height: 8),
                  Text('রোজার দৈর্ঘ্য (সাহরি → ইফতার): ${_dur(ie.difference(se), ds)}'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final e in p.list)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest.withOpacity(0.7), borderRadius: BorderRadius.circular(10)),
                          child: Text('${e.name}  ${_tm(e.time, ds)}', style: const TextStyle(fontSize: 12.5)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(ColorScheme cs, IconData ic, String text, {bool strong = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: strong ? cs.surface : cs.primaryContainer.withOpacity(0.7),
        borderRadius: BorderRadius.circular(strong ? 14 : 20),
        border: strong ? Border.all(color: cs.outlineVariant) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ic, size: 18, color: strong ? const Color(0xFF2E9E4F) : cs.primary),
          const SizedBox(width: 6),
          Flexible(
              child: Text(text,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700, color: strong ? null : cs.primary))),
        ],
      ),
    );
  }

  Widget _timeCell(String label, String time, Color color, String asset) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(asset, width: 84, height: 84, fit: BoxFit.contain, filterQuality: FilterQuality.high),
          const SizedBox(height: 10),
          Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.outline)),
          const SizedBox(height: 4),
          Text(time,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: s.tc(color == _sehriColor ? 'sehri' : 'iftar'))),
        ],
      ),
    );
  }

  Widget _miniTime(String label, String time, Color? color, ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: cs.outline)),
        Text(time,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: s.tc(label.startsWith('সাহরি') ? 'sehri' : 'iftar') ?? color)),
      ],
    );
  }

  Widget _tag(ReligiousDay r) {
    final forb = r.kind == 'forbidden';
    final c = forb ? const Color(0xFFC62828) : const Color(0xFF2E7D32);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
      child: Text(forb ? 'নিষিদ্ধ' : (r.key == 'qadr' ? 'রাত' : 'রোজা'),
          style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 12)),
    );
  }

  Widget _ruleTile(String emoji, String t, String sub, String key) {
    return ListTile(
      onTap: () => _openInfo(ReligiousDay('islam', key, t, 'observe', dayOnly(s.nowAtPlace()), emoji: emoji)),
      leading: Text(emoji, style: const TextStyle(fontSize: 24)),
      title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(sub),
      trailing: const Icon(Icons.chevron_right),
    );
  }
}
