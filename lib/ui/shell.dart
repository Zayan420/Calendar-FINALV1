import 'dart:async';
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../services/app_state.dart';
import '../core/i18n.dart';
import '../core/edition.dart';
import '../services/date_icon.dart';
import 'dashboard.dart';
import 'countdown_tab.dart';
import 'focus_tab.dart';
import 'habit_tab.dart';
import 'matrix_tab.dart';
import 'misc_screen.dart';
import 'app_icons.dart';
import 'duo_icons.dart';
import 'month_view.dart';
import 'muhurta_tab.dart';
import 'parbon_tab.dart';
import 'roza_tab.dart';
import 'roster_month.dart';
import 'settings_screen.dart';
import 'views_tab.dart';

class TabDef {
  final String key, emoji, labelKey;
  const TabDef(this.key, this.emoji, this.labelKey);
  String get label => tr(labelKey);
}

/// সব ট্যাব (ক্রম এটাই)। সেটিংস → "ট্যাব দেখান" থেকে এক-একটা লুকানো যায়; এক নজরে ও সেটিংস সব সময় থাকে।
const allTabs = <TabDef>[
  TabDef('home', '🏠', 'tab_home'),
  TabDef('duty', '👷', 'tab_duty'),
  TabDef('views', '🗂️', 'tab_views'),
  TabDef('bangla', '📅', 'tab_bangla'),
  TabDef('english', '🗓️', 'tab_english'),
  TabDef('hijri', '🕌', 'tab_hijri'),
  TabDef('roza', '🍽️', 'tab_roza'),
  TabDef('habit', '✅', 'tab_habit'),
  TabDef('focus', '🍅', 'tab_focus'),
  TabDef('muhurta', '🪔', 'tab_muhurta'),
  TabDef('parbon', '🪷', 'tab_parbon'),
  TabDef('matrix', '🎯', 'tab_matrix'),
  TabDef('countdown', '⏳', 'tab_countdown'),
  TabDef('misc', '🧩', 'tab_misc'),
  TabDef('settings', '⚙️', 'tab_settings'),
];

const alwaysOn = {'home', 'settings'};

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  String current = 'home';
  final built = <String>{'home'};
  final _scroll = ScrollController();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    // অ্যাপ আইকনে আজকের তারিখ (নেটিভ অংশ প্রতি মধ্যরাতে নিজেই বদলায়)
    WidgetsBinding.instance.addPostFrameCallback((_) => dateIcon.setEnabled(appState.dateIcon, appState.dateIconStyle, appState.dateIconFont));
    _t = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  List<TabDef> get visible =>
      allTabs
          .where((t) => ((t.key != 'muhurta' && t.key != 'parbon') || showTithiFeatures) && ((t.key != 'hijri' && t.key != 'roza') || showIslamFeatures) && (alwaysOn.contains(t.key) || !appState.hiddenTabs.contains(t.key)))
          .toList();

  void go(String key) {
    setState(() {
      current = key;
      built.add(key);
    });
    final i = visible.indexWhere((t) => t.key == key);
    if (i >= 0 && _scroll.hasClients) {
      final target = (i * 76.0 - MediaQuery.of(context).size.width / 2 + 38).clamp(0.0, _scroll.position.maxScrollExtent).toDouble();
      _scroll.animateTo(target, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    }
  }

  Widget _page(String key) {
    if (!built.contains(key)) return const SizedBox();
    switch (key) {
      case 'views':
        return const ViewsTab();
      case 'home':
        return Dashboard(onGo: go);
      case 'bangla':
        return const MonthView(kind: CalKind.bangla);
      case 'english':
        return const MonthView(kind: CalKind.english);
      case 'hijri':
        return const MonthView(kind: CalKind.hijri);
      case 'roza':
        return const RozaTab();
      case 'duty':
        return const RosterMonthView();
      case 'habit':
        return const HabitTab();
      case 'focus':
        return const FocusTab();
      case 'muhurta':
        return const MuhurtaTab();
      case 'parbon':
        return const ParbonTab();
      case 'matrix':
        return const MatrixTab();
      case 'countdown':
        return const CountdownTab();
      case 'misc':
        return const MiscScreen();
      default:
        return const SettingsScreen(embedded: true);
    }
  }

  /// বাংলা/ইংরেজি/আরবি ট্যাবে আজকের তারিখ (ওই ক্যালেন্ডারের সংখ্যায়) মিনি ক্যালেন্ডার-আইকনে
  Widget _icon(TabDef t, bool selected, ColorScheme cs) {
    final kinds = {'bangla': CalKind.bangla, 'english': CalKind.english, 'hijri': CalKind.hijri};
    final k = kinds[t.key];
    if (k != null) {
      final today = dayOnly(DateTime.now());
      final i = appState.info(today);
      final d = k == CalKind.bangla ? i.bn.d : (k == CalKind.english ? today.day : i.hj.d);
      final txt = digits(d, appState.digitsFor(k));
      const pal = {
        CalKind.bangla: (Color(0xFF9DF2A8), Color(0xFF5FD6B0), Color(0xFF0E5E3A)),
        CalKind.english: (Color(0xFF7DD8FF), Color(0xFF93A9FF), Color(0xFF27498A)),
        CalKind.hijri: (Color(0xFF8CF0D0), Color(0xFF7CC4FF), Color(0xFF14604F)),
      };
      final c = pal[k]!;
      return DateTileIcon(txt, size: selected ? 38 : 34, c1: c.$1, c2: c.$2, dark: c.$3);
    }
    if (t.key == 'roza') return Image.asset('assets/roza/roza_tab.png', width: selected ? 40 : 36, height: selected ? 40 : 36, filterQuality: FilterQuality.high);
    const iconKeys = {
      'home': 'glance',
      'habit': 'habit',
      'focus': 'focus',
      'muhurta': 'moments',
      'misc': 'misc',
    };
    final ik = iconKeys[t.key];
    if (ik != null) return AppIcon(ik, size: selected ? 36 : 32, animate: selected);
    // ডিউটি (ইন্ডিগো), কাউন্টডাউন (রুপালি), সেটিংস (স্যালমন) — নতুন ডুয়োটোন গোল আইকন
    if (DuoCircleIcon.has(t.key)) return DuoCircleIcon(t.key, size: selected ? 36 : 32);
    return Text(t.emoji, style: TextStyle(fontSize: selected ? 25 : 22));
  }

  Widget _bar(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tabs = visible;
    return Material(
      color: cs.surfaceContainer,
      elevation: 3,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: ListView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            children: [
              for (final t in tabs)
                InkWell(
                  onTap: () => go(t.key),
                  child: SizedBox(
                    width: 76,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(
                          color: current == t.key ? cs.secondaryContainer : null,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Opacity(
                              opacity: current == t.key ? 1 : 0.7,
                              child: _icon(t, current == t.key, cs),
                            ),
                            const SizedBox(height: 2),
                            Text(t.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: current == t.key ? FontWeight.w800 : FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final tabs = visible;
        final cur = tabs.any((t) => t.key == current) ? current : 'home';
        return Scaffold(
          body: IndexedStack(
            index: tabs.indexWhere((t) => t.key == cur),
            children: [for (final t in tabs) _page(t.key)],
          ),
          bottomNavigationBar: _bar(context),
        );
      },
    );
  }
}
