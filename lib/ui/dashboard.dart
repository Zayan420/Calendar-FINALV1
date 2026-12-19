import 'dart:async';
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../core/moon.dart';
import '../core/panchang.dart';
import '../core/prayer.dart';
import '../services/app_state.dart';
import '../services/weather_service.dart';
import '../core/edition.dart';
import 'day_detail.dart';
import 'holiday_screen.dart';
import 'info_card.dart';
import 'month_view.dart';
import 'app_icons.dart';
import 'moon_icon.dart';
import 'fard_card.dart';
import 'line_icons.dart';
import 'time_progress_card.dart';
import 'nafl_cards.dart';
import 'panchang_screen.dart';
import 'settings_screen.dart';
import 'weather_screen.dart';
import '../core/duas.dart';
import '../core/hindu.dart';
import '../services/religion.dart';
import '../services/motion_service.dart';
import 'sky_effects.dart';
import 'widgets.dart';

String bnPeriod(int h) => periodBn(h);

/// "এক নজরে" — আজকের পুরো চিত্র
class Dashboard extends StatefulWidget {
  final void Function(String) onGo;
  const Dashboard({super.key, required this.onGo});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  Timer? _t;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    appState.ensureHolidays(DateTime.now().year);
    motionService.onChange = () {
      if (mounted) setState(() {});
    };
  }

  @override
  void dispose() {
    _t?.cancel();
    if (motionService.onChange != null) motionService.onChange = null;
    super.dispose();
  }

  double _viewH = 0;
  AppState get s => appState;
  DigitStyle get ds => s.digitStyle;

  void _push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final today = dayOnly(DateTime.now());
        return LayoutBuilder(builder: (context, box) {
        _viewH = box.maxHeight; // দৃশ্যমান জায়গার পুরো উচ্চতা — আকাশ এতটাই বড়, বাকিটা নিচে স্ক্রল করে
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            _header(context, today),
            if (showTithiFeatures) _panchangCard(context),
            if (showTithiFeatures) _hinduCard(context, today),
            if (isSingleFaithEdition && !showIslamFeatures && !showTithiFeatures) _faithUpcomingCard(context, today),
            if (showIslamFeatures) const TimeProgressCard(),
            if (showIslamFeatures) const FardCard(),
            if (showIslamFeatures) const NaflSection(),
            if (showIslamFeatures) const ForbiddenSection(),
            const SizedBox(height: 24),
          ],
        );
        });
      },
    );
  }

  // ---------------- হেডার: বড় আকাশ ইফেক্টের ওপর লোকেশন, সূর্যোদয়-সূর্যাস্ত ও তাপমাত্রা ----------------
  Widget _header(BuildContext context, DateTime today) {
    final cs = Theme.of(context).colorScheme;
    final i = s.info(today);
    final p = s.prayerOn(today);
    final w = s.weather;
    final place = s.placeName.split(RegExp(r'[,›]')).first.trim();

    final sky = s.skyEffects ? skyParamsNow(s) : null;
    final fg = s.skyEffects ? Colors.white : cs.onPrimary;
    const radius = BorderRadius.zero; // আকাশ দুই পাশে ও নিচে গোল ছাড়া, পুরো প্রস্থ জুড়ে

    final topChildren = <Widget>[
          Row(
            children: [
              const Spacer(),
              // বক্স/বর্ডার ছাড়া — শুধু লোকেশনের নাম (ট্যাপ করলে সেটিংসের "লোকেশন" অংশ খোলে — অটো/ম্যানুয়াল সেট করার জায়গা)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => openSettingsSection(context, 'place'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: Text(
                    place.isEmpty ? 'লোকেশন' : place,
                    style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _sunRowIcon(LineIconKind.sunrise, 'সূর্যোদয়', p.sunrise, fg),
                  const SizedBox(height: 4),
                  _sunRowIcon(LineIconKind.sunset, 'সূর্যাস্ত', p.maghrib, fg),
                  _midLine(p, fg),
                  if (w != null) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _push(const WeatherScreen()), // তাপমাত্রা ট্যাপ করলে আবহাওয়ার পাতা
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        child: Text(
                          '${weatherLabel(w.nowCode).icon} ${digits(w.nowTemp.round(), ds)}°  ${weatherLabel(w.nowCode).text}',
                          style: TextStyle(color: fg, fontSize: 14),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
    ];
    // আজকের ইভেন্ট — নিচের সবুজ ঘাসের বরাবর (আকাশের উপরে নয়)
    final eventBox = _eventsBottom(context, fg, i, sky != null ? (_viewH > 0 ? _viewH : MediaQuery.of(context).size.height * 0.85) : 0);

    final double minH = sky != null ? (_viewH > 0 ? _viewH : MediaQuery.of(context).size.height * 0.85) : 0;
    final topPad = MediaQuery.of(context).padding.top + 12;
    final Widget content = sky != null
        ? SizedBox(
            height: minH,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, topPad, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...topChildren,
                  const Spacer(),
                  if (eventBox != null) eventBox,
                ],
              ),
            ),
          )
        : Padding(
            padding: EdgeInsets.fromLTRB(20, topPad, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...topChildren,
                if (eventBox != null) ...[const SizedBox(height: 12), eventBox],
              ],
            ),
          );

    return ClipRRect(
      borderRadius: radius,
      child: Stack(
        children: [
          Positioned.fill(
            child: sky != null
                ? SkyScene(params: sky)
                : DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [cs.primary, Color.lerp(cs.primary, cs.surface, 0.45)!],
                      ),
                    ),
                  ),
          ),
          if (sky != null)
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x55000000), Color(0x2A000000)],
                  ),
                ),
              ),
            ),
          content,
        ],
      ),
    );
  }

  /// ছোট ট্যাপযোগ্য ক্যাপসুল — ট্যাপ করলে যে জায়গা থেকে তথ্য আসছে সেখানে যায়
  Widget _chip(String text, Color fg, VoidCallback onTap, {bool big = false}) {
    return Material(
      color: Colors.white.withAlpha(big ? 40 : 38),
      borderRadius: BorderRadius.circular(big ? 20 : 16),
      child: InkWell(
        borderRadius: BorderRadius.circular(big ? 20 : 16),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: big ? 14 : 12, vertical: big ? 8 : 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(text,
                    style: TextStyle(color: fg, fontSize: big ? 15 : 13.5, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, size: 16, color: fg.withAlpha(200)),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- আজকের ইভেন্ট (নিচে, ঘাসের বরাবর) ----------------
  // প্রতিটি ইভেন্ট আলাদা ক্যাপসুল; নাম ও সময় দুটোই মাঝ বরাবর। লেখা বড় হলে একাধিক লাইনে ভাঙে, সময় নিচের লাইনে মাঝখানে।
  static final _titleTime = RegExp(r'^(.*?)\s*[\(\[]\s*(\d{1,2}:\d{2}\s*[-–]\s*\d{1,2}:\d{2})\s*[\)\]]\s*$', dotAll: true);

  Widget? _eventsBottom(BuildContext context, Color fg, DayInfo info, double viewH) {
    if (info.events.isEmpty) return null;
    final chips = <Widget>[];
    for (final e in info.events) {
      var title = e.title;
      String? time;
      final m = _titleTime.firstMatch(title);
      if (m != null && m.group(1)!.trim().isNotEmpty) {
        title = m.group(1)!.trim(); // নামের ভেতরে লেখা সময় আলাদা করে নিচের লাইনে
        time = m.group(2);
      } else if (!e.allDay) {
        time = '${fmtMin(e.startMin, ds)}–${fmtMin(e.endMin, ds)}';
      }
      chips.add(Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Material(
          color: Colors.white.withAlpha(46),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => showDaySheet(context, dayOnly(DateTime.now())),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text('📌 $title',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700)),
                  if (time != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(time,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: fg.withAlpha(235), fontSize: 13.5, fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ));
    }
    // অনেক ইভেন্ট হলে ঘাসের জায়গার মধ্যেই স্ক্রল করে দেখা যায়
    final maxH = viewH > 0 ? viewH * 0.26 : 220.0;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: SingleChildScrollView(
        reverse: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: chips),
      ),
    );
  }

  int _min(DateTime t) => t.hour * 60 + t.minute;

  /// চাঁদের কলা অনুযায়ী ইমোজি (অমাবস্যা 🌑 … পূর্ণিমা 🌕)
  String _moonEmoji() {
    final e = moonElongation(DateTime.now().toUtc());
    if (e < 22.5 || e >= 337.5) return '🌑';
    if (e < 67.5) return '🌒';
    if (e < 112.5) return '🌓';
    if (e < 157.5) return '🌔';
    if (e < 202.5) return '🌕';
    if (e < 247.5) return '🌖';
    if (e < 292.5) return '🌗';
    return '🌘';
  }

  /// দুপুর (সূর্যোদয়-সূর্যাস্তের মাঝ) শুরু হলে "দুপুর"; মধ্যরাত (সূর্যাস্ত-সূর্যোদয়ের মাঝ) শুরু হলে "মধ্যরাত" — নিজে থেকে আসে, লেখা ও ইমোজি মাত্র
  Widget _midLine(dynamic p, Color fg) {
    final now = s.nowAtPlace();
    final day = dayOnly(now);
    DateTime mid(DateTime a, DateTime b) => a.add(Duration(seconds: b.difference(a).inSeconds ~/ 2));
    String? emo, label;
    DateTime? at;
    final DateTime sunrise = p.sunrise, sunset = p.maghrib;
    final noon = mid(sunrise, sunset);
    if (!now.isBefore(noon) && now.isBefore(sunset)) {
      emo = '☀️';
      label = 'দুপুর';
      at = noon;
    } else {
      DateTime? a, b;
      if (!now.isBefore(sunset)) {
        a = sunset;
        b = s.prayerOn(addDays(day, 1)).sunrise;
      } else if (now.isBefore(sunrise)) {
        a = s.prayerOn(addDays(day, -1)).maghrib;
        b = sunrise;
      }
      if (a != null && b != null) {
        final m = mid(a, b);
        if (!now.isBefore(m)) {
          emo = _moonEmoji();
          label = 'মধ্যরাত';
          at = m;
        }
      }
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(a), child: c),
      ),
      child: label == null
          ? const SizedBox.shrink(key: ValueKey('none'))
          : Padding(
              key: ValueKey(label),
              padding: const EdgeInsets.only(top: 4),
              child: _sunRow(emo!, label, at!, fg),
            ),
    );
  }

  /// সূর্যোদয়/সূর্যাস্তের সারি — ইমোজির বদলে নামাযের নিষিদ্ধ-সময় কার্ডের একই লাইন-আইকন
  Widget _sunRowIcon(LineIconKind kind, String label, DateTime wall, Color fg) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label ${fmt12(wall, ds)}', style: TextStyle(color: fg, fontSize: 14)),
        const SizedBox(width: 8),
        LineIcon(kind, size: 26, color: fg),
      ],
    );
  }

  Widget _sunRow(String emoji, String label, DateTime wall, Color fg) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label ${fmt12(wall, ds)}', style: TextStyle(color: fg, fontSize: 14)),
        const SizedBox(width: 8),
        Text(emoji, style: const TextStyle(fontSize: 22)),
      ],
    );
  }

  // ---------------- তিথি / নক্ষত্র / যোগ / করণ (সোয়াইপ) ----------------
  // ---------------- হিন্দু পঞ্জিকা কার্ড ----------------
  Widget _hinduCard(BuildContext context, DateTime today) {
    final cs = Theme.of(context).colorScheme;
    final hd = s.hinduDay(today);
    final wd = sunIdx(today);
    final p = s.prayerOn(today);
    final up = <(DateTime, HinduObs)>[];
    for (var k = 1; k <= 60 && up.length < 4; k++) {
      final d = addDays(today, k);
      for (final o in s.hinduDay(d).items) {
        if (up.length < 4) up.add((d, o));
      }
    }
    Color kc(String kind) => kind == 'festival'
        ? const Color(0xFFEF6C00)
        : (kind == 'observe' ? const Color(0xFF5E35B1) : const Color(0xFF00897B));
    Widget info(String text) => Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(text, style: const TextStyle(fontSize: 13)),
        );
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => widget.onGo('parbon'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Text('🪷 আজকের পঞ্জিকা', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const Spacer(),
                Text('সব দেখুন ›', style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 6),
              Text(hd.summary, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: cs.primary)),
              info('বার: ${weekdayNames[wd]} • ${weekdayGraha[wd]} • ${weekdayDeva[wd]}'),
              info('চন্দ্র রাশি: ${rashiNames[hd.moonRashi]} • সূর্য রাশি: ${rashiNames[hd.sunRashi]} • ${hd.uttarayana ? 'উত্তরায়ণ' : 'দক্ষিণায়ন'}'),
              info('বিক্রম সংবৎ ${digits(hd.samvat.vikram, ds)} • শকাব্দ ${digits(hd.samvat.shaka, ds)} • কলিযুগাব্দ ${digits(hd.samvat.kali, ds)}'),
              info('সূর্যোদয় ${fmt12(p.sunrise, ds)} ${ampm(p.sunrise)} • সূর্যাস্ত ${fmt12(p.maghrib, ds)} ${ampm(p.maghrib)}'),
              const Divider(height: 22),
              if (hd.items.isEmpty)
                const Text('আজ কোনো বিশেষ তিথি-ব্রত বা পার্বণ নেই।', style: TextStyle(fontSize: 13))
              else
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final o in hd.items)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: kc(o.kind).withAlpha(30),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: kc(o.kind).withAlpha(110)),
                      ),
                      child: Text('${o.emoji} ${o.title}',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kc(o.kind))),
                    ),
                ]),
              if (up.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text('আসন্ন', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                for (final e in up)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(children: [
                      Text(e.$2.emoji),
                      const SizedBox(width: 6),
                      Expanded(
                          child: Text('${e.$2.title}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
                      Text('${digits(e.$1.day, ds)} ${uiMonth(e.$1.month)}',
                          style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.w700)),
                    ]),
                  ),
              ],
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => widget.onGo('muhurta'),
                    icon: const Icon(Icons.access_time_rounded, size: 18),
                    label: const Text('মুহূর্ত'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => widget.onGo('parbon'),
                    icon: const Icon(Icons.celebration_rounded, size: 18),
                    label: const Text('ব্রত-পার্বণ'),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- খ্রিস্টান/বৌদ্ধ সংস্করণ: আসন্ন ধর্মীয় দিবস ----------------
  Widget _faithUpcomingCard(BuildContext context, DateTime today) {
    final cs = Theme.of(context).colorScheme;
    final list = religiousDays(s, today, addDays(today, 120), s.faiths)
      ..sort((a, b) => a.date.compareTo(b.date));
    final shown = list.take(6).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('🗓️ আসন্ন ধর্মীয় দিবস', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            for (final r in shown)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Text(r.emoji, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700))),
                  Text(
                    '${digits(r.date.day, ds)} ${uiMonth(r.date.month)} • ${r.date.difference(today).inDays == 0 ? 'আজ' : '${digits(r.date.difference(today).inDays, ds)} দিন পরে'}',
                    style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.w700),
                  ),
                ]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _panchangCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now().toUtc();
    final all = panchangParts(now);
    final parts = s.showPanchang ? all : [all.first];
    final page = _page.clamp(0, parts.length - 1);

    Widget pageOf(PanchangPart x) {
      final isTithi = x.title == 'তিথি';
      return InkWell(
        onTap: () => _push(const PanchangScreen()),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 112,
                      height: 112,
                      child: CircularProgressIndicator(
                        value: x.progress,
                        strokeWidth: 11,
                        strokeCap: StrokeCap.round,
                        backgroundColor: cs.primaryContainer,
                      ),
                    ),
                    if (isTithi)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MoonIcon(elong: moonElongation(now), size: 26),
                          const SizedBox(height: 4),
                          Text(x.short,
                              style: TextStyle(color: cs.primary, fontWeight: FontWeight.w800, fontSize: 15)),
                        ],
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(x.short,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: cs.primary, fontWeight: FontWeight.w800, fontSize: 15)),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(x.title,
                        style: TextStyle(color: cs.primary, fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(
                      'এখন ${x.nowLabel}। ${wallText(x.end)} এর পর ${x.nextLabel} শুরু।',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text('(আনুমানিক হিসাব)', style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 150,
            child: PageView(
              onPageChanged: (v) => setState(() => _page = v),
              children: [for (final x in parts) pageOf(x)],
            ),
          ),
          if (parts.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var k = 0; k < parts.length; k++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: k == page ? 26 : 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: k == page ? cs.primary : cs.primaryContainer,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                ],
              ),
            )
          else
            const SizedBox(height: 10),
        ],
      ),
    );
  }

  // ---------------- দোয়া ও আয়াত (ধাপে ধাপে) ----------------
  ({String ar, String bn, String ref})? _onlineAyah;
  bool _loadingAyah = false;

  Future<void> _loadOnlineAyah() async {
    if (_loadingAyah || !s.onlineAyah) return;
    _loadingAyah = true;
    final a = await onlineAyahFetch();
    _loadingAyah = false;
    if (mounted && a != null) setState(() => _onlineAyah = a);
  }

  String? _manualDuaKey; // ম্যানুয়াল বেছে নিলে অটো-শনাক্তকরণ বাদ দিয়ে এটা দেখায়

  String _autoDuaKey() {
    final now = s.nowAtPlace();
    final nearHome = s.homeLat != 0 || s.homeLon != 0
        ? (((s.lat - s.homeLat).abs() < 0.003) && ((s.lon - s.homeLon).abs() < 0.003))
        : false;
    // motionService: অ্যাক্সিলেরোমিটার দিয়ে মোটামুটি হাঁটা/গাড়ির ইঙ্গিত (নির্ভুল নয়, শুধু সহায়ক)
    final moving = motionService.state != MotionState.still;
    final vehicleLike = motionService.state == MotionState.vehicle || s.lastSpeedMs > 2.5;
    return contextKeyFor(
      hour: now.hour,
      nearHome: nearHome,
      movingAway: moving && !nearHome,
      speedMs: vehicleLike ? 3.0 : (moving ? 1.2 : 0.0),
    );
  }

  DuaItem _contextDua() => contextDuas[_manualDuaKey ?? _autoDuaKey()] ?? contextDuas['morning']!;

  Widget _duaCategoryChips(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        children: [
          ChoiceChip(
            label: const Text('স্বয়ংক্রিয়'),
            selected: _manualDuaKey == null,
            onSelected: (_) => setState(() => _manualDuaKey = null),
          ),
          const SizedBox(width: 6),
          for (final k in contextDuas.keys)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(contextDuas[k]!.title.replaceAll('দোয়া', '').trim(), style: const TextStyle(fontSize: 12)),
                selected: _manualDuaKey == k,
                selectedColor: cs.primaryContainer,
                onSelected: (_) => setState(() => _manualDuaKey = k),
              ),
            ),
        ],
      ),
    );
  }

  Widget _duaStep(String stepNo, String title, Widget child, {VoidCallback? onTap}) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(radius: 14, backgroundColor: cs.primaryContainer, child: Text(stepNo)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: cs.primary)),
                      const SizedBox(height: 6),
                      child,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _duaSection(BuildContext context) {
    if (s.onlineAyah && _onlineAyah == null && !_loadingAyah) _loadOnlineAyah();
    final d = _contextDua();
    final ayah = _onlineAyah ?? offlineAyah();
    var n = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('দোয়া ও আয়াত'),
        if (s.showDuaCard) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: _duaCategoryChips(context),
          ),
          _duaStep((++n).toString(), d.title,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.arabic, textAlign: TextAlign.right, style: const TextStyle(fontSize: 17, height: 1.6)),
                  const SizedBox(height: 4),
                  Text(d.bangla, style: Theme.of(context).textTheme.bodySmall),
                  Text(d.meaning, style: Theme.of(context).textTheme.bodySmall),
                  if (_manualDuaKey == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('(স্বয়ংক্রিয়ভাবে বাছাই — উপরের তালিকা থেকে নিজে বেছে নিতে পারেন)',
                          style: Theme.of(context).textTheme.labelSmall),
                    ),
                ],
              )),
        ],
        if (s.showAyahCard)
          _duaStep((++n).toString(), 'আজকের আয়াত',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ayah.ar, textAlign: TextAlign.right, style: const TextStyle(fontSize: 16, height: 1.6)),
                  const SizedBox(height: 4),
                  Text(ayah.bn, style: Theme.of(context).textTheme.bodySmall),
                  Text(ayah.ref, style: Theme.of(context).textTheme.labelSmall),
                ],
              ), onTap: () {
                setState(() => _onlineAyah = null);
                if (s.onlineAyah) _loadOnlineAyah();
              }),
      ],
    );
  }
}
