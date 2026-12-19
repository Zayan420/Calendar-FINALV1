import 'dart:async';
import 'dart:math' as m;
import 'package:flutter/material.dart';
import 'widgets.dart';
import 'package:flutter_compass/flutter_compass.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../services/app_state.dart';
import 'info_card.dart';

AppState get _s => appState;
DigitStyle get _ds => appState.digitStyle;

String _dateStr(DateTime d) =>
    '${digits(d.day, _ds)} ${uiMonth(d.month)} ${digits(d.year, _ds)}, ${uiWd(sunIdx(d))}';

({int y, int m, int d}) diffYMD(DateTime a, DateTime b) {
  var y = b.year - a.year, mo = b.month - a.month, d = b.day - a.day;
  if (d < 0) {
    mo--;
    d += DateTime.utc(b.year, b.month, 0).day; // আগের মাসের দিন সংখ্যা
  }
  if (mo < 0) {
    y--;
    mo += 12;
  }
  return (y: y, m: mo, d: d);
}

Future<DateTime?> _pickDate(BuildContext c, DateTime initial) async {
  final p = await showDatePicker(
    context: c,
    initialDate: DateTime(initial.year, initial.month, initial.day),
    firstDate: DateTime(1900),
    lastDate: DateTime(2200),
  );
  return p == null ? null : dayOnly(p);
}

Widget _resultCard(BuildContext c, List<Widget> children) => Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      ),
    );

// ======================= বয়স গণনা =======================
class AgeScreen extends StatefulWidget {
  const AgeScreen({super.key});
  @override
  State<AgeScreen> createState() => _AgeScreenState();
}

class _AgeScreenState extends State<AgeScreen> {
  DateTime birth = DateTime.utc(2000, 1, 1);

  @override
  Widget build(BuildContext context) {
    final today = dayOnly(DateTime.now());
    final a = diffYMD(birth, today);
    final total = today.difference(birth).inDays;
    var next = DateTime.utc(today.year, birth.month, birth.day);
    if (next.isBefore(today)) next = DateTime.utc(today.year + 1, birth.month, birth.day);
    final left = next.difference(today).inDays;
    final bn = banglaOf(birth, _s.banglaAdj);
    return Scaffold(
      appBar: AppBar(title: const Text('বয়স গণনা')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
            leading: ColorIcon(Icons.cake_outlined),
            title: const Text('জন্ম তারিখ'),
            subtitle: Text(_dateStr(birth)),
            trailing: const Icon(Icons.edit_calendar),
            onTap: () async {
              final p = await _pickDate(context, birth);
              if (p != null) setState(() => birth = p);
            },
          ),
          if (!birth.isAfter(today))
            _resultCard(context, [
              Text('${digits(a.y, _ds)} বছর ${digits(a.m, _ds)} মাস ${digits(a.d, _ds)} দিন',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('মোট ${digits(total, _ds)} দিন (${digits(total ~/ 7, _ds)} সপ্তাহ)'),
              Text('জন্ম বঙ্গাব্দে: ${digits(bn.d, _ds)} ${monthName(CalKind.bangla, bn.m)} ${digits(bn.y, _ds)}'),
              Text('পরবর্তী জন্মদিন: ${left == 0 ? 'আজই!' : '${digits(left, _ds)} দিন পর'} (${uiWd(sunIdx(next))})'),
            ])
          else
            const Padding(padding: EdgeInsets.all(16), child: Text('জন্ম তারিখ ভবিষ্যতের হতে পারে না')),
        ],
      ),
    );
  }
}

// ======================= তারিখ পার্থক্য =======================
class DateDiffScreen extends StatefulWidget {
  const DateDiffScreen({super.key});
  @override
  State<DateDiffScreen> createState() => _DateDiffScreenState();
}

class _DateDiffScreenState extends State<DateDiffScreen> {
  DateTime from = dayOnly(DateTime.now());
  DateTime to = dayOnly(DateTime.now());

  Widget _tile(String label, DateTime d, void Function(DateTime) set) => ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
        title: Text(label),
        subtitle: Text(_dateStr(d)),
        trailing: const Icon(Icons.edit_calendar),
        onTap: () async {
          final p = await _pickDate(context, d);
          if (p != null) setState(() => set(p));
        },
      );

  @override
  Widget build(BuildContext context) {
    final a = from.isAfter(to) ? to : from;
    final b = from.isAfter(to) ? from : to;
    final dd = diffYMD(a, b);
    final days = b.difference(a).inDays;
    return Scaffold(
      appBar: AppBar(title: const Text('তারিখ পার্থক্য')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _tile('শুরুর তারিখ', from, (d) => from = d),
          const SizedBox(height: 10),
          _tile('শেষের তারিখ', to, (d) => to = d),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() {
                final t = from;
                from = to;
                to = t;
              }),
              icon: const Icon(Icons.swap_vert),
              label: const Text('অদলবদল'),
            ),
          ),
          _resultCard(context, [
            Text('${digits(dd.y, _ds)} বছর ${digits(dd.m, _ds)} মাস ${digits(dd.d, _ds)} দিন',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('মোট ${digits(days, _ds)} দিন'),
            Text('= ${digits(days ~/ 7, _ds)} সপ্তাহ ${digits(days % 7, _ds)} দিন'),
          ]),
        ],
      ),
    );
  }
}

// ======================= সময় পার্থক্য (তারিখ + সময়) =======================
// শুরু ও শেষ — তারিখ ও সময় দুটোই বেছে নেওয়া যায় (সব ঘর শুরুতে ফাঁকা)। ২৪ ঘণ্টা বা AM/PM ধাঁচে সময় দেওয়া যায়।
// তারিখ না দিলে শুধু সময় ধরে হিসাব: একই দিন, শেষ সময় শুরুর আগে হলে পরের দিন (বা নিচের চিপ থেকে দিন বেছে)।
class TimeDiffScreen extends StatefulWidget {
  const TimeDiffScreen({super.key});
  @override
  State<TimeDiffScreen> createState() => _TimeDiffScreenState();
}

class _TimeDiffScreenState extends State<TimeDiffScreen> {
  DateTime? fromD, toD;
  int? from, to; // দিনের শুরু থেকে মিনিট
  bool h24 = true; // true = ২৪ ঘণ্টার ঘড়ি, false = AM/PM
  int? dayOff; // শুধু-সময় মোডে: শেষ সময় শুরুর কত দিন পরে (null = স্বয়ংক্রিয়)
  final _breakCtl = TextEditingController();

  @override
  void dispose() {
    _breakCtl.dispose();
    super.dispose();
  }

  bool get _dated => fromD != null || toD != null;

  String _fmt(int min, {bool end = false}) {
    if (h24) {
      if (end && min == 0 && !_dated && dayOff == 1) return '${digits(24, _ds)}:${digits('00', _ds)}';
      return fmtMin(min, _ds);
    }
    final h = min ~/ 60, mi = min % 60;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '${digits(h12, _ds)}:${digits(mi.toString().padLeft(2, '0'), _ds)} ${h < 12 ? 'AM' : 'PM'}';
  }

  Widget _box(String label, String? value, IconData icon, VoidCallback onTap, {String hint = 'বেছে নিন'}) => ListTile(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
        title: Text(label),
        subtitle: Text(value ?? hint,
            style: TextStyle(fontSize: value == null ? 15 : 18, fontWeight: value == null ? FontWeight.w400 : FontWeight.w700)),
        trailing: Icon(icon),
        onTap: onTap,
      );

  Future<void> _pickD(DateTime? cur, void Function(DateTime) set) async {
    final p = await _pickDate(context, cur ?? dayOnly(DateTime.now()));
    if (p != null) setState(() => set(p));
  }

  /// গোল ঘড়ি (গুগল ক্যালেন্ডারের মতো): কাঁটা টেনে বা ট্যাপ করে ঘণ্টা, তারপর মিনিট। ২৪ ঘণ্টা = ভেতর-বাইরে দুই বৃত্ত; AM/PM = এক বৃত্ত + AM/PM বাটন
  Future<void> _pickT(int? cur, void Function(int) set) async {
    final nowT = TimeOfDay.now();
    final init = cur ?? (nowT.hour * 60 + nowT.minute);
    final r = await showDialog<int>(
      context: context,
      builder: (c) => ClockPickerDialog(initialMinutes: init, h24: h24, ds: _ds),
    );
    if (r != null) setState(() => set(r));
  }

  @override
  Widget build(BuildContext context) {
    // মোট মিনিট নির্ণয়
    int? total;
    String? note;
    final bothDates = fromD != null && toD != null;
    if (bothDates) {
      // তারিখ দুটোই দেওয়া; সময় না দিলে ০০:০০ ধরা হয় (দুটোর একটা দিলে অপরটার জন্য অপেক্ষা)
      if ((from == null) == (to == null)) {
        final s = DateTime.utc(fromD!.year, fromD!.month, fromD!.day).add(Duration(minutes: from ?? 0));
        final e = DateTime.utc(toD!.year, toD!.month, toD!.day).add(Duration(minutes: to ?? 0));
        total = e.difference(s).inMinutes;
        if (total < 0) {
          note = 'শেষ তারিখ-সময় শুরুর আগে পড়ছে';
          total = null;
        }
      }
    } else if (!_dated && from != null && to != null) {
      final off = dayOff ?? (to! < from! ? 1 : 0);
      total = off * 24 * 60 + to! - from!;
      if (total < 0) {
        note = 'শেষ সময় শুরুর আগে পড়ছে — নিচে "শেষ সময় কোন দিনে" ঠিক করুন';
        total = null;
      } else if (dayOff == null && to! < from!) {
        note = 'শেষ সময় শুরুর আগে, তাই পরের দিন ধরা হয়েছে';
      }
    }
    Widget? result;
    if (total != null) {
      final brk = int.tryParse(_breakCtl.text.trim()) ?? 0;
      final tt = (total - brk).clamp(0, 1 << 30).toInt();
      final d = tt ~/ (24 * 60), h = (tt % (24 * 60)) ~/ 60, mi = tt % 60;
      final hh = tt ~/ 60;
      final dec = (tt / 60).toStringAsFixed(2);
      result = _resultCard(context, [
        Text(
            d > 0
                ? '${digits(d, _ds)} দিন ${digits(h, _ds)} ঘণ্টা ${digits(mi, _ds)} মিনিট'
                : '${digits(h, _ds)} ঘণ্টা ${digits(mi, _ds)} মিনিট',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (d > 0) Text('= ${digits(hh, _ds)} ঘণ্টা ${digits(mi, _ds)} মিনিট'),
        Text('মোট ${digits(tt, _ds)} মিনিট'),
        Text('= ${digits(dec, _ds)} ঘণ্টা'),
        if (note != null) Text(note),
      ]);
    } else if (note != null) {
      result = _resultCard(context, [Text(note)]);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('সময় পার্থক্য'),
        actions: [
          IconButton(
            tooltip: 'সব মুছুন',
            icon: const Icon(Icons.restart_alt),
            onPressed: () => setState(() {
              fromD = toD = null;
              from = to = null;
              dayOff = null;
              _breakCtl.clear();
            }),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('২৪ ঘণ্টা')),
                ButtonSegment(value: false, label: Text('AM / PM')),
              ],
              selected: {h24},
              onSelectionChanged: (v) => setState(() => h24 = v.first),
            ),
          ),
          const SizedBox(height: 14),
          const Text('শুরু', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          _box('তারিখ', fromD == null ? null : _dateStr(fromD!), Icons.edit_calendar, () => _pickD(fromD, (v) => fromD = v),
              hint: 'তারিখ বেছে নিন (ঐচ্ছিক)'),
          const SizedBox(height: 8),
          _box('সময়', from == null ? null : _fmt(from!), Icons.access_time, () => _pickT(from, (v) => from = v),
              hint: 'সময় বেছে নিন'),
          const SizedBox(height: 16),
          const Text('শেষ', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          _box('তারিখ', toD == null ? null : _dateStr(toD!), Icons.edit_calendar, () => _pickD(toD, (v) => toD = v),
              hint: 'তারিখ বেছে নিন (ঐচ্ছিক)'),
          const SizedBox(height: 8),
          _box('সময়', to == null ? null : _fmt(to!, end: true), Icons.access_time, () => _pickT(to, (v) {
            to = v;
            if (dayOff == 1 && v != 0) dayOff = null;
          }), hint: 'সময় বেছে নিন'),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() {
                to = 0; // ২৪:০০ = পরের দিনের ০০:০০
                if (toD != null) {
                  toD = addDays(toD!, 1);
                } else if (fromD == null) {
                  dayOff = 1;
                }
              }),
              icon: const Icon(Icons.nights_stay_outlined),
              label: Text(h24 ? 'শেষ সময় ২৪:০০ (মধ্যরাত)' : 'শেষ সময় ১২:০০ AM (মধ্যরাত, দিনের শেষ)'),
            ),
          ),
          if (!_dated) ...[
            const Padding(
              padding: EdgeInsets.only(top: 4, bottom: 4),
              child: Text('তারিখ না দিলে — শেষ সময় কোন দিনে'),
            ),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('স্বয়ংক্রিয়'),
                  selected: dayOff == null,
                  onSelected: (_) => setState(() => dayOff = null),
                ),
                for (var k = 0; k <= 7; k++)
                  ChoiceChip(
                    label: Text(k == 0 ? 'একই দিন' : '+${digits(k, _ds)} দিন'),
                    selected: dayOff == k,
                    onSelected: (_) => setState(() => dayOff = k),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _breakCtl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'বিরতি বাদ দিন (মিনিট) — ঐচ্ছিক',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (result != null) result,
        ],
      ),
    );
  }
}

// ======================= দিন গণনা (কাউন্টডাউন) =======================
class DayCounterScreen extends StatelessWidget {
  const DayCounterScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final title = TextEditingController();
    var date = dayOnly(DateTime.now());
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('নতুন দিন গণনা'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: title, decoration: const InputDecoration(labelText: 'শিরোনাম (যেমন: ঈদ, পরীক্ষা)')),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_dateStr(date)),
                trailing: const Icon(Icons.edit_calendar),
                onTap: () async {
                  final p = await _pickDate(c, date);
                  if (p != null) set(() => date = p);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('বাতিল')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('সেভ')),
          ],
        ),
      ),
    );
    if (ok == true && title.text.trim().isNotEmpty) {
      _s.counters = [..._s.counters, '${title.text.trim().replaceAll('|', ' ')}|${ymd(date)}'];
      await _s.save();
    }
    title.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final today = dayOnly(DateTime.now());
        final cs = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(title: const Text('দিন গণনা')),
          floatingActionButton: FloatingActionButton(onPressed: () => _add(context), child: const Icon(Icons.add)),
          body: _s.counters.isEmpty
              ? const Center(child: Text('+ চেপে একটি দিন যোগ করুন'))
              : ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (var i = 0; i < _s.counters.length; i++)
                      Builder(builder: (_) {
                        final parts = _s.counters[i].split('|');
                        final d = parseYmd(parts[1]);
                        final diff = d.difference(today).inDays;
                        final txt = diff == 0
                            ? 'আজই!'
                            : (diff > 0 ? '${digits(diff, _ds)} দিন বাকি' : '${digits(-diff, _ds)} দিন আগে');
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: diff >= 0 ? cs.primaryContainer : cs.surfaceContainerHighest,
                              child: Text(digits(diff.abs(), _ds), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                            title: Text(parts[0]),
                            subtitle: Text('${_dateStr(d)}\n$txt'),
                            isThreeLine: true,
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () {
                                _s.counters = [..._s.counters]..removeAt(i);
                                _s.save();
                              },
                            ),
                          ),
                        );
                      }),
                  ],
                ),
        );
      },
    );
  }
}

// ======================= দিক নির্ণয় / কিবলা =======================
const _kaabaLat = 21.4225, _kaabaLon = 39.8262;

double _rad(double d) => d * m.pi / 180;
double _deg(double r) => r * 180 / m.pi;

/// উত্তর থেকে ঘড়ির কাঁটার দিকে কিবলার কোণ
double qiblaBearing(double lat, double lon) {
  final p1 = _rad(lat), p2 = _rad(_kaabaLat), dl = _rad(_kaabaLon - lon);
  final y = m.sin(dl) * m.cos(p2);
  final x = m.cos(p1) * m.sin(p2) - m.sin(p1) * m.cos(p2) * m.cos(dl);
  return (_deg(m.atan2(y, x)) + 360) % 360;
}

double distanceKm(double lat, double lon, double lat2, double lon2) {
  const r = 6371.0;
  final dLat = _rad(lat2 - lat), dLon = _rad(lon2 - lon);
  final a = m.pow(m.sin(dLat / 2), 2) + m.cos(_rad(lat)) * m.cos(_rad(lat2)) * m.pow(m.sin(dLon / 2), 2);
  return 2 * r * m.asin(m.sqrt(a.toDouble()));
}

String _dir8(double b) {
  const n = ['উত্তর', 'উত্তর-পূর্ব', 'পূর্ব', 'দক্ষিণ-পূর্ব', 'দক্ষিণ', 'দক্ষিণ-পশ্চিম', 'পশ্চিম', 'উত্তর-পশ্চিম'];
  return n[((b + 22.5) % 360 ~/ 45)];
}

class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final q = qiblaBearing(_s.lat, _s.lon);
    final km = distanceKm(_s.lat, _s.lon, _kaabaLat, _kaabaLon);
    final stream = FlutterCompass.events;
    return Scaffold(
      appBar: AppBar(title: const Text('দিক নির্ণয় (কিবলা)')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(_s.placeName, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('কাবা শরীফ ${_dir8(q)} দিকে — উত্তর থেকে ${digits(q.round(), _ds)}°',
              textAlign: TextAlign.center, style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700, fontSize: 16)),
          Text('দূরত্ব প্রায় ${digits(km.round(), _ds)} কিমি', textAlign: TextAlign.center),
          const SizedBox(height: 20),
          SizedBox(
            height: 300,
            child: stream == null
                ? _dial(context, q, null)
                : StreamBuilder<CompassEvent>(
                    stream: stream,
                    builder: (c, snap) => _dial(context, q, snap.data?.heading),
                  ),
          ),
          const SizedBox(height: 12),
          const Text(
            'ফোনটি সমতলে ধরে রাখুন। তীর (▲) কাবার দিক দেখায়। কাছাকাছি ধাতু/চুম্বক থাকলে কম্পাস ভুল দেখাতে পারে — আশেপাশে সরিয়ে নিন বা ফোন ৮ আকারে ঘোরান।',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _dial(BuildContext context, double q, double? heading) {
    final cs = Theme.of(context).colorScheme;
    final h = heading ?? 0;
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // ডায়াল: উত্তর চিহ্নসহ, ফোনের ঘোরার উল্টো দিকে ঘোরে
          Transform.rotate(
            angle: -_rad(h),
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: cs.outlineVariant, width: 3),
                color: cs.surfaceContainerHighest.withAlpha(90),
              ),
              child: Stack(children: [
                Align(alignment: Alignment.topCenter, child: Padding(padding: const EdgeInsets.only(top: 8), child: Text('উ', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.red.shade700, fontSize: 18)))),
                const Align(alignment: Alignment.bottomCenter, child: Padding(padding: EdgeInsets.only(bottom: 8), child: Text('দ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)))),
                const Align(alignment: Alignment.centerRight, child: Padding(padding: EdgeInsets.only(right: 10), child: Text('পূ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)))),
                const Align(alignment: Alignment.centerLeft, child: Padding(padding: EdgeInsets.only(left: 10), child: Text('প', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)))),
              ]),
            ),
          ),
          // কিবলার তীর: (কিবলা কোণ − ফোনের দিক)
          Transform.rotate(
            angle: _rad(q - h),
            child: SizedBox(
              width: 280,
              height: 280,
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 34),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.navigation, color: cs.primary, size: 48),
                    Container(width: 4, height: 70, decoration: BoxDecoration(color: cs.primary.withAlpha(140), borderRadius: BorderRadius.circular(2))),
                  ]),
                ),
              ),
            ),
          ),
          if (heading == null)
            Positioned(
              bottom: 0,
              child: Text('কম্পাস সেন্সর পাওয়া যায়নি — উত্তর থেকে ${digits(q.round(), _ds)}° দিকে মুখ করুন',
                  style: const TextStyle(fontSize: 11)),
            ),
        ],
      ),
    );
  }
}


// ======================= গোল ঘড়ি দিয়ে সময় বাছাই =======================
class ClockPickerDialog extends StatefulWidget {
  final int initialMinutes;
  final bool h24;
  final DigitStyle ds;
  const ClockPickerDialog({super.key, required this.initialMinutes, required this.h24, required this.ds});
  @override
  State<ClockPickerDialog> createState() => _ClockPickerDialogState();
}

class _ClockPickerDialogState extends State<ClockPickerDialog> {
  late int hour = widget.initialMinutes ~/ 60; // ০–২৩
  late int minute = widget.initialMinutes % 60;
  bool minuteMode = false;
  bool typing = false; // কিবোর্ডে সরাসরি লেখার মোড
  String? err;
  late final TextEditingController hCtl = TextEditingController();
  late final TextEditingController mCtl = TextEditingController();
  static const double size = 260;
  static const double outerR = 104, innerR = 66;

  bool get h24 => widget.h24;
  bool get pm => hour >= 12;

  @override
  void dispose() {
    hCtl.dispose();
    mCtl.dispose();
    super.dispose();
  }

  // বাংলা/আরবি অঙ্ক লিখলেও ইংরেজি অঙ্কে বদলে নেওয়া
  int? _parse(String s) {
    const bn = '০১২৩৪৫৬৭৮৯', ar = '٠١٢٣٤٥٦٧٨٩';
    final b = StringBuffer();
    for (final ch in s.trim().split('')) {
      final i = bn.indexOf(ch) >= 0 ? bn.indexOf(ch) : ar.indexOf(ch);
      b.write(i >= 0 ? '$i' : ch);
    }
    return int.tryParse(b.toString());
  }

  void _enterTyping() {
    final shown = h24 ? hour : (hour % 12 == 0 ? 12 : hour % 12);
    hCtl.text = shown.toString().padLeft(2, '0');
    mCtl.text = minute.toString().padLeft(2, '0');
    setState(() {
      typing = true;
      err = null;
    });
  }

  /// লেখা ঘণ্টা-মিনিট যাচাই করে hour/minute-এ বসায়; ভুল হলে false
  bool _applyTyped() {
    final h = _parse(hCtl.text), mi = _parse(mCtl.text);
    if (h == null || mi == null) {
      setState(() => err = 'ঘণ্টা ও মিনিট সংখ্যায় লিখুন');
      return false;
    }
    if (mi < 0 || mi > 59) {
      setState(() => err = 'মিনিট ০ থেকে ৫৯ এর মধ্যে হতে হবে');
      return false;
    }
    if (h24) {
      if (h < 0 || h > 23) {
        setState(() => err = 'ঘণ্টা ০ থেকে ২৩ এর মধ্যে হতে হবে');
        return false;
      }
      hour = h;
    } else {
      if (h < 1 || h > 12) {
        setState(() => err = 'ঘণ্টা ১ থেকে ১২ এর মধ্যে হতে হবে');
        return false;
      }
      hour = (h % 12) + (pm ? 12 : 0);
    }
    minute = mi;
    setState(() => err = null);
    return true;
  }

  Widget _field(TextEditingController c, String label) => SizedBox(
        width: 84,
        child: TextField(
          controller: c,
          autofocus: label == 'ঘণ্টা',
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 2,
          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            labelText: label,
            counterText: '',
            border: const OutlineInputBorder(),
          ),
        ),
      );

  String _n(int v, {bool pad = false}) => digits(pad ? v.toString().padLeft(2, '0') : v, widget.ds);

  void _touch(Offset pos, {required bool end}) {
    final dx = pos.dx - size / 2, dy = pos.dy - size / 2;
    var ang = m.atan2(dx, -dy); // ওপর থেকে ঘড়ির কাঁটার দিকে
    if (ang < 0) ang += 2 * m.pi;
    final dist = m.sqrt(dx * dx + dy * dy);
    setState(() {
      if (!minuteMode) {
        final idx = (ang / (m.pi / 6)).round() % 12;
        if (h24) {
          final inner = dist < (outerR + innerR) / 2 + 2;
          hour = inner ? (idx == 0 ? 0 : idx + 12) : (idx == 0 ? 12 : idx);
        } else {
          final h12 = idx == 0 ? 12 : idx;
          hour = (h12 % 12) + (pm ? 12 : 0);
        }
        if (end) minuteMode = true; // ঘণ্টা বাছা শেষ — এবার মিনিট
      } else {
        minute = (ang / (2 * m.pi) * 60).round() % 60;
      }
    });
  }

  void _setPm(bool v) => setState(() {
        if (v && hour < 12) hour += 12;
        if (!v && hour >= 12) hour -= 12;
      });

  Widget _segment(String text, bool selected, VoidCallback onTap) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        width: 78,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? cs.primary : cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.w600,
                color: selected ? cs.onPrimary : cs.onSurface)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final shownHour = h24 ? hour : (hour % 12 == 0 ? 12 : hour % 12);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (typing) _field(hCtl, 'ঘণ্টা') else _segment(_n(shownHour, pad: true), !minuteMode, () => setState(() => minuteMode = false)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(':', style: TextStyle(fontSize: 38, fontWeight: FontWeight.w700)),
                ),
                if (typing) _field(mCtl, 'মিনিট') else _segment(_n(minute, pad: true), minuteMode, () => setState(() => minuteMode = true)),
                if (!h24) ...[
                  const SizedBox(width: 10),
                  Column(
                    children: [
                      for (final isPm in [false, true])
                        Padding(
                          padding: EdgeInsets.only(bottom: isPm ? 0 : 4),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => _setPm(isPm),
                            child: Container(
                              width: 52,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: pm == isPm ? cs.primaryContainer : Colors.transparent,
                                border: Border.all(color: cs.outline),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(isPm ? 'PM' : 'AM',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: pm == isPm ? cs.onPrimaryContainer : cs.onSurfaceVariant)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 18),
            if (typing)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(err ?? (h24 ? 'ঘণ্টা (০–২৩) ও মিনিট (০–৫৯) লিখুন' : 'ঘণ্টা (১–১২) ও মিনিট (০–৫৯) লিখুন'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: err != null ? cs.error : cs.onSurfaceVariant)),
              )
            else
              GestureDetector(
                onPanStart: (d) => _touch(d.localPosition, end: false),
                onPanUpdate: (d) => _touch(d.localPosition, end: false),
                onPanEnd: (_) => setState(() {
                  if (!minuteMode) minuteMode = true;
                }),
                onTapUp: (d) => _touch(d.localPosition, end: true),
                child: CustomPaint(
                  size: const Size(size, size),
                  painter: _ClockPainter(
                    minuteMode: minuteMode,
                    h24: h24,
                    hour: hour,
                    minute: minute,
                    cs: cs,
                    label: (v) => _n(v),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton(
                  tooltip: typing ? 'ঘড়ি দেখুন' : 'কিবোর্ডে লিখুন',
                  icon: Icon(typing ? Icons.schedule : Icons.keyboard_outlined),
                  onPressed: () {
                    if (typing) {
                      if (_applyTyped()) setState(() => typing = false);
                    } else {
                      _enterTyping();
                    }
                  },
                ),
                const Spacer(),
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('বাতিল')),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    if (typing && !_applyTyped()) return;
                    Navigator.pop(context, hour * 60 + minute);
                  },
                  child: const Text('ঠিক আছে'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  final bool minuteMode, h24;
  final int hour, minute;
  final ColorScheme cs;
  final String Function(int) label;
  _ClockPainter({
    required this.minuteMode,
    required this.h24,
    required this.hour,
    required this.minute,
    required this.cs,
    required this.label,
  });

  static const outerR = _ClockPickerDialogState.outerR;
  static const innerR = _ClockPickerDialogState.innerR;

  Offset _pt(Offset c, double r, double ang) => Offset(c.dx + r * m.sin(ang), c.dy - r * m.cos(ang));

  void _text(Canvas canvas, String s, Offset at, Color color, double fs, {bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(color: color, fontSize: fs, fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(c, size.width / 2, Paint()..color = cs.surfaceContainerHighest);

    // বর্তমান বাছাইয়ের কোণ ও ব্যাসার্ধ
    double selAng, selR;
    if (!minuteMode) {
      final idx = hour % 12;
      selAng = idx * m.pi / 6;
      selR = h24 && (hour == 0 || hour > 12) ? innerR : outerR;
    } else {
      selAng = minute * m.pi / 30;
      selR = outerR;
    }
    final selPt = _pt(c, selR, selAng);
    final accent = Paint()..color = cs.primary;
    canvas.drawLine(c, selPt, accent..strokeWidth = 2);
    canvas.drawCircle(c, 4, accent);
    canvas.drawCircle(selPt, 19, Paint()..color = cs.primary);
    if (minuteMode && minute % 5 != 0) {
      canvas.drawCircle(selPt, 3, Paint()..color = cs.onPrimary); // ৫-এর গুণিতক না হলে ভেতরে ছোট বিন্দু
    }

    // সংখ্যাগুলো
    if (!minuteMode) {
      for (var i = 0; i < 12; i++) {
        final ang = i * m.pi / 6;
        final outerVal = i == 0 ? 12 : i;
        final isSelOuter = !(h24 && (hour == 0 || hour > 12)) && hour % 12 == i;
        _text(canvas, label(outerVal), _pt(c, outerR, ang), isSelOuter ? cs.onPrimary : cs.onSurface, 16, bold: isSelOuter);
        if (h24) {
          final innerVal = i == 0 ? 0 : i + 12;
          final isSelInner = (hour == 0 || hour > 12) && hour == innerVal;
          _text(canvas, label(innerVal).padLeft(2, label(0)), _pt(c, innerR, ang),
              isSelInner ? cs.onPrimary : cs.onSurfaceVariant, 13, bold: isSelInner);
        }
      }
    } else {
      for (var i = 0; i < 12; i++) {
        final v = i * 5;
        final sel = minute == v;
        _text(canvas, label(v), _pt(c, outerR, i * m.pi / 6), sel ? cs.onPrimary : cs.onSurface, 16, bold: sel);
      }
    }
  }

  @override
  bool shouldRepaint(_ClockPainter o) =>
      o.minuteMode != minuteMode || o.hour != hour || o.minute != minute || o.h24 != h24 || o.cs != cs;
}
