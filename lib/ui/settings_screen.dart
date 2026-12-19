import 'package:flutter/material.dart';
import '../core/bundled_fonts.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../core/holidays.dart';
import '../services/app_state.dart';
import '../core/prayer.dart';
import '../services/backup.dart';
import '../services/github_backup.dart';
import '../services/geo_service.dart';
import '../services/location_service.dart';
import '../services/weather_service.dart';
import '../services/notifier.dart';
import '../services/power_service.dart';
import 'roster_screen.dart';
import 'sky_effects.dart';
import 'weather_glyphs.dart';
import '../services/date_icon.dart';
import '../services/refresh_rate.dart';
import '../core/edition.dart';
import 'widgets.dart';
import 'app_icons.dart';
import 'package:google_fonts/google_fonts.dart';

/// অ্যাপের যেকোনো জায়গা থেকে সেটিংসের নির্দিষ্ট অংশে সরাসরি যাওয়া (পেছনে চাপলে যেখান থেকে এসেছিল সেখানেই ফেরে)।
/// অংশের নাম: place (লোকেশন), reminder, calendar, theme, lang, sky, season, panjika, roster, backup
void openSettingsSection(BuildContext context, String section) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(initialSection: section)));
}

class SettingsScreen extends StatefulWidget {
  final bool embedded; // নিচের ট্যাব হিসেবে বসলে true
  final String? initialSection; // দিলে সরাসরি ওই অংশ খোলে (openSettingsSection দেখুন)
  const SettingsScreen({super.key, this.embedded = false, this.initialSection});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController url =
      TextEditingController(text: appState.holidayUrl);
  bool busy = false;

  AppState get s => appState;
  DigitStyle get ds => s.digitStyle;

  bool _jumping = false; // নির্দিষ্ট অংশে সরাসরি যাচ্ছি — মাঝের তালিকা ঝলকাবে না

  @override
  void initState() {
    super.initState();
    final id = widget.initialSection;
    if (id != null) {
      _jumping = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final opened = await _openSection(id);
        if (!mounted) return;
        if (opened) {
          Navigator.of(context).pop(); // অংশ থেকে ফিরলে সরাসরি আগের জায়গায়
        } else {
          setState(() => _jumping = false); // চেনা অংশ না হলে সাধারণ তালিকা দেখাও
        }
      });
    }
  }

  String get _titlePlace => showIslamFeatures ? 'লোকেশন, নামাজ ও আবহাওয়া' : 'লোকেশন ও আবহাওয়া';
  String get _titleSeason => isSingleFaithEdition ? 'ঋতু অনুযায়ী রঙ' : 'ঋতু ও ধর্মীয় দিবস';

  /// নাম ধরে সেটিংসের একটা অংশ খোলে; অংশ থেকে ফেরা পর্যন্ত অপেক্ষা করে। চিনতে না পারলে false।
  Future<bool> _openSection(String id) async {
    switch (id) {
      case 'theme':
        await _openSub('থিম, রঙ ও ফন্ট', _sec_theme);
        return true;
      case 'lang':
        await _openSub('ভাষা ও সংখ্যা', _sec_lang);
        return true;
      case 'sky':
        await _openSub('আকাশ ইফেক্ট', _sec_sky);
        return true;
      case 'season':
        await _openSub(_titleSeason, _sec_season);
        return true;
      case 'panjika':
        await _openSub('এক নজরে-র সাজ', _sec_panjika);
        return true;
      case 'calendar':
        await _openSub('ক্যালেন্ডার ও ছুটি', _sec_calendar);
        return true;
      case 'roster':
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const RosterScreen()));
        return true;
      case 'place':
        await _openSub(_titlePlace, _sec_place);
        return true;
      case 'reminder':
        await _openSub('রিমাইন্ডার', _sec_reminder);
        return true;
      case 'backup':
        await _openSub('ব্যাকআপ ও রিস্টোর', _sec_backup);
        return true;
    }
    return false;
  }

  @override
  void dispose() {
    url.dispose();
    _tick.dispose();
    super.dispose();
  }

  Future<void> _run(String okMsg, Future<void> Function() job) async {
    _setBusy(true);
    try {
      await job();
      if (mounted) snack(context, okMsg);
    } catch (e) {
      if (mounted) snack(context, 'ব্যর্থ: $e');
    }
    if (mounted) _setBusy(false);
  }

  static const _deepPalette = [
    0xFF0B5D3B, 0xFF0A5F63, 0xFF0D3B8E, 0xFF5B1A7A, 0xFF7A1230, 0xFF9A3412, 0xFF2B2F36,
  ];

  /// আরবি ভাষা শুধু ইসলামিক ও সব-ধর্ম সংস্করণে
  List<Lang> get _langs => [for (final l in Lang.values) if (l != Lang.ar || showIslamFeatures) l];
  int _okLang(int v) => (v >= 2 && !showIslamFeatures) ? 0 : v.clamp(0, 2);

  Widget _langRow(String label, int value, void Function(int) set) {
    return ListTile(
      title: Text(label),
      trailing: DropdownButton<int>(
        value: _okLang(value),
        items: [for (final l in _langs) DropdownMenuItem(value: l.index, child: Text(langLabel(l)))],
        onChanged: (v) {
          if (v == null) return;
          set(v);
          s.save();
        },
      ),
    );
  }

  /// আরবি ক্যালেন্ডারের এক-একটি অংশের (সাল-সংখ্যা / মাস / বার) আলাদা ভাষা: চালু = নিজস্ব ভাষা, বন্ধ = ক্যালেন্ডারের ভাষা
  Widget _partLang(String title, String sub, bool on, int lang, void Function(bool) setOn, void Function(int) setLang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          title: Text(title),
          subtitle: Text(sub),
          value: on,
          onChanged: (v) {
            setOn(v);
            s.save();
          },
        ),
        if (on)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [for (final l in _langs) ButtonSegment(value: l.index, label: Text(langLabel(l)))],
              selected: {_okLang(lang)},
              onSelectionChanged: (v) {
                setLang(v.first);
                s.save();
              },
            ),
          ),
      ],
    );
  }

  // অ্যাপ আইকনের রঙ (ছয়টি) — tools/make_date_icons.py-র PALETTES-এর সাথে মিলতে হবে
  static const _iconPalettes = <(String, Color, Color, Color)>[
    ('সবুজ', Color(0xFF9DF2A8), Color(0xFF5FD6B0), Color(0xFF0E5E3A)),
    ('নীল', Color(0xFF7DD8FF), Color(0xFF93A9FF), Color(0xFF27498A)),
    ('পান্না', Color(0xFF8CF0D0), Color(0xFF7CC4FF), Color(0xFF14604F)),
    ('সূর্যাস্ত', Color(0xFFFFD27D), Color(0xFFFF9A8B), Color(0xFF8A3A12)),
    ('গোলাপি', Color(0xFFFFB3D1), Color(0xFFD79BFF), Color(0xFF6A1B6A)),
    ('সোনালি', Color(0xFFFFE08A), Color(0xFFF4B860), Color(0xFF6B4A00)),
  ];

  static const _enFonts = ['system', 'Poppins', 'Roboto', 'Inter', 'Open Sans', 'Lato', 'Nunito', 'Montserrat', 'Raleway', 'Source Sans 3', 'Work Sans', 'DM Sans', 'Manrope', 'Outfit', 'Plus Jakarta Sans', 'Lexend', 'Rubik', 'Mulish', 'Quicksand', 'Comfortaa', 'Ubuntu', 'Fira Sans', 'Barlow', 'Cabin', 'Karla', 'Josefin Sans', 'Exo 2', 'Titillium Web', 'Space Grotesk', 'Lora', 'Merriweather', 'Playfair Display', 'PT Serif', 'Bitter', 'Libre Baskerville', 'Crimson Text', 'EB Garamond', 'Cormorant Garamond', 'Arvo', 'Dancing Script', 'Caveat', 'Pacifico', 'Lobster',
    // আরও (সান্স)
    'Noto Sans', 'Figtree', 'Albert Sans', 'Urbanist', 'Sora', 'Red Hat Display', 'Be Vietnam Pro', 'Nunito Sans', 'Public Sans', 'Archivo', 'Heebo', 'Libre Franklin', 'IBM Plex Sans', 'Merriweather Sans', 'Overpass', 'Questrial', 'Varela Round', 'Signika', 'Roboto Condensed', 'Oswald', 'Fredoka', 'Righteous',
    // আরও (সেরিফ ও স্লাব)
    'Noto Serif', 'IBM Plex Serif', 'Spectral', 'Vollkorn', 'Alegreya', 'Alegreya Sans', 'Domine', 'Roboto Slab', 'Zilla Slab', 'Cinzel',
    // আরও (হাতের লেখা ধাঁচ) ও মনোস্পেস
    'Satisfy', 'Sacramento', 'Great Vibes', 'Indie Flower', 'Patrick Hand', 'Courgette', 'Roboto Mono', 'JetBrains Mono'];
  static const _bnFonts = ['system', ...bundledBnFonts, 'Hind Siliguri', 'Noto Sans Bengali', 'Noto Serif Bengali', 'Anek Bangla', 'Baloo Da 2', 'Atma', 'Galada', 'Mina', 'Tiro Bangla'];
  static const _arFonts = ['system', ...bundledArFonts, 'Amiri', 'Amiri Quran', 'Noto Naskh Arabic', 'Noto Sans Arabic', 'Noto Kufi Arabic', 'Scheherazade New', 'Cairo', 'Tajawal', 'Almarai', 'Readex Pro', 'IBM Plex Sans Arabic', 'Alexandria', 'Vazirmatn', 'Zain', 'El Messiri', 'Markazi Text', 'Aref Ruqaa', 'Harmattan', 'Lateef', 'Reem Kufi', 'Changa', 'Lalezar', 'Mada', 'Kufam', 'Lemonada', 'Mirza', 'Katibeh', 'Baloo Bhaijaan 2', 'Noto Nastaliq Urdu', 'Rakkas', 'Jomhuria', 'Marhey'];

  /// নমুনা লাইনের ফন্ট-স্টাইল (ডাউনলোড না হলে/নাম অচেনা হলে null → ফোনের ডিফল্ট)
  TextStyle? _previewStyle(String name) {
    if (name == 'system' || name.isEmpty) return null;
    if (bundledFonts.contains(name)) return TextStyle(fontFamily: name, fontSize: 19);
    try {
      return GoogleFonts.getFont(name, fontSize: 19);
    } catch (_) {
      return null;
    }
  }

  static const _defaultFont = {'en': 'Poppins', 'bn': 'Anek Bangla', 'ar': 'Amiri'};

  /// Google Fonts-এর যেকোনো ফন্টের নাম লিখে যোগ করা — নাম যাচাই হয়, ভুল হলে যোগ হয় না
  Future<void> _addCustomFont(String kind, void Function(String) set) async {
    final ctl = TextEditingController();
    String? err;
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('নিজের ফন্ট যোগ করুন'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('fonts.google.com থেকে ফন্টের নাম হুবহু লিখুন, যেমন "Noto Sans Bengali"। ফন্টটা ইন্টারনেট থেকে একবার নামে।',
                  style: TextStyle(fontSize: 13)),
              const SizedBox(height: 10),
              TextField(
                controller: ctl,
                autofocus: true,
                decoration: InputDecoration(border: const OutlineInputBorder(), hintText: 'ফন্টের নাম', errorText: err),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
            FilledButton(
              onPressed: () {
                final n = ctl.text.trim().replaceAll(RegExp(r'\s+'), ' ');
                var ok = false;
                try {
                  if (n.isNotEmpty) {
                    GoogleFonts.getFont(n);
                    ok = true;
                  }
                } catch (_) {}
                if (ok) {
                  Navigator.pop(ctx, n);
                } else {
                  setD(() => err = 'এই নামে Google Font পাওয়া যায়নি — বানান ও বড়/ছোট হাতের অক্ষর মিলিয়ে দেখুন');
                }
              },
              child: const Text('যোগ করুন'),
            ),
          ],
        ),
      ),
    );
    if (name == null) return;
    final list = s.customFonts.putIfAbsent(kind, () => <String>[]);
    if (!list.contains(name)) list.add(name);
    set(name);
    s.save();
  }

  Widget _fontPicker(String label, String value, List<String> options, void Function(String) set, String sample,
      {TextDirection? dir, String kind = 'en'}) {
    final custom = [for (final f in (s.customFonts[kind] ?? const <String>[])) if (!options.contains(f)) f];
    final all = [...options, ...custom];
    final cur = all.contains(value) ? value : all.first;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          title: Text(label),
          trailing: DropdownButton<String>(
            value: cur,
            menuMaxHeight: 420,
            items: [
              for (final f in all)
                DropdownMenuItem(value: f, child: Text(f == 'system' ? 'ফোনের ডিফল্ট' : (bundledFonts.contains(f) ? '$f  (অফলাইন)' : f))),
            ],
            onChanged: (v) {
              if (v == null) return;
              set(v);
              if (v != 'system' && !bundledFonts.contains(v)) {
                try {
                  GoogleFonts.getFont(v); // ডাউনলোড শুরু
                } catch (_) {}
              }
              s.save();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 4),
          child: Wrap(
            children: [
              TextButton.icon(
                onPressed: () => _addCustomFont(kind, set),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('নিজের ফন্ট যোগ করুন'),
              ),
              if (custom.contains(cur))
                TextButton.icon(
                  onPressed: () {
                    s.customFonts[kind]?.remove(cur);
                    set(_defaultFont[kind] ?? options.first);
                    s.save();
                  },
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('এই ফন্ট বাদ দিন'),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withAlpha(110),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Directionality(
              textDirection: dir ?? TextDirection.ltr,
              child: Text(sample, style: _previewStyle(cur)),
            ),
          ),
        ),
      ],
    );
  }

  static const _places = <String, List<double>>{
    'ঢাকা': [23.8103, 90.4125],
    'চট্টগ্রাম': [22.3569, 91.7832],
    'রাজশাহী': [24.3745, 88.6042],
    'খুলনা': [22.8456, 89.5403],
    'বরিশাল': [22.7010, 90.3535],
    'সিলেট': [24.8949, 91.8687],
    'রংপুর': [25.7439, 89.2752],
    'ময়মনসিংহ': [24.7471, 90.4203],
    'কুমিল্লা': [23.4607, 91.1809],
    'কক্সবাজার': [21.4272, 92.0058],
    'গাজীপুর': [23.9999, 90.4203],
    'নারায়ণগঞ্জ': [23.6238, 90.5000],
    'বগুড়া': [24.8465, 89.3773],
    'যশোর': [23.1664, 89.2081],
    'ফেনী': [23.0159, 91.3976],
    'দিনাজপুর': [25.6279, 88.6332],
  };

  Future<void> _searchCity() async {
    final ctrl = TextEditingController();
    var results = <PlaceResult>[];
    var loading = false;
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) {
          Future<void> doSearch() async {
            set(() => loading = true);
            final r = await geoService.search(ctrl.text);
            set(() {
              results = r;
              loading = false;
            });
          }

          return AlertDialog(
            title: const Text('শহর খুঁজুন (সারা বিশ্ব)'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => doSearch(),
                    decoration: InputDecoration(
                      hintText: 'যেমন: Dubai, London, Makkah, New York',
                      suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: doSearch),
                    ),
                  ),
                  if (loading) const LinearProgressIndicator(),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final r in results)
                          ListTile(
                            title: Text(r.label),
                            subtitle: Text(r.timezone),
                            onTap: () {
                              s.setManualPlace(r.label, r.lat, r.lon,
                                  cc: r.countryCode, timezone: r.timezone, admin: r.admin);
                              Navigator.pop(c);
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('বন্ধ'))],
          );
        },
      ),
    );
    ctrl.dispose();
  }

  Future<void> _locate() async {
    _setBusy(true);
    final err = await locationService.refresh(s, askPermission: true);
    if (mounted) {
      snack(context, err ?? 'লোকেশন আপডেট হয়েছে');
      _setBusy(false);
    }
  }

  Widget _adj(String label, String help, int value, void Function(int) onChange) {
    return ListTile(
      title: Text(label),
      subtitle: Text(help),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: () => onChange(value - 1)),
          Text(value > 0 ? '+${digits(value, ds)}' : digits(value, ds)),
          IconButton(
              icon: const Icon(Icons.add_circle_outline), onPressed: () => onChange(value + 1)),
        ],
      ),
    );
  }


  // ---------- সেটিংসের হোম: বিষয়ভিত্তিক কার্ড-মেনু ----------
  final ValueNotifier<int> _tick = ValueNotifier(0);

  void _setBusy(bool v) {
    if (!mounted) return;
    setState(() => busy = v);
    _tick.value++;
  }

  Future<void> _openSub(String title, List<Widget> Function(BuildContext) build) {
    return Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _SettingsSubPage(title: title, tick: _tick, childrenBuilder: () => build(context))),
    );
  }

  Widget _group(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 16, 6),
        child: Text(t,
            style: TextStyle(
                fontSize: 12.5,
                letterSpacing: 0.4,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );

  Widget _card(IconData icon, Color color, String title, String sub, VoidCallback onTap) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withAlpha(235), color.withAlpha(170)]),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: Colors.white, size: 25),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(sub, style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant, height: 1.3)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_jumping) return const Scaffold(body: SizedBox.shrink());
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        Widget sub(IconData i, Color c, String t, String d, List<Widget> Function(BuildContext) b) =>
            _card(i, c, t, d, () => _openSub(t, b));
        return Scaffold(
          appBar: AppBar(
              title: Text(isSingleFaithEdition ? 'সেটিংস — ${editionLabel()}' : 'সেটিংস'),
              automaticallyImplyLeading: !widget.embedded),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              _group('দেখা ও সাজ'),
              sub(Icons.palette_outlined, const Color(0xFF8E24AA), 'থিম, রঙ ও ফন্ট', 'অ্যাপের রঙ, লাইট/ডার্ক, ফন্ট ও সাজ', _sec_theme),
              sub(Icons.translate, const Color(0xFF1E88E5), 'ভাষা ও সংখ্যা', showIslamFeatures ? 'বাংলা/English/আরবি — প্রতিটি ক্যালেন্ডারের আলাদা ভাষা' : 'বাংলা/English — প্রতিটি ক্যালেন্ডারের আলাদা ভাষা', _sec_lang),
              sub(Icons.auto_awesome_outlined, const Color(0xFF3949AB), 'আকাশ ইফেক্ট', 'সূর্য, চাঁদ, মেঘ, বৃষ্টি, ঝড়, তুষার', _sec_sky),
              sub(Icons.eco_outlined, const Color(0xFF43A047), _titleSeason, isSingleFaithEdition ? 'ঋতু অনুযায়ী অ্যাপের রঙ' : 'ঋতু অনুযায়ী রঙ, ধর্মীয় দিবস', _sec_season),
              sub(Icons.dashboard_customize_outlined, const Color(0xFFEF6C00), 'এক নজরে-র সাজ', showIslamFeatures ? 'আরবি-নামের দিন, নক্ষত্র-যোগ, অ্যাপ আইকনের তারিখ' : 'নক্ষত্র-যোগ, অ্যাপ আইকনের তারিখ', _sec_panjika),
              _group('ক্যালেন্ডার ও সময়'),
              sub(Icons.event_note_outlined, const Color(0xFFD81B60), 'ক্যালেন্ডার ও ছুটি', 'ছুটির ধরন ও রঙ, সপ্তাহের শুরু, তারিখ সমন্বয়, ছুটির তালিকা', _sec_calendar),
              _card(Icons.badge_outlined, const Color(0xFF5D4037), 'ডিউটি রোস্টার', 'শিফট, চক্র ও রঙ সম্পাদনা',
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RosterScreen()))),
              sub(Icons.location_on_outlined, const Color(0xFFE53935), _titlePlace, showIslamFeatures ? 'অবস্থান, নামাজের হিসাব, আবহাওয়া' : 'অবস্থান (সূর্যোদয়-সূর্যাস্ত, তিথির হিসাবের জন্য), আবহাওয়া', _sec_place),
              sub(Icons.notifications_active_outlined, const Color(0xFFFB8C00), 'রিমাইন্ডার', 'নোটিফিকেশন ও টেস্ট', _sec_reminder),
              _group('ডেটা'),
              sub(Icons.cloud_upload_outlined, const Color(0xFF546E7A), 'ব্যাকআপ ও রিস্টোর', 'Google ড্রাইভ বা GitHub গিস্টে ব্যাকআপ', _sec_backup),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _sec_lang(BuildContext context) => [
            _langRow('ইংরেজি ক্যালেন্ডার', s.langEnglish, (v) => s.langEnglish = v),
            _langRow('বাংলা ক্যালেন্ডার', s.langBangla, (v) => s.langBangla = v),
            if (showIslamFeatures) ...[
            _langRow('আরবি ক্যালেন্ডার', s.langHijri, (v) => s.langHijri = v),
            _partLang('আরবি সাল-সংখ্যা আলাদা ভাষায়', 'বাংলা দিলে ১৪৪৮, English-এ 1448, আরবিতে ١٤٤٨', s.hijriNumCustom,
                s.hijriNumLang, (v) => s.hijriNumCustom = v, (v) => s.hijriNumLang = v),
            _partLang('আরবি মাসের নাম আলাদা ভাষায়', 'বাংলা: জুমাদাল উলা • English: Jumada al-Ula • আরবি: جمادى الأولى',
                s.hijriMonthCustom, s.hijriMonthLang, (v) => s.hijriMonthCustom = v, (v) => s.hijriMonthLang = v),
            _partLang('আরবি সপ্তাহের দিন আলাদা ভাষায়', 'বাংলা: আস-সাবত • English: as-Sabt • আরবি: السبت',
                s.hijriDayCustom, s.hijriDayLang, (v) => s.hijriDayCustom = v, (v) => s.hijriDayLang = v),
            SwitchListTile(
              title: const Text('আরবি ক্যালেন্ডারে আরবি-নামে সপ্তাহের দিন'),
              subtitle: const Text(
                  'চালু: আস-সাবত / السبت / as-Sabt — শুধু আরবি ক্যালেন্ডারের ভাষায় (বাংলা দিলে বাংলায়, আরবি দিলে আরবিতে, '
                  'English দিলে English-এ; মিশিয়ে নয়)। বন্ধ: সাধারণ নাম (শনি, রবি…)। '
                  'আরবি সাল-সংখ্যা ও মাসের নামও ওই ভাষাতেই দেখায়।'),
              value: s.hijriArabicDays,
              onChanged: (v) {
                s.hijriArabicDays = v;
                s.save();
              },
            ),
            ],
            SwitchListTile(
              title: const Text('সংখ্যা ভাষা অনুযায়ী'),
              subtitle: Text(showIslamFeatures ? 'বাংলায় ১২৩, English-এ 123, আরবিতে ١٢٣ (বন্ধ করলে নিচের সংখ্যার ধরন)' : 'বাংলায় ১২৩, English-এ 123 (বন্ধ করলে নিচের সংখ্যার ধরন)'),
              value: s.digitsFollowLang,
              onChanged: (v) {
                s.digitsFollowLang = v;
                s.save();
              },
            ),
      ];

  List<Widget> _sec_season(BuildContext context) => [
            SwitchListTile(
              title: const Text('ঋতু অনুযায়ী অ্যাপের রঙ'),
              value: s.seasonTheme,
              onChanged: (v) {
                s.seasonTheme = v;
                s.save();
              },
            ),
            // একক-ধর্মের সংস্করণে কোনো লেখা দেখানো হয় না — শুধু সেই ধর্মের ফিচার চালু থাকে
            if (!isSingleFaithEdition) ...[
              SwitchListTile(
                title: const Text('ইসলামী ধর্মীয় দিবস'),
                value: s.faithIslam,
                onChanged: (v) {
                  s.faithIslam = v;
                  s.save();
                },
              ),
              SwitchListTile(
                title: const Text('হিন্দু ধর্মীয় দিবস'),
                value: s.faithHindu,
                onChanged: (v) {
                  s.faithHindu = v;
                  s.save();
                },
              ),
              SwitchListTile(
                title: const Text('খ্রিস্টান ধর্মীয় দিবস'),
                value: s.faithChristian,
                onChanged: (v) {
                  s.faithChristian = v;
                  s.save();
                },
              ),
              SwitchListTile(
                title: const Text('বৌদ্ধ পর্ব/উপোসথ'),
                subtitle: const Text('পূর্ণিমা/অমাবস্যা উপোসথ, বুদ্ধ পূর্ণিমা ইত্যাদি'),
                value: s.faithBuddhist,
                onChanged: (v) {
                  s.faithBuddhist = v;
                  s.save();
                },
              ),
            ],
      ];

  List<Widget> _sec_dua(BuildContext context) => [
            SwitchListTile(
              title: const Text('মাসনুন দোয়া কার্ড'),
              subtitle: const Text('সময়, বাসার অবস্থান ও গতি দেখে প্রসঙ্গ অনুযায়ী দোয়া দেখায়'),
              value: s.showDuaCard,
              onChanged: (v) {
                s.showDuaCard = v;
                s.save();
              },
            ),
            SwitchListTile(
              title: const Text('আজকের আয়াত কার্ড'),
              value: s.showAyahCard,
              onChanged: (v) {
                s.showAyahCard = v;
                s.save();
              },
            ),
            SwitchListTile(
              title: const Text('ইন্টারনেট থেকে আয়াত আনুন'),
              subtitle: const Text('বন্ধ থাকলে অফলাইন তালিকা থেকে দেখাবে'),
              value: s.onlineAyah,
              onChanged: (v) {
                s.onlineAyah = v;
                s.save();
              },
            ),
      ];

  List<Widget> _sec_sky(BuildContext context) => [
            SwitchListTile(
              title: const Text('আকাশ ইফেক্ট চালু'),
              subtitle: const Text('হোম স্ক্রিনের ওপরে সময় ও আবহাওয়া অনুযায়ী চলমান আকাশ'),
              value: s.skyEffects,
              onChanged: (v) {
                s.skyEffects = v;
                s.save();
              },
            ),
            if (s.skyEffects) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 0, label: Text('লাইভ আবহাওয়া')),
                    ButtonSegment(value: 1, label: Text('মাস অনুযায়ী')),
                    ButtonSegment(value: 2, label: Text('নিজে বাছাই')),
                  ],
                  selected: {s.skyMode},
                  onSelectionChanged: (v) {
                    s.skyMode = v.first;
                    s.save();
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 2),
                child: Text('এলাকা (মাস অনুযায়ী আবহাওয়ার জন্য)', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final e in const {
                      'auto': 'অটো (লোকেশন দেখে)',
                      'bd': 'বাংলাদেশ (বাংলা মাস)',
                      'cold': 'শীতপ্রধান দেশ (কানাডা/ইউরোপ)',
                    }.entries)
                      ChoiceChip(
                        label: Text(e.value),
                        selected: s.skyRegion == e.key,
                        onSelected: (_) {
                          s.skyRegion = e.key;
                          s.save();
                        },
                      ),
                  ],
                ),
              ),
              if (s.skyMode == 2) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 10, 16, 2),
                  child: Text('আকাশের অবস্থা', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final c in SkyCond.values)
                        ChoiceChip(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              WeatherGlyph(c, size: 20),
                              const SizedBox(width: 6),
                              Text(skyCondLabel(c).text),
                            ],
                          ),
                          selected: s.skyManual == c.index,
                          onSelected: (_) {
                            s.skyManual = c.index;
                            s.save();
                          },
                        ),
                    ],
                  ),
                ),
              ],
              SwitchListTile(
                title: const Text('চন্দ্রগ্রহণের ইফেক্ট'),
                subtitle: const Text('গ্রহণের সময় লালচে চাঁদ ও "আজ চন্দ্রগ্রহণ" লেখা'),
                value: s.eclipseEffect,
                onChanged: (v) {
                  s.eclipseEffect = v;
                  s.save();
                },
              ),
              ListTile(
                leading: const Text('🌦️', style: TextStyle(fontSize: 24)),
                title: const Text('ইফেক্ট প্রিভিউ (সব সময়/আবহাওয়া বেছে দেখুন)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const SkyPreviewScreen())),
              ),
            ],
      ];

  List<Widget> _sec_panjika(BuildContext context) => [
            if (showIslamFeatures)
            SwitchListTile(
              title: const Text('এক নজরে/দিনের বিবরণে আরবি-নামের দিন'),
              subtitle: const Text('শনিবারের নিচে আস-সাবত — শুধু আরবি ক্যালেন্ডারের ভাষায় (একটি ভাষায়)'),
              value: s.showArabicDay,
              onChanged: (v) {
                s.showArabicDay = v;
                s.save();
              },
            ),
            if (showTithiFeatures)
            SwitchListTile(
              title: const Text('নক্ষত্র, যোগ, করণ দেখান'),
              subtitle: const Text('হোমে তিথির পাশে সোয়াইপ করে এবং দিনের বিবরণে'),
              value: s.showPanchang,
              onChanged: (v) {
                s.showPanchang = v;
                s.save();
              },
            ),
            SwitchListTile(
              title: const Text('অ্যাপ আইকনে আজকের তারিখ'),
              subtitle: const Text('Google Calendar-এর মতো — অ্যাপ বন্ধ থাকলেও প্রতি মধ্যরাতে আইকনের তারিখ বদলায়। '
                  'কিছু ফোনে প্রথমবার হোম স্ক্রিনের আইকন নতুন করে বসাতে হতে পারে।'),
              value: s.dateIcon,
              onChanged: (v) {
                s.dateIcon = v;
                s.save();
                dateIcon.setEnabled(v, s.dateIconStyle);
              },
            ),
            if (s.dateIcon) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    const ButtonSegment(value: 0, label: Text('17 (English)')),
                    const ButtonSegment(value: 1, label: Text('১৭ (বাংলা)')),
                    if (showIslamFeatures) const ButtonSegment(value: 2, label: Text('١٧ (আরবি)')),
                  ],
                  selected: {showIslamFeatures ? s.dateIconStyle : (s.dateIconStyle == 2 ? 0 : s.dateIconStyle)},
                  onSelectionChanged: (v) {
                    s.dateIconStyle = v.first;
                    s.save();
                    dateIcon.setEnabled(true, v.first, s.dateIconFont);
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Text('আইকনের রঙ', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var f = 0; f < _iconPalettes.length; f++)
                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          s.dateIconFont = f;
                          s.save();
                          dateIcon.setEnabled(true, s.dateIconStyle, f);
                        },
                        child: Container(
                          width: 76,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: s.dateIconFont == f ? Theme.of(context).colorScheme.secondaryContainer : null,
                            border: Border.all(
                              width: s.dateIconFont == f ? 2 : 1,
                              color: s.dateIconFont == f
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.outlineVariant,
                            ),
                          ),
                          child: Column(
                            children: [
                              DateTileIcon(
                                digits(DateTime.now().day,
                                    const [DigitStyle.english, DigitStyle.bangla, DigitStyle.arabic][s.dateIconStyle.clamp(0, 2)]),
                                size: 46,
                                c1: _iconPalettes[f].$2,
                                c2: _iconPalettes[f].$3,
                                dark: _iconPalettes[f].$4,
                              ),
                              const SizedBox(height: 4),
                              Text(_iconPalettes[f].$1, style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
      ];

  List<Widget> _sec_theme(BuildContext context) => [
            const SectionTitle('থিম ও রঙ'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  for (final c in _deepPalette)
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        s.seedColor = c;
                        s.seasonTheme = false;
                        s.save();
                      },
                      child: ColorDot(c, size: 34),
                    ),
                ],
              ),
            ),
            ListTile(
              title: const Text('অ্যাপের মূল রঙ'),
              trailing: ColorDot(s.seedColor, size: 26),
              onTap: () async {
                s.seedColor = await pickColor(context, s.seedColor);
                s.save();
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('সিস্টেম')),
                  ButtonSegment(value: ThemeMode.light, label: Text('লাইট')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('ডার্ক')),
                ],
                selected: {s.themeMode},
                onSelectionChanged: (v) {
                  s.themeMode = v.first;
                  s.save();
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
              child: Text('অ্যাপের ভাষা (মূল মেনু ও শিরোনাম)',
                  style: TextStyle(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.primary)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final e in {'bn': 'বাংলা', 'en': 'English', if (showIslamFeatures) 'ar': 'العربية'}.entries)
                    ChoiceChip(
                      label: Text(e.value),
                      selected: s.appLang == e.key,
                      onSelected: (_) {
                        s.appLang = e.key;
                        s.save();
                      },
                    ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 2, 16, 10),
              child: Text(
                'এটি মূলত ট্যাবের নাম, অ্যাপের শিরোনাম ইত্যাদি বদলায়। প্রতিটি ক্যালেন্ডারের বার/মাসের নাম, '
                'ধর্মীয় লেখা ইত্যাদি তার নিজস্ব ভাষা-সেটিংস অনুসরণ করে (ওপরে "পঞ্জিকা ও ক্যালেন্ডারের সাজ"-এ)।',
                style: TextStyle(fontSize: 11.5),
              ),
            ),
            ListTile(
              title: const Text('সাপ্তাহিক ছুটির রঙ'),
              trailing: ColorDot(s.colors['weekend']!, size: 26),
              onTap: () async {
                s.colors['weekend'] = await pickColor(context, s.colors['weekend']!);
                s.save();
              },
            ),
            const SectionTitle('স্ক্রিন রিফ্রেশ রেট'),
            _refreshRatePicker(context),
            const SectionTitle('লেখার রঙ (পছন্দমতো)'),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Text(
                'ক্যালেন্ডারের তারিখ, ডিউটি ও রোজার সাহরি-ইফতারের লেখার রঙ আলাদা আলাদা বেছে নিন। ছুটি/সাপ্তাহিক ছুটির রঙ আগের মতো ওপরে থাকবে, তার সাথে মিশবে না।',
                style: TextStyle(fontSize: 11.5),
              ),
            ),
            _textColorTile(context, 'dateEn', 'ইংরেজি তারিখ'),
            _textColorTile(context, 'dateBn', 'বাংলা তারিখ'),
            if (showIslamFeatures) _textColorTile(context, 'dateAr', 'আরবি (হিজরি) তারিখ'),
            _textColorTile(context, 'duty', 'ডিউটি (শিফটের নাম)'),
            if (showIslamFeatures) _textColorTile(context, 'sehri', 'রোজার সাহরির সময়'),
            if (showIslamFeatures) _textColorTile(context, 'iftar', 'রোজার ইফতারের সময়'),
            const SectionTitle('ফন্ট'),
            _fontPicker('ইংরেজি ফন্ট', s.fontEn, _enFonts, (v) => s.fontEn = v, 'Calendar 2026 — Aa Bb Cc 0123456789'),
            _fontPicker('বাংলা ফন্ট', s.fontBn, _bnFonts, (v) => s.fontBn = v, 'বাংলা ক্যালেন্ডার — আজকের তারিখ ০১২৩৪৫৬৭৮৯', kind: 'bn'),
            if (showIslamFeatures) _fontPicker('আরবি ফন্ট', s.fontAr, _arFonts, (v) => s.fontAr = v, 'التقويم الهجري — بسم الله الرحمن الرحيم ١٢٣٤٥', dir: TextDirection.rtl, kind: 'ar'),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    showIslamFeatures
                        ? 'বাংলা: আজ ২৫ কার্তিক ১৪৩৩\nEnglish: Today is 25 October 2026\nالعربية: ١٣ جُمادى الأولى ١٤٤٨'
                        : 'বাংলা: আজ ২৫ কার্তিক ১৪৩৩\nEnglish: Today is 25 October 2026',
                    style: const TextStyle(fontSize: 17, height: 1.6),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Text(
                'ফন্ট প্রথমবার ইন্টারনেট থেকে নামে, তারপর ফোনে থেকে যায়। অফলাইনে প্রথমবার নামাতে না পারলে ফোনের নিজের ফন্ট দেখাবে।',
                style: TextStyle(fontSize: 11),
              ),
            ),
      ];

  /// রিফ্রেশ রেট বাছাই: অটো / ৬০ / ৯০ / ১২০ / ১৬৫ Hz — ফোন যেটা সমর্থন করে না, তার সবচেয়ে কাছেরটা ব্যবহার হয়
  Widget _refreshRatePicker(BuildContext context) {
    const options = [0, 60, 90, 120, 165];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: FutureBuilder<List<int>>(
        future: refreshRate.supported(),
        builder: (context, snap) {
          final sup = snap.data ?? const <int>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final hz in options)
                    ChoiceChip(
                      label: Text(hz == 0 ? 'অটো' : '${digits(hz, s.digitStyle)} Hz'),
                      selected: s.refreshHz == hz,
                      onSelected: (_) async {
                        s.refreshHz = hz;
                        final got = await refreshRate.set(hz);
                        await s.save();
                        if (!context.mounted) return;
                        final msg = hz == 0
                            ? 'অটো: ফোন নিজে রিফ্রেশ রেট ঠিক করবে'
                            : (got == 0
                                ? 'এই ফোনে রিফ্রেশ রেট বদলানো যায়নি'
                                : (got == hz
                                    ? '${digits(got, s.digitStyle)} Hz চালু হয়েছে'
                                    : 'আপনার ফোনে ${digits(hz, s.digitStyle)} Hz নেই — সবচেয়ে কাছের ${digits(got, s.digitStyle)} Hz চালু হয়েছে'));
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                      },
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                sup.isEmpty
                    ? 'আপনার ফোনের সমর্থিত রেট জানা যায়নি। যে রেট ফোনে নেই তা বাছলে সবচেয়ে কাছেরটা ব্যবহার হবে।'
                    : 'আপনার ফোন সমর্থন করে: ${sup.map((e) => '${digits(e, s.digitStyle)} Hz').join(', ')}। উঁচু রেটে অ্যানিমেশন মসৃণ হয়, তবে ব্যাটারি বেশি খরচ হয়।',
                style: const TextStyle(fontSize: 11.5),
              ),
            ],
          );
        },
      ),
    );
  }

  /// লেখার রঙের একটি সারি: রঙের বিন্দুতে চাপলে রঙ বাছাই, না বাছা থাকলে ফাঁকা বৃত্ত (ডিফল্ট), ডানে রিসেট
  Widget _textColorTile(BuildContext context, String key, String title) {
    final cur = s.textColors[key];
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      leading: cur != null
          ? ColorDot(cur, size: 26)
          : Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: cs.outline, width: 1.5)),
            ),
      title: Text(title),
      subtitle: Text(cur == null ? 'ডিফল্ট রঙ' : 'আপনার বাছা রঙ'),
      trailing: cur == null
          ? null
          : IconButton(
              tooltip: 'ডিফল্টে ফেরান',
              icon: const Icon(Icons.restart_alt),
              onPressed: () {
                s.textColors.remove(key);
                s.save();
              },
            ),
      onTap: () async {
        s.textColors[key] = await pickColor(context, cur ?? cs.onSurface.toARGB32());
        s.save();
      },
    );
  }

  List<Widget> _sec_calendar(BuildContext context) => [
            const SectionTitle('ছুটির ধরন (দেখান/লুকান ও রঙ)'),
            for (final e in editionHolidayTypeNames.entries)
              ListTile(
                leading: GestureDetector(
                  onTap: () async {
                    s.colors[e.key] = await pickColor(context, s.colorOfType(e.key));
                    s.save();
                  },
                  child: ColorDot(s.colorOfType(e.key), size: 26),
                ),
                title: Text(e.value),
                trailing: Switch(
                  value: s.holidayOn[e.key] ?? true,
                  onChanged: (v) {
                    s.holidayOn[e.key] = v;
                    s.save();
                  },
                ),
              ),
            const SectionTitle('ক্যালেন্ডার'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('সংখ্যার ধরন'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: SegmentedButton<DigitStyle>(
                segments: [
                  const ButtonSegment(value: DigitStyle.bangla, label: Text('১২৩')),
                  const ButtonSegment(value: DigitStyle.english, label: Text('123')),
                  if (showIslamFeatures) const ButtonSegment(value: DigitStyle.arabic, label: Text('١٢٣')),
                ],
                selected: {s.digitStyle},
                onSelectionChanged: (v) {
                  s.digitStyle = v.first;
                  s.save();
                },
              ),
            ),
            ListTile(
              title: const Text('সপ্তাহ শুরু'),
              trailing: DropdownButton<int>(
                value: s.weekStart,
                items: [
                  for (var i = 0; i < 7; i++)
                    DropdownMenuItem(value: i, child: Text(weekdaysFull[i])),
                ],
                onChanged: (v) {
                  s.weekStart = v!;
                  s.save();
                },
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('সাপ্তাহিক ছুটি'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 6,
                children: [
                  for (var i = 0; i < 7; i++)
                    FilterChip(
                      label: Text(weekdaysShort[i]),
                      selected: s.weekend.contains(i),
                      onSelected: (v) {
                        v ? s.weekend.add(i) : s.weekend.remove(i);
                        s.save();
                      },
                    ),
                ],
              ),
            ),
            if (showIslamFeatures)
              _adj('আরবি তারিখ সমন্বয়', 'চাঁদ দেখা অনুযায়ী ±দিন', s.hijriAdj, (v) {
                s.hijriAdj = v.clamp(-3, 3).toInt();
                s.save();
              }),
            _adj('বাংলা তারিখ সমন্বয়', 'প্রয়োজনে ±দিন', s.banglaAdj, (v) {
              s.banglaAdj = v.clamp(-3, 3).toInt();
              s.save();
            }),
            const SectionTitle('ছুটির তালিকা আপডেট (GitHub)'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: url,
                decoration: const InputDecoration(
                  labelText: 'Raw URL ফোল্ডার',
                  hintText: 'https://raw.githubusercontent.com/USER/REPO/main/holidays',
                  helperText: 'অ্যাপ এই ফোল্ডার থেকে ২০২৭.json ইত্যাদি পড়বে',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (v) {
                  s.holidayUrl = v.trim();
                  s.holidays.resetRemoteTries();
                  s.save();
                  s.ensureHolidays(DateTime.now().year);
                },
              ),
            ),
      ];

  List<Widget> _sec_place(BuildContext context) => [
            SwitchListTile(
              secondary: ColorIcon(Icons.my_location),
              title: const Text('GPS লোকেশন ব্যবহার করুন'),
              subtitle: const Text(
                  'লোকেশন চালু করলে বা মোবাইল ডাটা/ওয়াইফাই কানেক্ট হলে অ্যাপ নিজে লোকেশন, নামাজের সময় ও আবহাওয়া আপডেট করবে'),
              value: s.useGps,
              onChanged: (v) async {
                s.useGps = v;
                await s.save();
                if (v) {
                  await _locate();
                  locationService.startBackground(s);
                } else {
                  locationService.stopBackground();
                }
              },
            ),
            SwitchListTile(
              secondary: ColorIcon(Icons.autorenew),
              title: const Text('ব্যাকগ্রাউন্ডে সব সময় আপডেট'),
              subtitle: const Text(
                  'অ্যাপ বন্ধ দেখালেও চালু থাকে (ওপরে একটা স্থায়ী নোটিফিকেশন দেখায়): লোকেশন প্রতি মিনিটে, আবহাওয়া প্রতি ৫ মিনিটে, সময়-তারিখ ও অ্যালার্ম নিজে আপডেট। একটু বেশি ব্যাটারি লাগে'),
              value: s.keepAlive,
              onChanged: (v) async {
                s.keepAlive = v;
                await s.save();
                if (v) {
                  await locationService.startBackground(s);
                } else {
                  await locationService.stopBackground();
                }
              },
            ),
            ListTile(
              leading: ColorIcon(Icons.timer_outlined),
              title: const Text('লোকেশন আপডেটের ব্যবধান'),
              subtitle: const Text('কত সময় পরপর নিজে লোকেশন, নামাজের সময় ও জায়গার নাম নতুন করে আনবে'),
              trailing: Text(_intervalLabel(s.locIntervalMin),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () async {
                final v = await _pickInterval(context, 'লোকেশন আপডেটের ব্যবধান', s.locIntervalMin);
                if (v != null) {
                  s.locIntervalMin = v;
                  await s.save();
                }
              },
            ),
            ListTile(
              leading: ColorIcon(Icons.cloud_sync_outlined),
              title: const Text('আবহাওয়া আপডেটের ব্যবধান'),
              subtitle: const Text('কত সময় পরপর নিজে আবহাওয়া নতুন করে আনবে (ইন্টারনেট লাগে)'),
              trailing: Text(_intervalLabel(s.weatherIntervalMin),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () async {
                final v = await _pickInterval(context, 'আবহাওয়া আপডেটের ব্যবধান', s.weatherIntervalMin);
                if (v != null) {
                  s.weatherIntervalMin = v;
                  await s.save();
                }
              },
            ),
            ListTile(
              leading: ColorIcon(Icons.place_outlined),
              title: Text(s.placeName),
              subtitle: Text(
                  '${digits(s.lat.toStringAsFixed(3), ds)}, ${digits(s.lon.toStringAsFixed(3), ds)}'
                  '${s.locationAt == null ? '' : '  •  আপডেট: ${digits(s.locationAt!.hour.toString().padLeft(2, '0'), ds)}:${digits(s.locationAt!.minute.toString().padLeft(2, '0'), ds)}'}'),
              trailing: busy
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : IconButton(icon: const Icon(Icons.refresh), onPressed: _locate),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                children: [
                  TextButton(
                      onPressed: locationService.openLocationSettings,
                      child: const Text('ফোনের লোকেশন সেটিংস')),
                  TextButton(
                      onPressed: locationService.openAppSettings,
                      child: const Text('অ্যাপ অনুমতি')),
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextButton.icon(
                  onPressed: _searchCity,
                  icon: const Icon(Icons.travel_explore),
                  label: const Text('বিশ্বের যেকোনো শহর খুঁজুন'),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text('বাংলাদেশের দ্রুত বাছাই (GPS বন্ধ হয়ে যাবে)'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 0,
                children: [
                  for (final e in _places.entries)
                    ChoiceChip(
                      label: Text(e.key),
                      selected: !s.useGps && s.placeName == e.key,
                      onSelected: (_) => s.setManualPlace(e.key, e.value[0], e.value[1],
                          cc: 'BD', timezone: 'Asia/Dhaka', admin: [e.key]),
                    ),
                ],
              ),
            ),
            if (showIslamFeatures) ...[
            SwitchListTile(
              title: const Text('নামাজের সময় দেখান'),
              value: s.showPrayer,
              onChanged: (v) {
                s.showPrayer = v;
                s.save();
              },
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text('নামাজের হিসাব পদ্ধতি'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Wrap(
                spacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('অটো (দেশ অনুযায়ী)'),
                    selected: s.prayerMethodId == 'auto',
                    onSelected: (_) {
                      s.prayerMethodId = 'auto';
                      s.save();
                    },
                  ),
                  for (final m in prayerMethods.values)
                    ChoiceChip(
                      label: Text(m.name),
                      selected: s.prayerMethodId == m.id,
                      onSelected: (_) {
                        s.prayerMethodId = m.id;
                        s.save();
                      },
                    ),
                ],
              ),
            ),
            if (s.prayerMethodId == 'auto')
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('এখন ব্যবহৃত: ${s.prayerMethod.name}',
                    style: Theme.of(context).textTheme.bodySmall),
              ),
            ],
            SwitchListTile(
              title: const Text('এই দেশের সরকারি ছুটিও দেখান'),
              subtitle: Text('বাংলাদেশের বাইরে থাকলে (বর্তমান দেশ: ${s.countryCode})'),
              value: s.showLocalHolidays,
              onChanged: (v) {
                s.showLocalHolidays = v;
                s.save();
                s.ensureHolidays(DateTime.now().year);
              },
            ),
            if (showIslamFeatures) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('আসরের হিসাব'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 2, label: Text('হানাফি')),
                  ButtonSegment(value: 1, label: Text('শাফেয়ি')),
                ],
                selected: {s.asrFactor},
                onSelectionChanged: (v) {
                  s.asrFactor = v.first;
                  s.save();
                },
              ),
            ),
            SwitchListTile(
              title: const Text('নামাজের ওয়াক্তে নোটিফিকেশন'),
              subtitle: const Text('আগামী ৭ দিনের ফজর, যোহর, আসর, মাগরিব, ইশা'),
              value: s.prayerRemind,
              onChanged: (v) async {
                s.prayerRemind = v;
                await s.save();
                if (v && !await notifier.hasPermission()) await notifier.requestPermission();
              },
            ),
            ],
            SwitchListTile(
              title: const Text('আবহাওয়া দেখান'),
              subtitle: const Text('ইন্টারনেট লাগবে; Open-Meteo থেকে আসে'),
              value: s.showWeather,
              onChanged: (v) async {
                s.showWeather = v;
                await s.save();
                if (v) weatherService.refresh(s, force: true);
              },
            ),
      ];

  List<Widget> _sec_reminder(BuildContext context) => [
            ListTile(
              leading: ColorIcon(Icons.notifications_active_outlined),
              title: const Text('নোটিফিকেশন অনুমতি'),
              subtitle: const Text('ইভেন্ট, ডিউটি ও ছুটির রিমাইন্ডারের জন্য দরকার'),
              trailing: FilledButton.tonal(
                onPressed: busy
                    ? null
                    : () => _run('অনুমতি দেওয়া আছে', () async {
                          final ok = await notifier.requestPermission();
                          if (!ok) throw Exception('অনুমতি পাওয়া যায়নি');
                        }),
                child: const Text('অনুমতি'),
              ),
            ),
            SwitchListTile(
              secondary: ColorIcon(Icons.alarm),
              title: const Text('অ্যালার্মের মতো বাজাও'),
              subtitle: const Text('অ্যালার্মের ভলিউমে (সাইলেন্ডেও) বাজে, বন্ধ না করা পর্যন্ত বারবার; লক স্ক্রিনে পুরো পর্দায় আসে'),
              value: s.alarmStyle,
              onChanged: (v) async {
                s.alarmStyle = v;
                await s.save();
                if (v) await notifier.requestPermission();
              },
            ),
            ListTile(
              leading: ColorIcon(Icons.battery_alert_outlined),
              title: const Text('ব্যাটারি সীমাবদ্ধতা বন্ধ করুন'),
              subtitle: const Text('এটা বন্ধ না করলে অনেক ফোন অ্যাপ বন্ধ থাকলে অ্যালার্ম আটকে দেয় (Xiaomi, Realme, Samsung ইত্যাদি)'),
              trailing: FilledButton.tonal(
                onPressed: () async {
                  if (await powerService.isIgnoring()) {
                    if (mounted) snack(context, 'ব্যাটারি সীমাবদ্ধতা আগেই বন্ধ আছে ✓');
                  } else {
                    await powerService.requestIgnore();
                  }
                },
                child: const Text('ঠিক করুন'),
              ),
            ),
            ListTile(
              leading: ColorIcon(Icons.settings_applications_outlined),
              title: const Text('অ্যাপ সেটিংস (অটো-স্টার্ট / ব্যাকগ্রাউন্ড)'),
              subtitle: const Text('ফোনের অ্যাপ-তথ্য পাতায় গিয়ে \"অটো-স্টার্ট\" ও \"ব্যাকগ্রাউন্ডে চলতে দিন\" চালু রাখুন'),
              onTap: () => powerService.openAppSettings(),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text('ডিউটি শুরুর আগে জানান'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final e in const {
                    -1: 'বন্ধ',
                    0: 'শুরুর সময়ে',
                    30: '৩০ মিনিট',
                    60: '১ ঘণ্টা',
                    120: '২ ঘণ্টা',
                  }.entries)
                    ChoiceChip(
                      label: Text(e.value),
                      selected: s.shiftRemindMin == e.key,
                      onSelected: (_) {
                        s.shiftRemindMin = e.key;
                        s.save();
                      },
                    ),
                ],
              ),
            ),
            SwitchListTile(
              title: const Text('ছুটির আগের দিন সন্ধ্যা ৮টায় জানান'),
              value: s.holidayEve,
              onChanged: (v) {
                s.holidayEve = v;
                s.save();
              },
            ),
            ListTile(
              title: const Text('সারাদিনের ইভেন্টের রিমাইন্ডার সময়'),
              trailing: Text(fmtMin(s.allDayRemindAt, ds)),
              onTap: () async {
                final t = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(hour: s.allDayRemindAt ~/ 60, minute: s.allDayRemindAt % 60),
                );
                if (t != null) {
                  s.allDayRemindAt = t.hour * 60 + t.minute;
                  s.save();
                }
              },
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextButton.icon(
                  onPressed: busy ? null : () => _run('টেস্ট পাঠানো হয়েছে', notifier.test),
                  icon: const Icon(Icons.send_outlined),
                  label: const Text('টেস্ট নোটিফিকেশন'),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextButton.icon(
                  onPressed: busy
                      ? null
                      : () => _run('১ মিনিট পরে বাজবে — অ্যাপ বন্ধ করে ফোন লক করে অপেক্ষা করুন', () async {
                            await notifier.requestPermission();
                            final ok = await notifier.testIn1Minute(s.alarmStyle);
                            if (!ok) throw Exception('অ্যালার্ম সাজানো যায়নি — অনুমতি দিন');
                          }),
                  icon: const Icon(Icons.alarm_add_outlined),
                  label: const Text('টেস্ট অ্যালার্ম (১ মিনিট পর)'),
                ),
              ),
            ),
      ];

  List<Widget> _sec_backup(BuildContext context) => [
            const SectionTitle('Google ব্যাকআপ'),
            ListTile(
              leading: ColorIcon(Icons.account_circle_outlined),
              title: Text(backup.email ?? 'সাইন-ইন করা নেই'),
              trailing: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonal(
                    onPressed: busy
                        ? null
                        : () => _run('সাইন-ইন সম্পন্ন', () async {
                              await backup.signIn();
                            }),
                    child: const Text('Gmail সাইন-ইন'),
                  ),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => _run('ব্যাকআপ সম্পন্ন', () => backup.upload(s.exportBackup())),
                    child: const Text('ব্যাকআপ নিন'),
                  ),
                  FilledButton.tonal(
                    onPressed: busy
                        ? null
                        : () => _run('রিস্টোর সম্পন্ন', () async {
                              final j = await backup.download();
                              if (j == null) throw Exception('কোনো ব্যাকআপ পাওয়া যায়নি');
                              s.importAll(j);
                              await s.save();
                            }),
                    child: const Text('রিস্টোর'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => _run('সাইন-আউট হয়েছে', () => backup.signOut()),
                    child: const Text('সাইন-আউট'),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                'ডাটা Google Drive-এর লুকানো অ্যাপ-ফোল্ডারে JSON হিসেবে থাকে; শুধু এই অ্যাপ সেটা দেখতে পায়। '
                '"সাইন-ইন করা যাচ্ছে না" সমস্যা হলে — ফোনে Google Play Services আপডেট আছে কিনা দেখুন, '
                'এবং ফোনে অন্তত একটি Google অ্যাকাউন্ট যোগ করা আছে কিনা দেখুন। GitHub থেকে বিল্ড করা APK-তে '
                'প্রতিবার সাইনিং কী বদলাতে পারে বলেও সাইন-ইন মাঝেমধ্যে ব্যর্থ হতে পারে — নিচের GitHub ব্যাকআপ '
                'বিকল্প হিসেবে ব্যবহার করতে পারেন, ওটার জন্য Google Play Services লাগে না।',
                style: TextStyle(fontSize: 11.5),
              ),
            ),
            const SectionTitle('GitHub ব্যাকআপ (Google ছাড়াই)'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                obscureText: true,
                controller: TextEditingController(text: s.githubToken),
                decoration: const InputDecoration(
                  labelText: 'GitHub Personal Access Token (শুধু gist অনুমতি)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => s.githubToken = v,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => _run('GitHub-এ ব্যাকআপ সম্পন্ন', () async {
                              if (s.githubToken.isEmpty) throw Exception('আগে টোকেন বসান');
                              s.githubGistId = await githubBackup.upload(s.githubToken, s.githubGistId, s.exportBackup());
                              await s.save();
                            }),
                    child: const Text('ব্যাকআপ নিন'),
                  ),
                  FilledButton.tonal(
                    onPressed: busy
                        ? null
                        : () => _run('রিস্টোর সম্পন্ন', () async {
                              if (s.githubToken.isEmpty || s.githubGistId.isEmpty) {
                                throw Exception('আগে টোকেন ও একবার ব্যাকআপ লাগবে');
                              }
                              final j = await githubBackup.download(s.githubToken, s.githubGistId);
                              if (j == null) throw Exception('কোনো ব্যাকআপ পাওয়া যায়নি');
                              s.importAll(j);
                              await s.save();
                            }),
                    child: const Text('রিস্টোর'),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 40),
              child: Text(
                'টোকেন বানাতে: GitHub → Settings → Developer settings → Personal access tokens → '
                'Fine-grained token → Permissions-এ শুধু "Gists: Read and write" দিন। টোকেনটি এই ফোনেই থাকে, '
                'ব্যাকআপ JSON-এর সাথে কখনো সেভ হয় না। ডাটা একটি গোপন (secret) গিস্টে থাকে — লিংক জানলে অন্যে দেখতে পারবে, '
                'তাই টোকেন ও লিংক কারো সাথে শেয়ার করবেন না।',
                style: TextStyle(fontSize: 11.5),
              ),
            ),
      ];
}


/// সেটিংসের ভেতরের একটি বিষয়ের পাতা — আলাদা স্ক্রিন, তাই সুইচ/বাছাইয়ের তালিকা ছোট ও পরিষ্কার
class _SettingsSubPage extends StatelessWidget {
  final String title;
  final Listenable tick;
  final List<Widget> Function() childrenBuilder;
  const _SettingsSubPage({required this.title, required this.tick, required this.childrenBuilder});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListenableBuilder(
        listenable: Listenable.merge([appState, tick]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: childrenBuilder(),
        ),
      ),
    );
  }
}


// ---------------- আপডেটের ব্যবধান বাছাই (মিনিট / ঘণ্টা / দিন) ----------------
String _intervalLabel(int min) {
  final ds = appState.digitStyle;
  if (min % 1440 == 0) return '${digits(min ~/ 1440, ds)} দিন';
  if (min % 60 == 0) return '${digits(min ~/ 60, ds)} ঘণ্টা';
  return '${digits(min, ds)} মিনিট';
}

/// তৈরি করা তালিকা থেকে বাছা, বা "নিজে লিখুন" — যেকোনো সংখ্যা + একক (মিনিট/ঘণ্টা/দিন)। ফেরত দেয় মিনিটে।
Future<int?> _pickInterval(BuildContext context, String title, int current) async {
  const presets = [1, 5, 10, 15, 30, 60, 180, 360, 720, 1440];
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final m in presets)
                ChoiceChip(
                  label: Text(_intervalLabel(m)),
                  selected: current == m,
                  onSelected: (_) => Navigator.pop(c, m),
                ),
              ActionChip(
                avatar: const Icon(Icons.edit, size: 18),
                label: const Text('নিজে লিখুন'),
                onPressed: () async {
                  final v = await _customInterval(c, current);
                  if (v != null && c.mounted) Navigator.pop(c, v);
                },
              ),
            ],
          ),
          if (!presets.contains(current))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text('এখন: ${_intervalLabel(current)}'),
            ),
        ],
      ),
    ),
  );
}

Future<int?> _customInterval(BuildContext context, int current) {
  var unit = current % 1440 == 0 ? 2 : (current % 60 == 0 ? 1 : 0); // 0 মিনিট, 1 ঘণ্টা, 2 দিন
  final mul = [1, 60, 1440];
  final ctl = TextEditingController(text: '${current ~/ mul[unit]}');
  return showDialog<int>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setS) => AlertDialog(
        title: const Text('নিজে লিখুন'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'কত', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('মিনিট')),
                ButtonSegment(value: 1, label: Text('ঘণ্টা')),
                ButtonSegment(value: 2, label: Text('দিন')),
              ],
              selected: {unit},
              onSelectionChanged: (v) => setS(() => unit = v.first),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('বাতিল')),
          FilledButton(
            onPressed: () {
              final n = int.tryParse(ctl.text.trim());
              if (n == null || n < 1) return;
              Navigator.pop(c, (n * mul[unit]).clamp(1, 43200).toInt()); // সর্বোচ্চ ৩০ দিন
            },
            child: const Text('ঠিক আছে'),
          ),
        ],
      ),
    ),
  );
}
