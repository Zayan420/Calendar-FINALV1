// ব্রত-পার্বণ ট্যাব (হিন্দু পঞ্জিকা): আজকের পঞ্জিকা, আসন্ন ব্রত-পার্বণ, মাসের তালিকা ও "কখন কী পালন" গাইড।
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/hindu.dart';
import '../core/names.dart';
import '../services/app_state.dart';

Color _kindColor(String kind) => switch (kind) {
      'festival' => const Color(0xFFEF6C00),
      'observe' => const Color(0xFF5E35B1),
      _ => const Color(0xFF00897B),
    };

String _kindLabel(String kind) => switch (kind) {
      'festival' => 'পার্বণ',
      'observe' => 'পালনীয়',
      _ => 'ব্রত',
    };

class ParbonTab extends StatefulWidget {
  const ParbonTab({super.key});
  @override
  State<ParbonTab> createState() => _ParbonTabState();
}

class _ParbonTabState extends State<ParbonTab> {
  int _view = 0;
  late DateTime _month = DateTime.utc(DateTime.now().year, DateTime.now().month, 1);

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withAlpha(40), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
      );

  Widget _header(ColorScheme cs, DigitStyle ds, DateTime today, HinduDay hd) {
    final c1 = cs.primary, c2 = Color.lerp(cs.primary, cs.tertiary, 0.65) ?? cs.tertiary;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c1, c2]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: c1.withAlpha(70), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🪷 ব্রত-পার্বণ', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('${uiWd(sunIdx(today))}, ${digits(today.day, ds)} ${uiMonth(today.month)} ${digits(today.year, ds)}',
              style: TextStyle(color: Colors.white.withAlpha(230), fontSize: 14)),
          const SizedBox(height: 10),
          Text(hd.summary, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _pill('চন্দ্র রাশি: ${rashiNames[hd.moonRashi]}'),
            _pill('সূর্য রাশি: ${rashiNames[hd.sunRashi]}'),
            _pill(hd.uttarayana ? 'উত্তরায়ণ' : 'দক্ষিণায়ন'),
            _pill('বিক্রম সংবৎ ${digits(hd.samvat.vikram, ds)}'),
            _pill('শকাব্দ ${digits(hd.samvat.shaka, ds)}'),
            _pill('কলিযুগাব্দ ${digits(hd.samvat.kali, ds)}'),
          ]),
        ],
      ),
    );
  }

  Widget _sec(String title, [String sub = '']) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
            if (sub.isNotEmpty) Text(sub, style: const TextStyle(fontSize: 12)),
          ],
        ),
      );

  Widget _row(DateTime d, HinduObs o, DateTime today, DigitStyle ds, {bool showDate = true}) {
    final c = _kindColor(o.kind);
    final diff = d.difference(today).inDays;
    final when = diff == 0 ? 'আজ' : (diff == 1 ? 'কাল' : '${digits(diff, ds)} দিন পরে');
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withAlpha(diff == 0 ? 40 : 20),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.withAlpha(diff == 0 ? 200 : 70), width: diff == 0 ? 1.5 : 1),
      ),
      child: Row(
        children: [
          if (showDate)
            Container(
              width: 46,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(12)),
              child: Column(children: [
                Text(digits(d.day, ds),
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, height: 1.1)),
                Text(uiMonth(d.month), style: const TextStyle(color: Colors.white, fontSize: 10)),
              ]),
            )
          else
            Text(o.emoji, style: const TextStyle(fontSize: 26)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${showDate ? '${o.emoji} ' : ''}${o.title}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                if (o.note.isNotEmpty) Text(o.note, style: const TextStyle(fontSize: 12)),
                Text('${uiWd(sunIdx(d))} • ${_kindLabel(o.kind)}', style: TextStyle(fontSize: 11.5, color: c, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          if (showDate)
            Text(when, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c)),
        ],
      ),
    );
  }

  Widget _todayCard(DateTime today, HinduDay hd, DigitStyle ds) {
    final wd = sunIdx(today);
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('আজকের বার — ${weekdayNames[wd]}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 2),
            Text('গ্রহ: ${weekdayGraha[wd]} • দেবতা: ${weekdayDeva[wd]}', style: const TextStyle(fontSize: 13)),
            Text(weekdayVrata[wd], style: const TextStyle(fontSize: 12.5)),
            const Divider(height: 20),
            if (hd.items.isEmpty)
              const Text('আজ কোনো বিশেষ তিথি-ব্রত বা পার্বণ নেই।', style: TextStyle(fontSize: 13))
            else
              for (final o in hd.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(o.emoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(o.title, style: TextStyle(fontWeight: FontWeight.w800, color: _kindColor(o.kind))),
                        if (o.note.isNotEmpty) Text(o.note, style: const TextStyle(fontSize: 12)),
                      ]),
                    ),
                  ]),
                ),
          ],
        ),
      ),
    );
  }

  Widget _upcoming(DateTime today, DigitStyle ds) {
    final s = appState;
    final rows = <Widget>[];
    var count = 0;
    for (var i = 1; i <= 75 && count < 24; i++) {
      final d = addDays(today, i);
      for (final o in s.hinduDay(d).items) {
        rows.add(_row(d, o, today, ds));
        count++;
      }
    }
    return Column(children: [
      _sec('আসন্ন ব্রত-পার্বণ', 'আগামী ৭৫ দিনের তিথি-ব্রত ও পার্বণ'),
      ...rows,
    ]);
  }

  Widget _monthView(DateTime today, DigitStyle ds) {
    final s = appState;
    final days = DateTime.utc(_month.year, _month.month + 1, 0).day;
    final rows = <Widget>[];
    for (var i = 1; i <= days; i++) {
      final d = DateTime.utc(_month.year, _month.month, i);
      for (final o in s.hinduDay(d).items) {
        rows.add(_row(d, o, today, ds));
      }
    }
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(children: [
          IconButton(
              onPressed: () => setState(() => _month = DateTime.utc(_month.year, _month.month - 1, 1)),
              icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(
            child: Text('${uiMonth(_month.month)} ${digits(_month.year, ds)}',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ),
          IconButton(
              onPressed: () => setState(() => _month = DateTime.utc(_month.year, _month.month + 1, 1)),
              icon: const Icon(Icons.chevron_right_rounded)),
        ]),
      ),
      if (rows.isEmpty)
        const Padding(padding: EdgeInsets.all(24), child: Text('এই মাসে কিছু পাওয়া যায়নি।'))
      else
        ...rows,
    ]);
  }

  Widget _tileGroup(String title, IconData icon, List<Widget> children) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            leading: Icon(icon),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      );

  Widget _line(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 104, child: Text(a, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13))),
          Expanded(child: Text(b, style: const TextStyle(fontSize: 13))),
        ]),
      );

  Widget _guide() {
    return Column(children: [
      _sec('কখন কী পালন', 'দিন, সপ্তাহ, মাস ও বছরের নিয়ম একনজরে'),
      _tileGroup('দৈনিক নিত্যকর্ম', Icons.wb_sunny_outlined, [
        _line('ব্রাহ্মমুহূর্ত', 'ঘুম থেকে উঠে ইষ্টনাম-জপ, ধ্যান ও প্রার্থনা'),
        _line('প্রাতঃকাল', 'স্নান, সূর্যকে জলদান (অর্ঘ্য), প্রাতঃসন্ধ্যা ও নিত্যপূজা'),
        _line('মধ্যাহ্ন', 'ইষ্টদেবতাকে ভোগ নিবেদন, প্রসাদ গ্রহণ ও মধ্যাহ্ন-সন্ধ্যা'),
        _line('গোধূলি', 'তুলসীতলা ও ঘরে প্রদীপ জ্বালানো, শঙ্খধ্বনি'),
        _line('সন্ধ্যা', 'সায়ংসন্ধ্যা, আরতি, নামকীর্তন ও পাঠ'),
        _line('রাত', 'শয়নের আগে ইষ্টস্মরণ ও ক্ষমাপ্রার্থনা'),
      ]),
      _tileGroup('সাপ্তাহিক বারব্রত', Icons.calendar_view_week_rounded, [
        for (var i = 0; i < 7; i++) _line(weekdayNames[i], '${weekdayGraha[i]} • ${weekdayDeva[i]}\n${weekdayVrata[i]}'),
      ]),
      _tileGroup('মাসিক তিথি-ব্রত', Icons.brightness_3_rounded, [
        _line('একাদশী', 'প্রতি পক্ষের ১১তম তিথি (মাসে ২টি) — বিষ্ণুর উদ্দেশে উপবাস'),
        _line('প্রদোষ', 'ত্রয়োদশীর সন্ধ্যায় (মাসে ২টি) — শিবপূজা; সোম/শনিবারে বিশেষ ফলদায়ক'),
        _line('সংকষ্টী', 'কৃষ্ণা চতুর্থী — গণেশের ব্রত, চন্দ্রোদয়ে অর্ঘ্য'),
        _line('বিনায়ক', 'শুক্লা চতুর্থী — গণেশপূজা'),
        _line('পূর্ণিমা', 'সত্যনারায়ণ পূজা, গঙ্গাস্নান, দান ও চন্দ্রপূজা'),
        _line('অমাবস্যা', 'পিতৃতর্পণ ও দান; কালীসাধনার প্রশস্ত রাত'),
        _line('শিবরাত্রি', 'প্রতি কৃষ্ণা চতুর্দশীর রাতে শিবপূজা (ফাল্গুনেরটি মহাশিবরাত্রি)'),
        _line('সংক্রান্তি', 'সূর্য নতুন রাশিতে ঢোকার দিন — স্নান, দান ও সূর্যপূজা'),
      ]),
      _tileGroup('বারো মাসের পার্বণ', Icons.celebration_rounded, [
        for (var m = 0; m < 12; m++) ...[
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 2),
            child: Text('${hinduMonthNames[m]} মাস', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
          ),
          for (final f in festivalsOfMonth(m)) _line(f.$1, f.$2),
        ],
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Text('মকর সংক্রান্তি (পৌষ পার্বণ) ও কন্যা সংক্রান্তি (বিশ্বকর্মা পূজা) সৌর-তারিখে পালিত হয়।',
              style: TextStyle(fontSize: 12)),
        ),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = appState;
    final cs = Theme.of(context).colorScheme;
    final ds = s.digitsFor(CalKind.bangla);
    final today = dayOnly(DateTime.now());
    final hd = s.hinduDay(today);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            _header(cs, ds, today, hd),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 0, label: Text('আজ ও আসন্ন')),
                  ButtonSegment(value: 1, label: Text('মাস')),
                  ButtonSegment(value: 2, label: Text('নিয়ম')),
                ],
                selected: {_view},
                onSelectionChanged: (v) => setState(() => _view = v.first),
              ),
            ),
            if (_view == 0) ...[
              _sec('আজকের পঞ্জিকা'),
              _todayCard(today, hd, ds),
              _upcoming(today, ds),
            ] else if (_view == 1)
              _monthView(today, ds)
            else
              _guide(),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
              child: Text(
                'তিথি, মাস ও পার্বণ আপনার লোকেশনের সূর্যোদয়-সূর্যাস্ত ধরে অফলাইনে গণনা করা আনুমানিক হিসাব। '
                'ছাপা পঞ্জিকাভেদে কোনো কোনো পার্বণ ১ দিন আগে-পরে হতে পারে — পালনের আগে নিজের পঞ্জিকা মিলিয়ে নিন।',
                style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
