import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../services/app_state.dart';
import '../services/store.dart';
import 'day_detail.dart';
import 'event_editor.dart';

class _It {
  final String title, time;
  final Color color;
  final bool allDay;
  final int startMin, endMin;
  const _It(this.title, this.color, this.time, this.allDay, {this.startMin = 0, this.endMin = 0});
}

class _Mode {
  final String en, bn, icon;
  const _Mode(this.en, this.bn, this.icon);
}

const _modes = <_Mode>[
  _Mode('Agenda', 'এজেন্ডা', '☰'),
  _Mode('Day', 'দিন', '▥'),
  _Mode('Week', 'সপ্তাহ', '▦'),
  _Mode('Week agenda', 'সপ্তাহের এজেন্ডা', '▤'),
  _Mode('Month', 'মাস', '▩'),
  _Mode('Text month', 'টেক্সট মাস', '▨'),
  _Mode('Year', 'বছর', '▦'),
];

/// "ভিউ" ট্যাব: ওপরের আইকনে ট্যাপ করলে উপর থেকে স্লাইড করে ভিউ-তালিকা খোলে
class ViewsTab extends StatefulWidget {
  const ViewsTab({super.key});
  @override
  State<ViewsTab> createState() => _ViewsTabState();
}

class _ViewsTabState extends State<ViewsTab> {
  int mode = 4;
  bool open = false;
  DateTime date = dayOnly(DateTime.now());

  AppState get s => appState;
  DigitStyle get ds => s.digitsFor(CalKind.english);

  @override
  void initState() {
    super.initState();
    final m = store.read('viewMode', 4);
    if (m is int && m >= 0 && m < _modes.length) mode = m;
    for (final y in {date.year - 1, date.year, date.year + 1}) {
      appState.ensureHolidays(y);
    }
  }

  List<_It> _items(DateTime d) {
    final i = s.info(d);
    final out = <_It>[];
    for (final h in i.holidays) {
      out.add(_It(h.name, Color(s.colors[h.type] ?? 0xFFE53935), '', true));
    }
    final sh = i.shift;
    if (sh != null && s.showRoster) {
      out.add(_It(sh.name, Color(sh.colorValue),
          sh.isOff ? '' : '${fmtMin(sh.startMin, ds)}–${fmtMin(sh.endMin, ds)}', true));
    }
    for (final e in i.events) {
      out.add(_It(e.title, Color(e.color), e.allDay ? '' : '${fmtMin(e.startMin, ds)}–${fmtMin(e.endMin, ds)}',
          e.allDay,
          startMin: e.startMin, endMin: e.endMin));
    }
    return out;
  }

  void _shift(int dir) {
    setState(() {
      switch (mode) {
        case 0:
        case 1:
          date = addDays(date, dir);
          break;
        case 2:
        case 3:
          date = addDays(date, 7 * dir);
          break;
        case 4:
        case 5:
          date = DateTime.utc(date.year, date.month + dir, 1);
          break;
        default:
          date = DateTime.utc(date.year + dir, date.month, 1);
      }
    });
    for (final y in {date.year, date.year + 1}) {
      appState.ensureHolidays(y);
    }
  }

  String get _title {
    final m = uiMonth(date.month);
    switch (mode) {
      case 6:
        return digits(date.year, ds);
      case 4:
      case 5:
        return '$m ${digits(date.year, ds)}';
      default:
        return '${digits(date.day, ds)} $m ${digits(date.year, ds)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return Scaffold(
          floatingActionButton: FloatingActionButton(
            heroTag: 'fab_views',
            onPressed: () => openEventEditor(context, date: date),
            child: const Icon(Icons.add),
          ),
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Container(
                  color: cs.primary,
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'ভিউ বদলান',
                        color: cs.onPrimary,
                        icon: AnimatedRotation(
                          turns: open ? 0.25 : 0,
                          duration: const Duration(milliseconds: 250),
                          child: const Icon(Icons.menu),
                        ),
                        onPressed: () => setState(() => open = !open),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_title,
                                style: TextStyle(color: cs.onPrimary, fontSize: 20, fontWeight: FontWeight.bold)),
                            Text('${_modes[mode].en} • ${_modes[mode].bn}',
                                style: TextStyle(color: cs.onPrimary.withAlpha(215), fontSize: 12)),
                          ],
                        ),
                      ),
                      IconButton(color: cs.onPrimary, icon: const Icon(Icons.chevron_left), onPressed: () => _shift(-1)),
                      IconButton(
                        color: cs.onPrimary,
                        icon: const Icon(Icons.today),
                        onPressed: () => setState(() => date = dayOnly(DateTime.now())),
                      ),
                      IconButton(color: cs.onPrimary, icon: const Icon(Icons.chevron_right), onPressed: () => _shift(1)),
                    ],
                  ),
                ),
                // উপর থেকে স্লাইড করে খোলা মেনু
                AnimatedSize(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: open
                      ? Container(
                          width: double.infinity,
                          color: cs.surface,
                          child: Column(
                            children: [
                              for (var i = 0; i < _modes.length; i++)
                                ListTile(
                                  dense: true,
                                  leading: Text(_modes[i].icon, style: TextStyle(fontSize: 22, color: cs.primary)),
                                  title: Text('${_modes[i].en}  •  ${_modes[i].bn}',
                                      style: TextStyle(
                                          fontWeight: i == mode ? FontWeight.w800 : FontWeight.w500,
                                          color: i == mode ? cs.primary : null)),
                                  trailing: i == mode ? Icon(Icons.check, color: cs.primary) : null,
                                  onTap: () {
                                    setState(() {
                                      mode = i;
                                      open = false;
                                    });
                                    store.write('viewMode', i);
                                  },
                                ),
                              const Divider(height: 1),
                            ],
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                Expanded(
                  child: GestureDetector(
                    onHorizontalDragEnd: (d) {
                      final v = d.primaryVelocity ?? 0;
                      if (v < -300) _shift(1);
                      if (v > 300) _shift(-1);
                    },
                    child: _body(context, cs),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context, ColorScheme cs) {
    switch (mode) {
      case 0:
        return _agenda(context, cs, 45);
      case 1:
        return _day(context, cs);
      case 2:
        return _week(context, cs);
      case 3:
        return _weekAgenda(context, cs);
      case 4:
        return _month(context, cs, text: false);
      case 5:
        return _month(context, cs, text: true);
      default:
        return _year(context, cs);
    }
  }

  Widget _dayHeaderRow(BuildContext context, DateTime d, ColorScheme cs) {
    final off = s.weekend.contains(sunIdx(d));
    return InkWell(
      onTap: () => showDaySheet(context, d),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
        child: Row(
          children: [
            Text(digits(d.day, ds),
                style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w300, color: off ? Color(s.colors['weekend']!) : cs.onSurface)),
            const SizedBox(width: 10),
            Text('${uiWd(sunIdx(d))} • ${uiMonth(d.month)}',
                style: TextStyle(color: off ? Color(s.colors['weekend']!) : cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }

  Widget _card(_It it, ColorScheme cs) => Container(
        margin: const EdgeInsets.fromLTRB(16, 3, 16, 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border(left: BorderSide(color: it.color, width: 5)),
          boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 3, offset: Offset(0, 1))],
        ),
        child: Row(
          children: [
            Expanded(child: Text(it.title, style: const TextStyle(fontWeight: FontWeight.w700))),
            if (it.time.isNotEmpty) Text(it.time, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ],
        ),
      );

  // ---------- এজেন্ডা ----------
  Widget _agenda(BuildContext context, ColorScheme cs, int days) {
    final rows = <Widget>[];
    for (var k = 0; k < days; k++) {
      final d = addDays(date, k);
      final its = _items(d);
      if (its.isEmpty) continue;
      rows.add(_dayHeaderRow(context, d, cs));
      for (final it in its) {
        rows.add(_card(it, cs));
      }
    }
    if (rows.isEmpty) {
      return const Center(child: Text('এই সময়ে কোনো ইভেন্ট, ছুটি বা ডিউটি নেই'));
    }
    return ListView(padding: const EdgeInsets.only(bottom: 90), children: rows);
  }

  // ---------- সপ্তাহের এজেন্ডা ----------
  DateTime get _weekStart {
    final lead = (sunIdx(date) - s.weekStart + 7) % 7;
    return addDays(date, -lead);
  }

  Widget _weekAgenda(BuildContext context, ColorScheme cs) {
    final st = _weekStart;
    final rows = <Widget>[];
    for (var k = 0; k < 7; k++) {
      final d = addDays(st, k);
      rows.add(_dayHeaderRow(context, d, cs));
      final its = _items(d);
      if (its.isEmpty) {
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 16, 4),
          child: Text('—', style: TextStyle(color: cs.outline)),
        ));
      }
      for (final it in its) {
        rows.add(_card(it, cs));
      }
    }
    return ListView(padding: const EdgeInsets.only(bottom: 90), children: rows);
  }

  // ---------- সপ্তাহ (২ কলাম) ----------
  // প্রতিটি ঘর লেখা অনুযায়ী লম্বা হয় — ইভেন্টের নাম ও সময় পুরোটা (একাধিক লাইনে) দেখা যায়, কাটা পড়ে না।
  Widget _weekCell(BuildContext context, ColorScheme cs, DateTime d) {
    final its = _items(d);
    final off = s.weekend.contains(sunIdx(d));
    final isToday = d == dayOnly(DateTime.now());
    return InkWell(
      onTap: () => showDaySheet(context, d),
      child: Container(
        constraints: const BoxConstraints(minHeight: 130),
        decoration: BoxDecoration(
          color: isToday ? cs.primaryContainer.withAlpha(110) : null,
          border: Border.all(color: cs.outlineVariant, width: 0.5),
        ),
        padding: const EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${uiWd(sunIdx(d))} ${digits(d.day, ds)}',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: off ? Color(s.colors['weekend']!) : cs.onSurface)),
            const SizedBox(height: 4),
            for (final it in its)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 3),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(color: it.color, borderRadius: BorderRadius.circular(3)),
                child: Text(
                    it.time.isEmpty || it.title.contains(it.time) ? it.title : '${it.title}\n${it.time}',
                    softWrap: true,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _week(BuildContext context, ColorScheme cs) {
    final st = _weekStart;
    return ListView(
      padding: const EdgeInsets.only(bottom: 90),
      children: [
        for (var r = 0; r < 4; r++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < 2; c++)
                  Expanded(
                    child: (r * 2 + c) < 7
                        ? _weekCell(context, cs, addDays(st, r * 2 + c))
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  // ---------- দিন (ঘণ্টা অনুযায়ী) ----------
  Widget _day(BuildContext context, ColorScheme cs) {
    final its = _items(date);
    final allDay = its.where((e) => e.allDay).toList();
    final timed = its.where((e) => !e.allDay).toList();
    const hh = 56.0;
    return ListView(
      padding: const EdgeInsets.only(bottom: 90),
      children: [
        _dayHeaderRow(context, date, cs),
        for (final it in allDay) _card(it, cs),
        const SizedBox(height: 8),
        SizedBox(
          height: hh * 24,
          child: Stack(
            children: [
              for (var h = 0; h < 24; h++)
                Positioned(
                  top: h * hh,
                  left: 0,
                  right: 0,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 56,
                        child: Center(
                          child: Text(fmtMin(h * 60, ds), style: TextStyle(fontSize: 11, color: cs.outline)),
                        ),
                      ),
                      Expanded(child: Divider(height: 1, color: cs.outlineVariant)),
                    ],
                  ),
                ),
              for (final e in timed)
                Positioned(
                  top: e.startMin / 60 * hh + 1,
                  left: 60,
                  right: 12,
                  height: math.max(26.0, ((e.endMin <= e.startMin ? 24 * 60 : e.endMin) - e.startMin) / 60 * hh - 2),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: e.color, borderRadius: BorderRadius.circular(8)),
                    child: Text('${e.title}  ${e.time}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- মাস / টেক্সট মাস ----------
  Widget _month(BuildContext context, ColorScheme cs, {required bool text}) {
    final first = DateTime.utc(date.year, date.month, 1);
    final n = DateTime.utc(date.year, date.month + 1, 0).day;
    final lead = (sunIdx(first) - s.weekStart + 7) % 7;
    final total = ((lead + n) / 7).ceil() * 7;
    final today = dayOnly(DateTime.now());
    Widget cell(int i) {
      final dn = i - lead + 1;
      if (dn < 1 || dn > n) return const SizedBox();
      final d = DateTime.utc(date.year, date.month, dn);
      final its = _items(d);
      final off = s.weekend.contains(sunIdx(d));
      final numColor = off ? Color(s.colors['weekend']!) : cs.onSurface;
      return InkWell(
        onTap: () => showDaySheet(context, d),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: cs.outlineVariant, width: 0.4),
            color: d == today ? cs.primaryContainer.withAlpha(120) : null,
          ),
          padding: const EdgeInsets.all(2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(digits(dn, ds),
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: numColor)),
              for (final it in its.take(3))
                text
                    ? Text(it.title,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: TextStyle(fontSize: 9, color: it.color, fontWeight: FontWeight.w700))
                    : Container(
                        margin: const EdgeInsets.only(top: 1.5),
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(color: it.color, borderRadius: BorderRadius.circular(2)),
                        child: Text(it.title,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 90),
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Center(
                    child: Text(wdShort(CalKind.english, (s.weekStart + i) % 7),
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: s.weekend.contains((s.weekStart + i) % 7)
                                ? Color(s.colors['weekend']!)
                                : cs.primary)),
                  ),
                ),
              ),
          ],
        ),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.62,
          children: [for (var i = 0; i < total; i++) cell(i)],
        ),
      ],
    );
  }

  // ---------- বছর ----------
  Widget _year(BuildContext context, ColorScheme cs) {
    final today = dayOnly(DateTime.now());
    Widget mini(int m) {
      final first = DateTime.utc(date.year, m, 1);
      final n = DateTime.utc(date.year, m + 1, 0).day;
      final lead = (sunIdx(first) - s.weekStart + 7) % 7;
      final rows = <TableRow>[];
      var day = 1 - lead;
      while (day <= n) {
        final base = day;
        rows.add(TableRow(children: [
          for (var c = 0; c < 7; c++)
            Builder(builder: (_) {
              final dn = base + c;
              if (dn < 1 || dn > n) return const SizedBox(height: 15);
              final d = DateTime.utc(date.year, m, dn);
              final has = _items(d).isNotEmpty;
              final off = s.weekend.contains(sunIdx(d));
              return Container(
                height: 15,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: d == today ? cs.primary : (has ? cs.primaryContainer : null),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(digits(dn, ds),
                    style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600,
                        color: d == today
                            ? cs.onPrimary
                            : (off ? Color(s.colors['weekend']!) : cs.onSurface))),
              );
            }),
        ]));
        day += 7;
      }
      return InkWell(
        onTap: () => setState(() {
          date = DateTime.utc(date.year, m, 1);
          mode = 4;
        }),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Column(
            children: [
              Text(uiMonth(m), style: TextStyle(fontWeight: FontWeight.w700, color: cs.primary, fontSize: 13)),
              const SizedBox(height: 3),
              Table(children: rows),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 90, top: 6),
      children: [
        for (var r = 0; r < 4; r++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (var c = 0; c < 3; c++) Expanded(child: mini(r * 3 + c + 1))],
          ),
      ],
    );
  }
}
