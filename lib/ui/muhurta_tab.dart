// মুহূর্ত ট্যাব (হিন্দু পঞ্জিকা): শুভ ক্ষণ, অশুভ কাল, দিনমানের ৮ ভাগ, চৌঘড়িয়া, দিনের পাঁচ ভাগ ও হোরা।
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/hindu.dart';
import '../core/moon.dart';
import '../core/names.dart';
import '../services/app_state.dart';
import '../services/store.dart';
import 'info_card.dart' show fmt12, ampm;

String durText(int m, DigitStyle ds) {
  final h = m ~/ 60, mm = m % 60;
  if (h == 0) return '${digits(mm, ds)} মি.';
  if (mm == 0) return '${digits(h, ds)} ঘ.';
  return '${digits(h, ds)}:${digits(mm.toString().padLeft(2, '0'), ds)}';
}

Color _nc(Nature n) => switch (n) {
      Nature.good => const Color(0xFF2E7D32),
      Nature.mid => const Color(0xFFEF6C00),
      Nature.bad => const Color(0xFFC62828),
      Nature.special => const Color(0xFF3949AB),
    };

IconData _iconOf(String name) {
  if (name.contains('ব্রাহ্ম')) return Icons.self_improvement;
  if (name.contains('অভিজিৎ')) return Icons.wb_sunny_rounded;
  if (name.contains('গোধূলি')) return Icons.wb_twilight;
  if (name.contains('প্রদোষ')) return Icons.local_fire_department_rounded;
  if (name.contains('নিশীথ')) return Icons.nightlight_round;
  if (name.contains('রাহু')) return Icons.dark_mode_rounded;
  if (name.contains('যম')) return Icons.block_rounded;
  if (name.contains('গুলিক')) return Icons.warning_amber_rounded;
  return Icons.schedule_rounded;
}

class MuhurtaTab extends StatefulWidget {
  const MuhurtaTab({super.key});
  @override
  State<MuhurtaTab> createState() => _MuhurtaTabState();
}

class _MuhurtaTabState extends State<MuhurtaTab> {
  DateTime date = dayOnly(DateTime.now());
  bool _cgNight = false;

  /// বারবেলা/কালবেলা: বার অনুযায়ী দিনমানের কত নম্বর ভাগ (০ = দেখাবেন না)।
  /// ছাপা পঞ্জিকাভেদে নিয়ম আলাদা, তাই নিজের পঞ্জিকা মিলিয়ে বদলানো যায়।
  Map<String, List<int>> get _bk {
    final raw = store.read('barbela', {
      '0': [4, 5]
    });
    final m = <String, List<int>>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        if (v is List && v.length == 2) m['$k'] = [(v[0] as num).toInt(), (v[1] as num).toInt()];
      });
    }
    return m;
  }

  Future<void> _editBk() async {
    final cur = _bk;
    final vals = {for (var i = 0; i < 7; i++) '$i': List<int>.from(cur['$i'] ?? [0, 0])};
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('বারবেলা ও কালবেলা — আপনার পঞ্জিকা অনুযায়ী',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const Text('দিনমানকে ৮ ভাগ করলে কত নম্বর ভাগ? ০ = দেখাবেন না', style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 8),
                  for (var i = 0; i < 7; i++)
                    Row(
                      children: [
                        SizedBox(width: 100, child: Text(uiWd(i))),
                        const Text('বারবেলা '),
                        DropdownButton<int>(
                          value: vals['$i']![0],
                          items: [for (var n = 0; n <= 8; n++) DropdownMenuItem(value: n, child: Text('$n'))],
                          onChanged: (v) => setS(() => vals['$i']![0] = v ?? 0),
                        ),
                        const SizedBox(width: 14),
                        const Text('কালবেলা '),
                        DropdownButton<int>(
                          value: vals['$i']![1],
                          items: [for (var n = 0; n <= 8; n++) DropdownMenuItem(value: n, child: Text('$n'))],
                          onChanged: (v) => setS(() => vals['$i']![1] = v ?? 0),
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () {
                      store.write('barbela', vals);
                      Navigator.pop(ctx);
                    },
                    child: const Text('সংরক্ষণ'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    setState(() {});
  }

  String _range(KaalSlot k, DigitStyle ds) =>
      '${fmt12(k.a, ds)} ${ampm(k.a)} – ${fmt12(k.b, ds)} ${ampm(k.b)}';

  String _left(Duration d, DigitStyle ds) {
    final m = d.inMinutes < 1 ? 1 : d.inMinutes;
    final h = m ~/ 60, mm = m % 60;
    if (h == 0) return '${digits(mm, ds)} মিনিট';
    if (mm == 0) return '${digits(h, ds)} ঘণ্টা';
    return '${digits(h, ds)} ঘণ্টা ${digits(mm, ds)} মিনিট';
  }

  Future<void> _pick() async {
    final d = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => date = dayOnly(d));
  }

  Widget _pill(String text, {IconData? icon}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withAlpha(40), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: Colors.white), const SizedBox(width: 4)],
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ]),
      );

  Widget _header(ColorScheme cs, DigitStyle ds, HinduDay hd, DateTime sr, DateTime ss) {
    final wd = sunIdx(date);
    final dayLen = ss.difference(sr).inMinutes;
    final c1 = cs.primary, c2 = Color.lerp(cs.primary, cs.tertiary, 0.65) ?? cs.tertiary;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      padding: const EdgeInsets.fromLTRB(18, 14, 6, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c1, c2]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: c1.withAlpha(70), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _pick,
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🪔 মুহূর্ত', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text('${uiWd(wd)}, ${digits(date.day, ds)} ${uiMonth(date.month)} ${digits(date.year, ds)}',
                          style: TextStyle(color: Colors.white.withAlpha(230), fontSize: 14)),
                    ],
                  ),
                ),
              ),
              IconButton(
                  onPressed: () => setState(() => date = addDays(date, -1)),
                  icon: const Icon(Icons.chevron_left_rounded, color: Colors.white)),
              IconButton(
                  onPressed: () => setState(() => date = dayOnly(DateTime.now())),
                  icon: const Icon(Icons.today_rounded, color: Colors.white)),
              IconButton(
                  onPressed: () => setState(() => date = addDays(date, 1)),
                  icon: const Icon(Icons.chevron_right_rounded, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _pill('${weekdayGraha[wd]} • ${weekdayDeva[wd]}', icon: Icons.auto_awesome),
                _pill('${pakshaName(hd.tithi)} ${tithiName(hd.tithi)}', icon: Icons.brightness_2_rounded),
                _pill(hd.monthLabel),
                _pill('${fmt12(sr, ds)} ${ampm(sr)}', icon: Icons.wb_sunny_outlined),
                _pill('${fmt12(ss, ds)} ${ampm(ss)}', icon: Icons.wb_twilight),
                _pill('দিনমান ${durText(dayLen, ds)}', icon: Icons.timelapse_rounded),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _banner(List<KaalSlot> kaals, List<KaalSlot> cg, DateTime now, DigitStyle ds) {
    final active = kaals.where((k) => k.contains(now)).toList();
    final bad = active.where((k) => k.nature == Nature.bad).toList();
    final warn = active.where((k) => k.nature == Nature.mid).toList();
    final good = active.where((k) => k.nature == Nature.good || k.nature == Nature.special).toList();
    KaalSlot? cur;
    for (final k in cg) {
      if (k.contains(now)) cur = k;
    }
    final Color c;
    final String title;
    final String sub;
    final IconData icon;
    if (bad.isNotEmpty) {
      c = _nc(Nature.bad);
      icon = Icons.warning_amber_rounded;
      title = 'এখন অশুভ কাল: ${bad.map((e) => e.name).join(', ')}';
      sub = 'আর ${_left(bad.map((e) => e.b).reduce((a, b) => a.isBefore(b) ? a : b).difference(now), ds)} পরে শেষ';
    } else if (good.isNotEmpty) {
      c = _nc(Nature.good);
      icon = Icons.auto_awesome;
      title = 'এখন শুভক্ষণ: ${good.map((e) => e.name).join(', ')}';
      sub = 'আর ${_left(good.map((e) => e.b).reduce((a, b) => a.isBefore(b) ? a : b).difference(now), ds)} পরে শেষ';
    } else if (cur != null) {
      c = _nc(cur.nature);
      icon = Icons.schedule_rounded;
      title = 'এখন চৌঘড়িয়া: ${cur.name} (${natureLabel(cur.nature)})';
      sub = '${cur.note} • আর ${_left(cur.b.difference(now), ds)}';
    } else {
      c = _nc(Nature.special);
      icon = Icons.schedule_rounded;
      title = 'এখন কোনো বিশেষ কাল চলছে না';
      sub = 'নিচে আজকের সব কাল দেখুন';
    }
    String? next;
    for (final k in kaals) {
      if (k.nature == Nature.bad && k.a.isAfter(now)) {
        next = 'পরবর্তী অশুভ কাল: ${k.name} — ${fmt12(k.a, ds)} ${ampm(k.a)}';
        break;
      }
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withAlpha(120), width: 1.4),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: c)),
                const SizedBox(height: 2),
                Text(sub, style: const TextStyle(fontSize: 12.5)),
                if (warn.isNotEmpty)
                  Text('সতর্কতা: ${warn.map((e) => e.name).join(', ')} চলছে', style: const TextStyle(fontSize: 12)),
                if (next != null) Text(next, style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sec(String title, String sub, {Widget? trailing}) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 12, 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                  if (sub.isNotEmpty) Text(sub, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      );

  Widget _tile(KaalSlot k, bool isToday, DateTime now, DigitStyle ds) {
    final c = _nc(k.nature);
    final on = isToday && k.contains(now);
    final past = isToday && !now.isBefore(k.b);
    final status = on ? 'চলছে' : (past ? 'শেষ' : (isToday ? 'আসছে' : ''));
    return Opacity(
      opacity: past ? 0.55 : 1,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: c.withAlpha(on ? 46 : 22),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.withAlpha(on ? 210 : 70), width: on ? 1.6 : 1),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: c.withAlpha(40), shape: BoxShape.circle),
              child: Icon(_iconOf(k.name), color: c, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(child: Text(k.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                      decoration: BoxDecoration(color: c.withAlpha(36), borderRadius: BorderRadius.circular(10)),
                      child: Text(k.label, style: TextStyle(fontSize: 11, color: c, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                  const SizedBox(height: 2),
                  Text('${_range(k, ds)}  •  ${durText(k.length.inMinutes, ds)}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  if (k.note.isNotEmpty) Text(k.note, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
            if (status.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: on ? c : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.withAlpha(on ? 255 : 90)),
                ),
                child: Text(status,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: on ? Colors.white : c)),
              ),
          ],
        ),
      ),
    );
  }

  /// দিনমানের ৮ ভাগ — কোন ভাগে রাহু, যম, গুলিক
  Widget _eightParts(List<KaalSlot> kaals, DateTime sr, DateTime ss, int wd, bool isToday, DateTime now, DigitStyle ds) {
    final len = ss.difference(sr).inSeconds;
    final tags = <int, List<(String, Color)>>{};
    void tag(int part, String t, Color c) => (tags[part] ??= []).add((t, c));
    tag(rahuPartOf(wd), 'রাহু', _nc(Nature.bad));
    tag(yamaPartOf(wd), 'যম', const Color(0xFF8E24AA));
    tag(gulikaPartOf(wd), 'গুলিক', _nc(Nature.mid));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 4,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 0.82,
        children: [
          for (var i = 1; i <= 8; i++)
            Builder(builder: (context) {
              final a = sr.add(Duration(seconds: (len * (i - 1) / 8).round()));
              final b = sr.add(Duration(seconds: (len * i / 8).round()));
              final on = isToday && !now.isBefore(a) && now.isBefore(b);
              final ts = tags[i] ?? const <(String, Color)>[];
              final c = ts.isEmpty ? Theme.of(context).colorScheme.outline : ts.first.$2;
              return Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: c.withAlpha(ts.isEmpty ? 14 : 34),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.withAlpha(on ? 230 : 70), width: on ? 2 : 1),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(digits(i, ds), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: c)),
                    const SizedBox(height: 2),
                    Text('${fmt12(a, ds)}\n${fmt12(b, ds)}',
                        textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, height: 1.25)),
                    const SizedBox(height: 3),
                    if (ts.isEmpty)
                      const Text('—', style: TextStyle(fontSize: 10.5))
                    else
                      for (final t in ts)
                        Text(t.$1, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: t.$2)),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  int rahuPartOf(int wd) => const [8, 2, 7, 5, 6, 4, 3][wd % 7];
  int yamaPartOf(int wd) => const [5, 4, 3, 2, 1, 7, 6][wd % 7];
  int gulikaPartOf(int wd) => const [7, 6, 5, 4, 3, 2, 1][wd % 7];

  Widget _cgGrid(List<KaalSlot> slots, bool isToday, DateTime now, DigitStyle ds) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: LayoutBuilder(builder: (context, box) {
        final w = (box.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < slots.length; i++)
              Builder(builder: (context) {
                final k = slots[i];
                final c = _nc(k.nature);
                final on = isToday && k.contains(now);
                return Container(
                  width: w,
                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                  decoration: BoxDecoration(
                    color: c.withAlpha(on ? 50 : 22),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.withAlpha(on ? 220 : 70), width: on ? 1.8 : 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(digits(i + 1, ds), style: TextStyle(fontSize: 11, color: c, fontWeight: FontWeight.w700)),
                        const SizedBox(width: 6),
                        Expanded(
                            child: Text(k.name,
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: c))),
                        Text(natureLabel(k.nature), style: TextStyle(fontSize: 11, color: c)),
                      ]),
                      const SizedBox(height: 3),
                      Text('${fmt12(k.a, ds)} ${ampm(k.a)} – ${fmt12(k.b, ds)} ${ampm(k.b)}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ],
                  ),
                );
              }),
          ],
        );
      }),
    );
  }

  Widget _fiveParts(List<KaalSlot> parts, bool isToday, DateTime now, DigitStyle ds) {
    const cols = [Color(0xFFF9A825), Color(0xFFEF6C00), Color(0xFFD84315), Color(0xFF6A1B9A), Color(0xFF283593)];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          for (var i = 0; i < parts.length; i++)
            Builder(builder: (context) {
              final k = parts[i];
              final c = cols[i];
              final on = isToday && k.contains(now);
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 26,
                      child: Column(children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: on ? c : Colors.transparent,
                            shape: BoxShape.circle,
                            border: Border.all(color: c, width: 2.4),
                          ),
                        ),
                        if (i < parts.length - 1) Expanded(child: Container(width: 2, color: c.withAlpha(80))),
                      ]),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${k.name}  •  ${_range(k, ds)}',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: on ? c : null)),
                            Text(k.note, style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _horaTile(String title, List<KaalSlot> slots, bool isToday, DateTime now, DigitStyle ds) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        for (var i = 0; i < slots.length; i++)
          Builder(builder: (context) {
            final k = slots[i];
            final c = _nc(k.nature);
            final on = isToday && k.contains(now);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: c.withAlpha(on ? 44 : 16),
                borderRadius: BorderRadius.circular(12),
                border: on ? Border.all(color: c, width: 1.4) : null,
              ),
              child: Row(children: [
                SizedBox(width: 22, child: Text(digits(i + 1, ds), style: const TextStyle(fontSize: 11))),
                SizedBox(width: 74, child: Text(k.name, style: TextStyle(fontWeight: FontWeight.w800, color: c))),
                Expanded(
                    child: Text('${fmt12(k.a, ds)}–${fmt12(k.b, ds)} ${ampm(k.b)}', style: const TextStyle(fontSize: 12.5))),
                Text(natureLabel(k.nature), style: TextStyle(fontSize: 11, color: c)),
              ]),
            );
          }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = appState;
    final cs = Theme.of(context).colorScheme;
    final ds = s.digitsFor(CalKind.bangla);
    final now = s.nowAtPlace();
    final isToday = date == dayOnly(DateTime.now());
    final wd = sunIdx(date);
    final p = s.prayerOn(date);
    final nsr = s.prayerOn(addDays(date, 1)).sunrise;
    final sr = p.sunrise, ss = p.maghrib;
    final hd = s.hinduDay(date);

    // বারবেলা/কালবেলা (ব্যবহারকারীর সেটিং)
    final kaals = dayKaals(sr, ss, nsr, wd);
    final bk = _bk['$wd'];
    final len = ss.difference(sr).inSeconds;
    if (bk != null) {
      KaalSlot part(String n, int idx) => KaalSlot(
            n,
            sr.add(Duration(seconds: (len * (idx - 1) / 8).round())),
            sr.add(Duration(seconds: (len * idx / 8).round())),
            Nature.bad,
            note: 'আপনার পঞ্জিকা অনুযায়ী অশুভ কাল',
          );
      if (bk[0] >= 1 && bk[0] <= 8) kaals.add(part('বারবেলা', bk[0]));
      if (bk[1] >= 1 && bk[1] <= 8) kaals.add(part('কালবেলা', bk[1]));
      kaals.sort((x, y) => x.a.compareTo(y.a));
    }
    final good = kaals.where((k) => k.nature == Nature.good || k.nature == Nature.special).toList();
    final bad = kaals.where((k) => k.nature == Nature.bad || k.nature == Nature.mid).toList();
    final cgDay = choghadiya(sr, ss, nsr, wd, night: false);
    final cgNight = choghadiya(sr, ss, nsr, wd, night: true);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            _header(cs, ds, hd, sr, ss),
            if (isToday) _banner(kaals, [...cgDay, ...cgNight], now, ds),
            _sec('শুভ ক্ষণ', 'পূজা-পাঠ ও শুভ কাজের জন্য প্রশস্ত সময়'),
            for (final k in good) _tile(k, isToday, now, ds),
            _sec('অশুভ কাল', 'এ সময়ে শুভ কাজ ও নতুন যাত্রা এড়ানোর রীতি',
                trailing: TextButton.icon(
                  onPressed: _editBk,
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: const Text('বারবেলা', style: TextStyle(fontSize: 12)),
                )),
            for (final k in bad) _tile(k, isToday, now, ds),
            _sec('দিনমানের ৮ ভাগ', 'সূর্যোদয় থেকে সূর্যাস্ত সমান আট ভাগে — রাহু, যম ও গুলিকের অবস্থান'),
            _eightParts(kaals, sr, ss, wd, isToday, now, ds),
            _sec('চৌঘড়িয়া', 'দিন ও রাতের আট আট ঘড়ি — ${weekdayNames[wd]}ের ক্রম',
                trailing: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                  segments: const [
                    ButtonSegment(value: false, label: Text('দিন')),
                    ButtonSegment(value: true, label: Text('রাত')),
                  ],
                  selected: {_cgNight},
                  onSelectionChanged: (v) => setState(() => _cgNight = v.first),
                )),
            _cgGrid(_cgNight ? cgNight : cgDay, isToday, now, ds),
            _sec('দিনের পাঁচ ভাগ', 'কোন সময়ে কোন কাজ প্রশস্ত'),
            _fiveParts(dayFiveParts(sr, ss), isToday, now, ds),
            _sec('হোরা', 'দিন-রাতের চব্বিশ গ্রহ-ঘণ্টা — প্রথম হোরা ${weekdayGraha[wd]}'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  title: const Text('হোরার তালিকা দেখুন', style: TextStyle(fontWeight: FontWeight.w700)),
                  childrenPadding: const EdgeInsets.only(bottom: 10),
                  children: [
                    _horaTile('দিনের হোরা', horas(sr, ss, nsr, wd, night: false), isToday, now, ds),
                    _horaTile('রাতের হোরা', horas(sr, ss, nsr, wd, night: true), isToday, now, ds),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
              child: Text(
                'সব সময় আপনার লোকেশনের সূর্যোদয়-সূর্যাস্ত থেকে গণনা করা আনুমানিক হিসাব। '
                'ছাপা পঞ্জিকাভেদে নিয়ম ও সময়ে সামান্য তফাত থাকতে পারে — বিশেষ কাজে নিজের পঞ্জিকা বা পুরোহিতের পরামর্শ নিন।',
                style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
