import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../core/river_tide.dart';
import '../services/app_state.dart';
import '../services/tide_service.dart';
import 'info_card.dart';

/// একটি সংরক্ষিত ঘাট: নাম, স্থানাঙ্ক ও ওই ঘাটের জন্য মেলানো দেরি (মিনিট)
class _Ghat {
  String name;
  double lat, lon;
  int lag;
  _Ghat(this.name, this.lat, this.lon, this.lag);
  Map<String, dynamic> toJson() => {'n': name, 'la': lat, 'lo': lon, 'lag': lag};
  static _Ghat? from(dynamic j) {
    try {
      return _Ghat(j['n'] as String, (j['la'] as num).toDouble(), (j['lo'] as num).toDouble(), (j['lag'] as num).toInt());
    } catch (_) {
      return null;
    }
  }
}

double _km(double la1, double lo1, double la2, double lo2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLa = rad(la2 - la1), dLo = rad(lo2 - lo1);
  final a = math.pow(math.sin(dLa / 2), 2) + math.cos(rad(la1)) * math.cos(rad(la2)) * math.pow(math.sin(dLo / 2), 2);
  return 2 * r * math.asin(math.sqrt(a.toDouble()));
}

/// জোয়ার-ভাটা — দুটি উৎস:
///  • নদী (চাঁদ-ভিত্তিক): ডাকাতিয়া, মেঘনা, পদ্মার মতো নদীর জন্য; ঘাটের আসল জোয়ারের সময়ে একবার মিলিয়ে নিতে হয়
///  • সমুদ্র মডেল: উপকূল/মোহনার জন্য (ইন্টারনেট লাগে)
class TideScreen extends StatefulWidget {
  const TideScreen({super.key});
  @override
  State<TideScreen> createState() => _TideScreenState();
}

class _TideScreenState extends State<TideScreen> {
  TideResult? res;
  bool loading = true, failed = false;
  int? mode; // 0 = সমুদ্র মডেল, 1 = নদী (চাঁদ-ভিত্তিক)
  int lagMin = 360; // এখন যে দেরি দিয়ে হিসাব চলছে
  List<_Ghat> ghats = []; // সংরক্ষিত ঘাট (প্রতিটির নিজস্ব দেরি)
  int sel = -1; // বাছা ঘাট; -১ = কোনোটার সাথে মেলানো নেই
  bool get calibrated => sel >= 0;

  AppState get s => appState;
  Lang get l => langResolver(CalKind.bangla);

  @override
  void initState() {
    super.initState();
    try {
      final m = s.prefs.getInt('tide_mode');
      if (m != null) mode = m;
      final raw = s.prefs.getString('tide_ghats');
      if (raw != null) {
        for (final j in (jsonDecode(raw) as List)) {
          final g = _Ghat.from(j);
          if (g != null) ghats.add(g);
        }
      }
      // আগের সংস্করণে একটাই দেরি সেভ হতো — সেটাকে একটি ঘাট হিসেবে রাখা
      final lg = s.prefs.getInt('tide_lag_min');
      if (lg != null && ghats.isEmpty) {
        ghats.add(_Ghat(s.placeName, s.lat, s.lon, lg));
        _saveGhats();
      }
    } catch (_) {}
    _autoSelect();
    _load();
  }

  Future<void> _load({bool force = false}) async {
    setState(() {
      loading = true;
      failed = false;
    });
    final r = await tideService.fetch(s.lat, s.lon, force: force);
    if (!mounted) return;
    setState(() {
      res = r;
      failed = r == null;
      loading = false;
      mode ??= (r != null && r.available && r.points.isNotEmpty) ? 0 : 1;
    });
  }

  void _setMode(int m) {
    setState(() => mode = m);
    try {
      s.prefs.setInt('tide_mode', m);
    } catch (_) {}
  }

  void _saveGhats() {
    try {
      s.prefs.setString('tide_ghats', jsonEncode([for (final g in ghats) g.toJson()]));
    } catch (_) {}
  }

  /// বর্তমান লোকেশনের ১০ কিমির মধ্যে সংরক্ষিত ঘাট থাকলে সেটাই নেওয়া
  void _autoSelect() {
    var best = -1;
    var bd = 10.0;
    for (var i = 0; i < ghats.length; i++) {
      final d = _km(ghats[i].lat, ghats[i].lon, s.lat, s.lon);
      if (d <= bd) {
        bd = d;
        best = i;
      }
    }
    sel = best;
    lagMin = best >= 0 ? ghats[best].lag : 360;
  }

  Future<String?> _askName() async {
    final c = TextEditingController(text: s.placeName.split(RegExp(r'[,›]')).first.trim());
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ঘাটের নাম'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'যেমন: ডাকাতিয়া নদীর ঘাট')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('সংরক্ষণ')),
        ],
      ),
    );
    if (r == null || r.isEmpty) return null;
    return r;
  }

  /// দেরি সেভ: বাছা ঘাট থাকলে তার দেরি বদলায়, নইলে নাম জিজ্ঞেস করে বর্তমান লোকেশনে নতুন ঘাট বানায়
  Future<void> _applyLag(int v) async {
    if (sel >= 0) {
      setState(() {
        lagMin = v;
        ghats[sel].lag = v;
      });
      _saveGhats();
      return;
    }
    final name = await _askName();
    if (name == null || !mounted) return;
    setState(() {
      ghats.add(_Ghat(name, s.lat, s.lon, v));
      sel = ghats.length - 1;
      lagMin = v;
    });
    _saveGhats();
  }

  Future<void> _deleteGhat() async {
    if (sel < 0) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('"${ghats[sel].name}" মুছবেন?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('মুছুন')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      ghats.removeAt(sel);
      sel = -1;
      lagMin = 360;
    });
    _saveGhats();
  }

  String _t(String bn, String en, String ar) => [bn, en, ar][l.index];

  DateTime _noonOf(DateTime d) => s.prayerOn(d).dhuhr;

  Future<void> _calibrate() async {
    final nowW = s.nowAtPlace();
    final tod = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: nowW.hour, minute: nowW.minute),
      helpText: 'আপনার ঘাটে আজকের (বা কাছের দিনের) জোয়ার সর্বোচ্চ হওয়ার সময়',
    );
    if (tod == null || !mounted) return;
    final today = dayOnly(nowW);
    final obs = DateTime.utc(today.year, today.month, today.day, tod.hour, tod.minute);
    final v = calibrateLag(observed: obs, noonOf: _noonOf, tz: s.tzHoursFor(today));
    await _applyLag(v);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('জোয়ার ভাটা', 'Tides', 'المد والجزر')),
        actions: [if (mode == 0) IconButton(onPressed: () => _load(force: true), icon: const Icon(Icons.refresh))],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 1, label: Text('নদী'), icon: Icon(Icons.water)),
                        ButtonSegment(value: 0, label: Text('সমুদ্র মডেল'), icon: Icon(Icons.waves)),
                      ],
                      selected: {mode ?? 1},
                      onSelectionChanged: (v) => _setMode(v.first),
                    ),
                  ),
                ),
                Expanded(child: mode == 0 ? _seaBody(context) : _riverBody(context)),
              ],
            ),
    );
  }

  // ---------------- নদী (চাঁদ-ভিত্তিক) ----------------
  Widget _riverBody(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ds = s.digitsFor(s.primary);
    final now = s.nowAtPlace();
    final today = dayOnly(now);
    final tz = s.tzHoursFor(today);
    final pts = riverTides(startDay: today, days: 4, noonOf: _noonOf, tz: tz, lagMin: lagMin.toDouble());
    final st = strengthAt(now, tz);
    final next = pts.where((p) => p.time.isAfter(now)).toList();
    final nx = next.isEmpty ? null : next.first;

    String lagText() {
      final h = lagMin ~/ 60, m = lagMin % 60;
      return '${digits(h, ds)} ঘণ্টা ${digits(m, ds)} মিনিট';
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Text('📍 ${s.placeName}',
              style: TextStyle(color: cs.primary, fontSize: 18, fontWeight: FontWeight.w800)),
        ),
        Card(
          color: cs.primaryContainer.withAlpha(140),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(katalLabel(st), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('জোয়ারের জোর (আপেক্ষিক): ${digits((st * 100).round(), ds)}%',
                    style: TextStyle(color: cs.outline)),
                if (nx != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'পরের ${nx.high ? 'জোয়ার' : 'ভাটা'}: ${fmt12(nx.time, ds)} ${ampm(nx.time)}'
                    ' (${digits(nx.time.difference(now).inMinutes ~/ 60, ds)} ঘণ্টা ${digits(nx.time.difference(now).inMinutes % 60, ds)} মিনিট পর)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (ghats.isNotEmpty || calibrated)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(border: Border.all(color: cs.outlineVariant), borderRadius: BorderRadius.circular(14)),
                    child: Row(children: [
                      Expanded(
                        child: DropdownButton<int>(
                          isExpanded: true,
                          underline: const SizedBox.shrink(),
                          value: sel,
                          items: [
                            const DropdownMenuItem(value: -1, child: Text('বর্তমান লোকেশন (মেলানো হয়নি)')),
                            for (var i = 0; i < ghats.length; i++) DropdownMenuItem(value: i, child: Text('🚤 ${ghats[i].name}')),
                          ],
                          onChanged: (v) => setState(() {
                            sel = v ?? -1;
                            lagMin = sel >= 0 ? ghats[sel].lag : 360;
                          }),
                        ),
                      ),
                      if (sel >= 0)
                        IconButton(
                            onPressed: _deleteGhat, icon: const Icon(Icons.delete_outline), tooltip: 'এই ঘাট মুছুন'),
                    ]),
                  ),
                if (sel >= 0 && _km(ghats[sel].lat, ghats[sel].lon, s.lat, s.lon) > 10)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'আপনি এই ঘাট থেকে প্রায় ${digits(_km(ghats[sel].lat, ghats[sel].lon, s.lat, s.lon).round(), ds)} কিমি দূরে — এখানকার জোয়ারের সময় আলাদা হতে পারে। এখানকার আসল সময় দিয়ে নতুন করে মিলিয়ে নিন (নিচে বাটন)।',
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFFD98A0B), fontWeight: FontWeight.w600),
                    ),
                  ),
                Row(children: [
                  Icon(calibrated ? Icons.check_circle : Icons.info_outline,
                      color: calibrated ? const Color(0xFF2E7D32) : const Color(0xFFF5A623), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      calibrated ? '"${ghats[sel].name}" ঘাটের সাথে মিলানো আছে' : 'এখনো কোনো ঘাটের সাথে মেলানো হয়নি — সময় আনুমানিক',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ]),
                const SizedBox(height: 6),
                Text(
                  'ডাকাতিয়া, মেঘনা বা পদ্মার ঘাটে জোয়ার চাঁদের হিসাবে একটা নির্দিষ্ট দেরিতে আসে — দেরিটা ঘাটভেদে আলাদা। '
                  'আপনার ঘাটে যেকোনো একদিনের আসল জোয়ারের সময় দিলে পরের সব দিনের সময় মিলে যাবে।',
                  style: TextStyle(fontSize: 12.5, color: cs.outline, height: 1.4),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: _calibrate,
                    icon: const Icon(Icons.edit_calendar_outlined),
                    label: Text(calibrated ? 'এই ঘাট নতুন সময় দিয়ে মিলান' : 'আসল জোয়ারের সময় দিয়ে মিলান (নতুন ঘাট)'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  const Expanded(child: Text('চাঁদের পর জোয়ার আসতে দেরি', style: TextStyle(fontWeight: FontWeight.w600))),
                  Text(lagText(), style: TextStyle(color: cs.primary, fontWeight: FontWeight.w800)),
                ]),
                Slider(
                  value: lagMin.toDouble().clamp(0.0, 744.0).toDouble(),
                  min: 0,
                  max: 744,
                  divisions: 124,
                  onChanged: (v) => setState(() => lagMin = v.round()),
                  onChangeEnd: (v) => _applyLag(v.round()),
                ),
              ],
            ),
          ),
        ),
        for (final p in pts)
          Card(
            color: p.time.isBefore(now) ? cs.surfaceContainerHighest.withAlpha(120) : cs.primaryContainer.withAlpha(110),
            child: ListTile(
              leading: Icon(p.high ? Icons.north : Icons.south, color: p.high ? cs.primary : cs.tertiary, size: 30),
              title: Text(p.high ? 'জোয়ার (উচ্চ)' : 'ভাটা (নিম্ন)', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${uiWd(sunIdx(p.time))}, ${digits(p.time.day, ds)} ${uiMonth(p.time.month)}'
                  '${p.high ? ' • জোর ${digits((p.strength * 100).round(), ds)}%' : ''}'),
              trailing: Text('${fmt12(p.time, ds)} ${ampm(p.time)}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            ),
          ),
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'চাঁদের অবস্থান থেকে হিসাব করা আনুমানিক সময়। বৃষ্টি, উজানের পানি, বাতাস ও নদীর গভীরতার প্রভাব ধরা হয়নি — আসল সময়ের সাথে '
            'আধা-এক ঘণ্টা বা তার বেশি তফাত হতে পারে। নৌ-চলাচলের জন্য BIWTA-র সরকারি টাইড টেবিল দেখুন।',
            style: TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  // ---------------- সমুদ্র মডেল ----------------
  Widget _seaBody(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ds = s.digitsFor(s.primary);
    final now = s.nowAtPlace();
    if (failed || res == null) {
      return Center(child: Text(_t('ইন্টারনেট সংযোগ দিয়ে আবার চেষ্টা করুন', 'Check your connection and retry', 'تحقق من الاتصال')));
    }
    if (!res!.available || res!.points.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            '"${s.placeName}" সমুদ্র থেকে অনেক দূরে বা মডেলে এর ডাটা নেই। নদীর জোয়ার-ভাটার জন্য উপরে "নদী" বেছে নিন।',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
          child: Text('📍 ${s.placeName}', style: TextStyle(color: cs.primary, fontSize: 18, fontWeight: FontWeight.w800)),
        ),
        for (final p in res!.points)
          Card(
            color: p.time.isBefore(now) ? cs.surfaceContainerHighest.withAlpha(120) : cs.primaryContainer.withAlpha(110),
            child: ListTile(
              leading: Icon(p.high ? Icons.north : Icons.south, color: p.high ? cs.primary : cs.tertiary, size: 30),
              title: Text(p.high ? _t('জোয়ার (উচ্চ)', 'High tide', 'مد') : _t('ভাটা (নিম্ন)', 'Low tide', 'جزر'),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${uiWd(sunIdx(p.time))}, ${digits(p.time.day, ds)} ${uiMonth(p.time.month)}'),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(fmt12(p.time, ds), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  Text('${digits(p.level.toStringAsFixed(2), ds)} ${_t('মি.', 'm', 'م')}'),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            _t('সময় সমুদ্র-মডেল থেকে হিসাব করা (আনুমানিক)। নদীর ভেতরের ঘাটের জন্য "নদী" অপশন ব্যবহার করুন।',
                'Times come from a global ocean model (approximate). For river ghats use the River option.',
                'التوقيت تقريبي من نموذج بحري عالمي.'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
