import 'package:flutter/material.dart';
import '../core/edition.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../core/moon.dart';
import '../services/app_state.dart';
import 'day_detail.dart';
import 'event_editor.dart';
import 'moon_icon.dart';
import 'fx.dart';

/// মাসিক ক্যালেন্ডার (বাংলা / ইংরেজি / আরবি)। বড় সংখ্যা, ছোট করে অন্য দুই তারিখ,
/// ছুটি/বিশেষ দিনের নাম, পূর্ণিমা-অমাবস্যা-একাদশীতে চাঁদের আইকন।
class MonthView extends StatefulWidget {
  final CalKind kind;
  final bool standalone;
  final DateTime? initial; // শুরুতে যে তারিখের মাস দেখাবে (না দিলে আজ)
  const MonthView({super.key, required this.kind, this.standalone = false, this.initial});
  @override
  State<MonthView> createState() => _MonthViewState();
}

class _MonthViewState extends State<MonthView> {
  late DateTime anchor = dayOnly(widget.initial ?? DateTime.now());
  late DateTime selected = anchor;
  bool specialMode = false;

  AppState get s => appState;
  DigitStyle get ds => s.digitsFor(widget.kind);
  CalKind get kind => widget.kind;

  ({DateTime start, DateTime end}) get range =>
      monthRange(kind, anchor, s.banglaAdj, s.hijriAdj);

  @override
  void initState() {
    super.initState();
    _ensureYears();
  }

  void _ensureYears() {
    final r = range;
    for (final y in {r.start.year, r.end.year}) {
      appState.ensureHolidays(y);
    }
  }

  void _shift(int dir) {
    final r = range;
    setState(() {
      anchor = dir > 0 ? addDays(r.end, 1) : addDays(r.start, -1);
      selected = anchor;
    });
    _ensureYears();
  }

  void _today() {
    setState(() {
      anchor = dayOnly(DateTime.now());
      selected = anchor;
    });
    _ensureYears();
  }

  /// ছোট করে দেখানোর অন্য ক্যালেন্ডার — হিজরি শুধু ইসলামিক/সব-ধর্ম সংস্করণে
  CalKind? _alt(int n) {
    final others = CalKind.values.where((k) => k != kind && (k != CalKind.hijri || showIslamFeatures)).toList();
    return n < others.length ? others[n] : null;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final r = range;
        final cur = ymdIn(kind, anchor, s.banglaAdj, s.hijriAdj);
        final cs = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: widget.standalone
              ? AppBar(title: Text(calTitle(kind)))
              : null,
          floatingActionButton: FloatingActionButton(
            heroTag: 'fab_${kind.name}_${widget.standalone}',
            onPressed: () => openEventEditor(context, date: selected),
            child: const Icon(Icons.add),
          ),
          body: SafeArea(
            bottom: false,
            child: GestureDetector(
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -300) _shift(1);
                if (v > 300) _shift(-1);
              },
              child: ListView(
                padding: const EdgeInsets.only(bottom: 90),
                children: [
                  _header(context, cur, r, cs),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: Row(
                      children: [
                        IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _shift(-1)),
                        Expanded(
                          child: SegmentedButton<bool>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(value: false, label: Text('সম্পূর্ণ মাস')),
                              ButtonSegment(value: true, label: Text('বিশেষ দিন সমূহ')),
                            ],
                            selected: {specialMode},
                            onSelectionChanged: (v) => setState(() => specialMode = v.first),
                          ),
                        ),
                        IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _shift(1)),
                      ],
                    ),
                  ),
                  if (specialMode) _specialList(r) else ...[_weekHeader(), _grid(r)],
                  DayDetailCard(date: selected),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// তিন লাইনের হেডার: প্রথমে এই ক্যালেন্ডার, তারপর বাকি দুটি (প্রতিটি নিজের ভাষা ও সংখ্যায়) + ক্যালেন্ডারভেদে ইফেক্ট
  Widget _header(BuildContext context, YMD cur, ({DateTime start, DateTime end}) r, ColorScheme cs) {
    final fxOn = s.fxEnabled(kind);
    final order = (kind == CalKind.english
            ? [CalKind.english, CalKind.bangla, CalKind.hijri]
            : (kind == CalKind.bangla
                ? [CalKind.bangla, CalKind.english, CalKind.hijri]
                : [CalKind.hijri, CalKind.bangla, CalKind.english]))
        .where((k) => k != CalKind.hijri || showIslamFeatures)
        .toList();
    final fg = fxOn ? Colors.white : cs.primary;
    final fg2 = fxOn ? Colors.white.withAlpha(225) : cs.secondary;
    final shadow = fxOn ? const [Shadow(color: Color(0x88000000), blurRadius: 6)] : null;
    final spec = fxOn ? fxFor(kind, selected) : null;

    final lines = <Widget>[
      Text('${monthName(kind, cur.m)} ${digits(cur.y, ds)}',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: fg, shadows: shadow)),
      for (var n = 1; n < order.length; n++)
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            rangeLabel(order[n], r.start, r.end, s.banglaAdj, s.hijriAdj, s.digitsFor(order[n])),
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: fg2, shadows: shadow),
          ),
        ),
      if (spec?.label != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('✨ ${spec!.label}',
              style: TextStyle(fontSize: 13, color: fg2, fontWeight: FontWeight.w700, shadows: shadow)),
        ),
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      decoration: BoxDecoration(
        color: fxOn ? null : cs.primaryContainer.withAlpha(120),
        borderRadius: BorderRadius.circular(22),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (spec != null) Positioned.fill(child: FxScene(spec: spec)),
          if (spec != null)
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0x66000000), Color(0x11000000)],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: lines)),
                IconButton(
                  tooltip: specialMode ? 'ক্যালেন্ডার' : 'বিশেষ দিন তালিকা',
                  color: fg,
                  icon: Icon(specialMode ? Icons.grid_view : Icons.view_list),
                  onPressed: () => setState(() => specialMode = !specialMode),
                ),
                IconButton(tooltip: 'আজ', color: fg, icon: const Icon(Icons.today), onPressed: _today),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// সপ্তাহের দিনের হেডার। আরবি ক্যালেন্ডারে (সেটিংসে চালু থাকলে) আরবি-নামে দিন — শুধু একটি ভাষায়:
  /// আরবি ক্যালেন্ডারের ভাষা আরবি হলে আরবি লেখা, বাংলা হলে বাংলা, English হলে English (মিশিয়ে নয়)।
  Widget _dayHead(int wd, ColorScheme cs, double size, double small) {
    final color = s.weekend.contains(wd) ? Color(s.colors['weekend']!) : cs.primary;
    if (kind == CalKind.hijri && s.hijriArabicDays) {
      final l = partLangResolver(kind, 2);
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          arabicDayText(wd, l),
          maxLines: 1,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: l == Lang.ar ? size : size - 2, color: color),
        ),
      );
    }
    return Text(wdShort(kind, wd), style: TextStyle(fontWeight: FontWeight.w700, fontSize: size, color: color));
  }

  Widget _weekHeader() {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withAlpha(120),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Center(
                child: _dayHead((s.weekStart + i) % 7, cs, 13, 9),
              ),
            ),
        ],
      ),
    );
  }

  Widget _grid(({DateTime start, DateTime end}) r) {
    final lead = (sunIdx(r.start) - s.weekStart + 7) % 7;
    final n = r.end.difference(r.start).inDays + 1;
    final total = ((lead + n) / 7).ceil() * 7;
    final cells = <Widget>[];
    for (var i = 0; i < total; i++) {
      final d = addDays(r.start, i - lead);
      final inMonth = i >= lead && i < lead + n;
      cells.add(_cell(d, inMonth));
    }
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 0.66,
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      mainAxisSpacing: 2,
      crossAxisSpacing: 2,
      children: cells,
    );
  }

  /// ক্যালেন্ডারের ধরন → লেখার-রঙের চাবি (সেটিংসে পছন্দমতো রঙ)
  static String _ckey(CalKind k) => switch (k) {
        CalKind.english => 'dateEn',
        CalKind.bangla => 'dateBn',
        CalKind.hijri => 'dateAr',
      };

  Widget _small(CalKind? k, DateTime d, Color color, {bool inMonth = true}) {
    if (k == null) return const SizedBox.shrink();
    final x = ymdIn(k, d, s.banglaAdj, s.hijriAdj);
    final o = s.tc(_ckey(k));
    final c = o == null ? color : (inMonth ? o : o.withAlpha(110));
    return Text(digits(x.d, s.digitsFor(k)), style: TextStyle(fontSize: 9.5, color: c));
  }

  Widget _cell(DateTime d, bool inMonth) {
    final cs = Theme.of(context).colorScheme;
    final i = s.info(d);
    final isToday = d == dayOnly(DateTime.now());
    final isSel = d == selected;
    final p = ymdIn(kind, d, s.banglaAdj, s.hijriAdj);
    final offHoliday = i.holidays.where((h) => h.off).toList();
    final off = i.weekend || offHoliday.isNotEmpty;
    final lunar = (inMonth && showTithiFeatures) ? s.lunarMark(d) : null;
    final hd = (inMonth && showTithiFeatures) ? s.hinduDay(d) : null;

    Color numColor = s.tc(_ckey(kind)) ?? cs.onSurface;
    if (off) {
      numColor = offHoliday.isNotEmpty
          ? Color(s.colorOfType(offHoliday.first.type))
          : Color(s.colors['weekend']!);
    }
    if (!inMonth) numColor = cs.outline.withAlpha(110);

    String? label;
    if (inMonth) {
      if (i.holidays.isNotEmpty) {
        label = i.holidays.first.name;
      } else if (hd != null && hd.items.isNotEmpty) {
        label = hd.items.first.shortLabel;
      } else if (lunar != null) {
        label = lunar;
      } else if (hd != null && isSingleFaithEdition) {
        label = tithiName(hd.tithi); // হিন্দু সংস্করণে প্রতিটি ঘরে তিথির নাম
      }
    }

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        setState(() {
          selected = d;
          if (!inMonth) anchor = d;
        });
        showDaySheet(context, d);
      },
      child: Container(
        decoration: BoxDecoration(
          color: isSel
              ? cs.primaryContainer
              : (isToday ? Colors.amber.withAlpha(55) : (off && inMonth ? cs.surfaceContainerHighest.withAlpha(90) : null)),
          border: isToday ? Border.all(color: Colors.amber.shade700, width: 1.6) : null,
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _small(_alt(0), d, inMonth ? cs.secondary : cs.outline.withAlpha(110), inMonth: inMonth),
                if (lunar != null)
                  MoonIcon(elong: s.elongOn(d), size: 12)
                else
                  _small(_alt(1), d, inMonth ? cs.tertiary : cs.outline.withAlpha(110), inMonth: inMonth),
              ],
            ),
            Expanded(
              child: Center(
                child: Text(
                  digits(p.d, ds),
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: numColor),
                ),
              ),
            ),
            SizedBox(
              height: 22,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (label != null)
                    Text(label,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 8.5, height: 1.1, color: cs.primary)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final e in i.events.take(3))
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
                          decoration: BoxDecoration(color: Color(e.color), shape: BoxShape.circle),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _specialList(({DateTime start, DateTime end}) r) {
    final cs = Theme.of(context).colorScheme;
    final rows = <Widget>[];
    final n = r.end.difference(r.start).inDays + 1;
    for (var k = 0; k < n; k++) {
      final d = addDays(r.start, k);
      final i = s.info(d);
      final lunar = showTithiFeatures ? s.lunarMark(d) : null;
      final hd = showTithiFeatures ? s.hinduDay(d) : null;
      final titles = <String>[
        ...i.holidays.map((h) => h.name),
        if (hd != null) ...hd.others.map((o) => o.title),
        ...i.events.map((e) => e.title),
      ];
      if (titles.isEmpty) continue;
      final p = ymdIn(kind, d, s.banglaAdj, s.hijriAdj);
      rows.add(ListTile(
        onTap: () {
          setState(() => selected = d);
          showDaySheet(context, d);
        },
        leading: CircleAvatar(
          backgroundColor: i.holidays.any((h) => h.off) ? Color(s.colorOfType(i.holidays.first.type)) : cs.primaryContainer,
          child: Text(digits(p.d, ds),
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: i.holidays.any((h) => h.off) ? Colors.white : cs.onPrimaryContainer)),
        ),
        title: Text(titles.join(' • ')),
        subtitle: Text('${uiWd(sunIdx(d))}, ${digits(d.day, ds)} ${uiMonth(d.month)}'),
        trailing: lunar != null ? MoonIcon(elong: s.elongOn(d), size: 22) : null,
      ));
    }
    if (rows.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: Text('এই মাসে কোনো বিশেষ দিন নেই')),
      );
    }
    return Column(children: rows);
  }
}
