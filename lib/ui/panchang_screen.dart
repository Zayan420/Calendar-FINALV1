import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../core/panchang.dart';
import '../core/edition.dart';
import '../core/hindu.dart';
import '../core/moon.dart';
import '../services/app_state.dart';
import 'info_card.dart';
import 'settings_screen.dart';
import 'sky_effects.dart';
import 'widgets.dart';

String periodBn(int h) {
  if (h >= 4 && h < 12) return 'সকাল';
  if (h >= 12 && h < 16) return 'দুপুর';
  if (h >= 16 && h < 18) return 'বিকাল';
  if (h >= 18 && h < 20) return 'সন্ধ্যা';
  return 'রাত';
}

/// UTC মুহূর্তকে স্থানীয় ঘড়ির লেখায়: "২৬ অক্টোবর ২০২৬ রাত ১১:২২ PM"
String wallText(DateTime utc, {bool withYear = true}) {
  final s = appState;
  final ds = s.digitStyle;
  final w = utc.add(Duration(minutes: (s.tzHoursFor(utc) * 60).round()));
  final y = withYear ? ' ${digits(w.year, ds)}' : '';
  return '${digits(w.day, ds)} ${uiMonth(w.month)}$y ${periodBn(w.hour)} ${fmt12(w, ds)} ${ampm(w)}';
}

String _range(DateTime a, DateTime b) {
  final ds = appState.digitStyle;
  return '${fmt12(a, ds)} ${ampm(a)} – ${fmt12(b, ds)} ${ampm(b)}';
}

/// পঞ্জিকা: তিথি, নক্ষত্র, যোগ, করণ + রাহুকাল ইত্যাদি
class PanchangScreen extends StatefulWidget {
  const PanchangScreen({super.key});
  @override
  State<PanchangScreen> createState() => _PanchangScreenState();
}

class _PanchangScreenState extends State<PanchangScreen> {
  DateTime date = dayOnly(DateTime.now());

  void _shift(int n) => setState(() => date = addDays(date, n));

  @override
  Widget build(BuildContext context) {
    final s = appState;
    final ds = s.digitStyle;
    final cs = Theme.of(context).colorScheme;
    final i = s.info(date);
    final sunrise = s.sunriseInstant(date);
    final parts = panchangParts(sunrise);
    final p = s.prayerOn(date);
    final sr = p.sunrise, ss = p.maghrib;
    final dayLen = ss.difference(sr).inSeconds;
    DateTime at(double k) => sr.add(Duration(seconds: (dayLen * k / 8).round()));
    ({DateTime a, DateTime b}) slot(int n) => (a: at(n - 1.0), b: at(n.toDouble()));
    final wd = sunIdx(date);
    final hd = s.hinduDay(date);
    final rahu = slot(rahuPart[wd]);
    final yama = slot(yamaPart[wd]);
    final gulika = slot(gulikaPart[wd]);
    final abhA = sr.add(Duration(seconds: (dayLen * 7 / 15).round()));
    final abhB = sr.add(Duration(seconds: (dayLen * 8 / 15).round()));
    final brA = sr.subtract(const Duration(minutes: 96));
    final brB = sr.subtract(const Duration(minutes: 48));

    Widget row(String title, String value, {Color? color, String? sub}) => ListTile(
          dense: true,
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: sub == null ? null : Text(sub),
          trailing: Text(value, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('পঞ্জিকা')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            color: cs.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _shift(-1)),
                  Expanded(
                    child: Column(
                      children: [
                        Text('${uiWd(wd)}, ${digits(date.day, ds)} ${uiMonth(date.month)} ${digits(date.year, ds)}',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                            textAlign: TextAlign.center),
                        if (showIslamFeatures) Text(arabicDayName(wd), style: TextStyle(color: cs.primary)),
                        Text(
                            '${digits(i.bn.d, s.digitsFor(CalKind.bangla))} ${monthName(CalKind.bangla, i.bn.m)} ${digits(i.bn.y, s.digitsFor(CalKind.bangla))} ${eraName(CalKind.bangla)}'
                            '${showIslamFeatures ? '  •  ${digits(i.hj.d, s.digitsFor(CalKind.hijri))} ${monthName(CalKind.hijri, i.hj.m)} ${digits(i.hj.y, s.digitsFor(CalKind.hijri))} ${eraName(CalKind.hijri)}' : ''}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _shift(1)),
                ],
              ),
            ),
          ),
          const SectionTitle('পঞ্চাঙ্গ (সূর্যোদয়ের সময়ের হিসাবে)'),
          for (final x in parts)
            Card(
              margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              child: ListTile(
                leading: SizedBox(
                  width: 46,
                  height: 46,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                          value: x.progress, strokeWidth: 5, backgroundColor: cs.primaryContainer),
                      Text(x.title.substring(0, 1),
                          style: TextStyle(color: cs.primary, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                title: Text(x.nowLabel, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('শেষ: ${wallText(x.end)}\nতারপর: ${x.nextLabel}'),
                isThreeLine: true,
              ),
            ),
          const SectionTitle('হিন্দু পঞ্জিকা'),
          Card(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: Column(
              children: [
                row('চান্দ্র মাস ও পক্ষ', '${hd.month.label} • ${pakshaName(hd.tithi)}'),
                row('বার', '${weekdayNames[wd]} • ${weekdayGraha[wd]}', sub: 'দেবতা: ${weekdayDeva[wd]}'),
                row('চন্দ্র রাশি', rashiNames[hd.moonRashi], sub: 'সূর্যোদয়ের সময়'),
                row('সূর্য রাশি', rashiNames[hd.sunRashi], sub: hd.uttarayana ? 'উত্তরায়ণ' : 'দক্ষিণায়ন'),
                row('বিক্রম সংবৎ', digits(hd.samvat.vikram, ds)),
                row('শকাব্দ', digits(hd.samvat.shaka, ds)),
                row('কলিযুগাব্দ', digits(hd.samvat.kali, ds)),
                for (final o in hd.items)
                  row('${o.emoji} ${o.title}', o.kind == 'festival' ? 'পার্বণ' : (o.kind == 'vrata' ? 'ব্রত' : 'পালনীয়'),
                      sub: o.note.isEmpty ? null : o.note),
              ],
            ),
          ),
          const SectionTitle('দিনের সময়'),
          Card(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: Column(
              children: [
                row('সূর্যোদয়', '${fmt12(sr, ds)} ${ampm(sr)}'),
                row('সূর্যাস্ত', '${fmt12(ss, ds)} ${ampm(ss)}'),
                row('ব্রাহ্মমুহূর্ত', _range(brA, brB), sub: 'ভোরের আগের শুভ সময়'),
                row('অভিজিৎ মুহূর্ত', _range(abhA, abhB), color: Colors.green.shade700, sub: 'দিনের শুভ সময়'),
                row('রাহুকাল', _range(rahu.a, rahu.b), color: Colors.red.shade700, sub: 'শুভ কাজ এড়ানো হয়'),
                row('যমঘণ্ট', _range(yama.a, yama.b), color: Colors.red.shade700),
                row('গুলিককাল', _range(gulika.a, gulika.b), color: Colors.orange.shade800),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'সব সময় আনুমানিক হিসাবে (কয়েক মিনিট এদিক-ওদিক হতে পারে)। '
              'রাহুকাল ইত্যাদি দিনমানকে ৮ ভাগ করে বারের নিয়মে বের করা। '
              'অমৃতযোগ, মাহেন্দ্রযোগ ছাপা পঞ্জিকাভেদে ভিন্ন নিয়মে হয়, তাই এখানে নেই (বারবেলা মুহূর্ত ট্যাবে নিজে সেট করা যায়) — '
              'ধর্মীয় সিদ্ধান্তের জন্য নিজের পঞ্জিকা/পুরোহিতের সাথে মিলিয়ে নিন।',
              style: TextStyle(fontSize: 11.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// সূর্য ও চন্দ্রগ্রহণের তালিকা
class EclipseScreen extends StatelessWidget {
  const EclipseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = appState;
    final ds = s.digitStyle;
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now().toUtc();
    final today = eclipseToday(s);
    DateTime wall(DateTime u) => u.add(Duration(minutes: (s.tzHoursFor(u) * 60).round()));
    final nowWall = wall(now);
    SolarEclipse? solarToday;
    for (final e in solarEclipses) {
      final w = wall(e.peak);
      if (w.year == nowWall.year && w.month == nowWall.month && w.day == nowWall.day) solarToday = e;
    }
    String lunarIcon(EclipseType t) => switch (t) {
          EclipseType.total => '🌑',
          EclipseType.partial => '🌘',
          EclipseType.penumbral => '🌕',
        };
    // দুই ধরনের গ্রহণ তারিখ অনুযায়ী একসঙ্গে
    final items = <({DateTime peak, String icon, String title, String? note})>[
      for (final e in lunarEclipses) (peak: e.peak, icon: lunarIcon(e.type), title: eclipseTypeName(e.type), note: null),
      for (final e in solarEclipses) (peak: e.peak, icon: '☀️', title: solarTypeName(e.type), note: 'দেখা যাবে: ${e.region}'),
    ]..sort((x, y) => x.peak.compareTo(y.peak));
    return Scaffold(
      appBar: AppBar(title: const Text('সূর্য ও চন্দ্রগ্রহণ')),
      body: ListView(
        children: [
          if (today != null)
            Card(
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              color: cs.errorContainer,
              child: ListTile(
                leading: const Text('🌑', style: TextStyle(fontSize: 30)),
                title: Text('আজ ${eclipseTypeName(today.type)}'),
                subtitle: Text('মধ্যবিন্দু প্রায় ${wallText(today.peak, withYear: false)}'),
              ),
            ),
          if (solarToday != null)
            Card(
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              color: cs.errorContainer,
              child: ListTile(
                leading: const Text('☀️', style: TextStyle(fontSize: 30)),
                title: Text('আজ ${solarTypeName(solarToday.type)}'),
                subtitle: Text('দেখা যাবে: ${solarToday.region}'),
              ),
            ),
          for (final e in items)
            Builder(builder: (_) {
              final past = e.peak.isBefore(now.subtract(const Duration(hours: 6)));
              final w = wall(e.peak);
              return Opacity(
                opacity: past ? 0.5 : 1,
                child: ListTile(
                  leading: Text(e.icon, style: const TextStyle(fontSize: 30)),
                  title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${uiWd(sunIdx(dayOnly(w)))}, ${digits(w.day, ds)} ${uiMonth(w.month)} ${digits(w.year, ds)}'
                      '  •  ${periodBn(w.hour)} ${fmt12(w, ds)} ${ampm(w)} (আনুমানিক)'
                      '${e.note == null ? '' : '\n${e.note}'}'),
                  isThreeLine: e.note != null,
                  trailing: past ? const Text('গত') : null,
                ),
              );
            }),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'সময় মধ্যবিন্দুর আনুমানিক; গ্রহণ আপনার এলাকা থেকে দেখা যাবে কি না তা স্থানভেদে আলাদা '
              '(যেমন ৩ মার্চ ২০২৬-এর গ্রহণ বাংলাদেশে চন্দ্রোদয়ের সময় গ্রস্তোদয় রূপে দেখা গেছে)। '
              'সূর্যগ্রহণ কেবল নির্দিষ্ট অঞ্চলের মানুষ দেখতে পান; "দেখা যাবে" অংশে মূল অঞ্চলগুলো দেওয়া আছে, আশপাশে আংশিক দেখা যেতে পারে। '
              'খালি চোখে বা সাধারণ সানগ্লাসে সূর্যগ্রহণ দেখা বিপজ্জনক — অবশ্যই বিশেষ গ্রহণ-চশমা ব্যবহার করুন। '
              'চন্দ্রগ্রহণের সময় হোম স্ক্রিনের আকাশে লালচে চাঁদের ইফেক্ট দেখায়।',
              style: const TextStyle(fontSize: 11.5),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: InkWell(
              onTap: () => openSettingsSection(context, 'sky'),
              child: Text('এই ইফেক্ট বন্ধ/চালু করতে এখানে চাপুন → আকাশ ইফেক্ট সেটিংস',
                  style: TextStyle(
                      fontSize: 12, color: Theme.of(context).colorScheme.primary, decoration: TextDecoration.underline)),
            ),
          ),
        ],
      ),
    );
  }
}

/// ঋতু: ছয় ঋতু, মাস ও এখনকার ঋতু
class SeasonScreen extends StatelessWidget {
  const SeasonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = appState;
    final lang = langResolver(CalKind.bangla);
    final cur = s.currentSeason;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('বাংলাদেশের ছয় ঋতু')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final se in seasons)
            Card(
              color: identical(se, cur) ? cs.primaryContainer : null,
              child: ListTile(
                leading: Text(se.emoji, style: const TextStyle(fontSize: 32)),
                title: Text(seasonName(se, lang) + (identical(se, cur) ? '  — এখন' : ''),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(se.months.join(' • ')),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: InkWell(
              onTap: () => openSettingsSection(context, 'season'),
              child: Text('ঋতু অনুযায়ী অ্যাপের রঙ চালু/বন্ধ করতে এখানে চাপুন → ঋতু সেটিংস',
                  style: TextStyle(
                      fontSize: 12, color: Theme.of(context).colorScheme.primary, decoration: TextDecoration.underline)),
            ),
          ),
        ],
      ),
    );
  }
}
