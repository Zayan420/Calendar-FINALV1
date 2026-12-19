import 'dart:async';
import 'services/refresh_rate.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/app_state.dart';
import 'services/location_service.dart';
import 'services/motion_service.dart';
import 'services/notifier.dart';
import 'services/weather_service.dart';
import 'core/bundled_fonts.dart';
import 'core/i18n.dart';
import 'core/edition.dart';
import 'ui/shell.dart';

class _ResumeHook with WidgetsBindingObserver {
  final void Function() onResume;
  _ResumeHook(this.onResume);
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) onResume();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appState.init();
  await notifier.init();
  refreshRate.set(appState.refreshHz); // সেভ করা রিফ্রেশ রেট চালুর সময় প্রয়োগ

  // ডাটা বদলালে রিমাইন্ডার নতুন করে সাজানো (একটু অপেক্ষা করে, বারবার নয়)
  Timer? debounce;
  void refresh() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 800), () {
      notifier.rescheduleAll(appState);
    });
  }

  appState.onChanged = refresh;
  refresh();

  // স্বয়ংক্রিয় লোকেশন: প্রথমবার (এই সংস্করণে) GPS লোকেশন চালু করা হয় — আর হাতে বেছে নিতে হয় না।
  // পরে নিজে কোনো শহর বেছে নিলে সেটাই থাকে (GPS বন্ধ হয়)।
  var firstAuto = false;
  if (!appState.autoLocDone) {
    appState.autoLocDone = true;
    appState.useGps = true;
    firstAuto = true;
    await appState.save();
  }

  // সব কিছু নতুন করে আনা: তারিখ-সময় (UI), লোকেশন, আবহাওয়া, নামাজ-অ্যালার্ম
  void refreshAll() {
    appState.refreshUi(); // তারিখ/সময় নতুন করে আঁকা (মধ্যরাত পেরোলে বা অ্যাপে ফিরলে)
    if (appState.useGps) {
      locationService.refresh(appState);
      if (!locationService.backgroundRunning) locationService.startBackground(appState);
    }
    weatherService.refresh(appState, force: true);
    refresh();
  }

  // অ্যাপে ফিরলেই সব আপডেট (ব্যাকগ্রাউন্ড থেকে খুললে নিজে থেকে নতুন তথ্য)
  WidgetsBinding.instance.addObserver(_ResumeHook(refreshAll));

  // প্রসেস বেঁচে থাকলে (ব্যাকগ্রাউন্ড সার্ভিস চালু থাকলে অ্যাপ বন্ধ দেখালেও): প্রতি মিনিটে সময়-তারিখ UI;
  // লোকেশন ও আবহাওয়া সেটিংসে বাছা ব্যবধান (মিনিট/ঘণ্টা/দিন) অনুযায়ী; দিন বদলালে (মধ্যরাত) সব কিছু ও অ্যালার্ম নতুন করে সাজানো
  var lastDay = DateTime.now().day;
  var ticks = 0;
  var lastLoc = DateTime.now();
  var lastWx = DateTime.now();
  Timer.periodic(const Duration(minutes: 1), (_) {
    ticks++;
    final now = DateTime.now();
    if (now.day != lastDay) {
      lastDay = now.day;
      lastLoc = lastWx = now;
      refreshAll();
      return;
    }
    appState.refreshUi();
    // একটু আগে (৩০ সেকেন্ড) ধরে নেওয়া হয় যাতে মিনিটের টিক-এর হেরফেরে এক টিক দেরি না হয়
    if (appState.useGps && now.difference(lastLoc).inSeconds >= appState.locIntervalMin * 60 - 30) {
      lastLoc = now;
      locationService.refresh(appState);
    }
    if (now.difference(lastWx).inSeconds >= appState.weatherIntervalMin * 60 - 30) {
      lastWx = now;
      weatherService.refresh(appState, force: true);
    }
    if (ticks % 60 == 0) refresh(); // প্রতি ঘণ্টায় অ্যালার্মের ৭ দিনের সীমা এগিয়ে আনা
  });

  // লোকেশন ও আবহাওয়া (অ্যাপ চালুর সময় + নেটওয়ার্ক/GPS বদলালে)
  weatherService.loadCache(appState).then((_) => weatherService.refresh(appState));
  locationService.startListening(appState);
  motionService.start();
  if (appState.useGps) {
    await locationService.refresh(appState, askPermission: firstAuto);
    locationService.startBackground(appState); // ফোরগ্রাউন্ড সার্ভিস — অ্যাপ বন্ধ দেখালেও চলতে থাকে
  }

  runApp(const MyApp());
}

/// Google Font-এর ফ্যামিলি নাম (ডাউনলোড শুরু হয়; অফলাইনে প্রথমবার ব্যর্থ হলে null)
String? _family(String name) {
  if (name == 'system' || name.isEmpty) return null;
  if (bundledFonts.contains(name)) return name; // অ্যাপে বাঁধা ফন্ট — ডাউনলোড লাগে না
  try {
    return GoogleFonts.getFont(name).fontFamily;
  } catch (_) {
    return null;
  }
}

/// অ্যাপের সাজ (material/ios/oneui/glass) অনুযায়ী আকৃতি, ছায়া, ট্রানজিশন
ThemeData buildTheme(Brightness b) {
  final seed = Color(appState.seasonTheme ? appState.currentSeason.seed : appState.seedColor);
  final style = appState.uiStyle;
  // vibrant: বীজ-রঙ থেকে আরও উজ্জ্বল/রঙিন স্কিম (আগের চেয়ে কম ধূসর-সাদা)
  final base = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: b, dynamicSchemeVariant: DynamicSchemeVariant.vibrant),
    useMaterial3: true,
  );
  final en = _family(appState.fontEn);
  final fallback = <String>[
    if (_family(appState.fontBn) != null) _family(appState.fontBn)!,
    if (showIslamFeatures && _family(appState.fontAr) != null) _family(appState.fontAr)!,
  ];
  final cs = base.colorScheme;

  late final PageTransitionsTheme transitions;
  late final double cardRadius;
  late final double cardElevation;
  late final CardThemeData cardTheme;
  late final AppBarTheme appBar;
  late final NavigationBarThemeData navBar;

  switch (style) {
    case 'ios':
      // আইফোনের মতো: সমতল, খুব বেশি গোলাকার কার্ড, ডান থেকে বাম স্লাইড ট্রানজিশন, ছায়া নেই
      transitions = const PageTransitionsTheme(builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      });
      cardRadius = 20;
      cardElevation = 0;
      cardTheme = CardThemeData(
        elevation: 0,
        color: cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
      );
      appBar = AppBarTheme(
          centerTitle: true, scrolledUnderElevation: 0, backgroundColor: cs.surface, surfaceTintColor: Colors.transparent);
      navBar = NavigationBarThemeData(
          elevation: 0, backgroundColor: cs.surface, indicatorShape: const StadiumBorder());
      break;
    case 'oneui':
      // Samsung One UI-র মতো: বড়, বেশি গোলাকার কার্ড, বড় বাম-ঘেঁষা শিরোনাম, নরম টোনাল পৃষ্ঠ
      transitions = const PageTransitionsTheme(builders: {
        TargetPlatform.android: ZoomPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      });
      cardRadius = 26;
      cardElevation = 0;
      cardTheme = CardThemeData(
        elevation: 0,
        color: cs.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
      );
      appBar = AppBarTheme(
          centerTitle: false,
          titleTextStyle: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: cs.onSurface),
          scrolledUnderElevation: 0,
          backgroundColor: cs.surface,
          surfaceTintColor: Colors.transparent);
      navBar = NavigationBarThemeData(
          elevation: 0, height: 72, backgroundColor: cs.surfaceContainer, indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)));
      break;
    case 'glass':
      // স্বচ্ছ, আধা-ভাসমান কার্ড — আসল ঝাপসা (blur) ইফেক্ট ড্যাশবোর্ড হেডার ও কার্ডে BackdropFilter দিয়ে
      transitions = const PageTransitionsTheme(builders: {
        TargetPlatform.android: ZoomPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      });
      cardRadius = 22;
      cardElevation = 0;
      cardTheme = CardThemeData(
        elevation: 0,
        color: cs.surface.withAlpha(150),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: cs.outlineVariant.withAlpha(120)),
        ),
      );
      appBar = AppBarTheme(
          centerTitle: true,
          scrolledUnderElevation: 0,
          backgroundColor: cs.surface.withAlpha(140),
          surfaceTintColor: Colors.transparent);
      navBar = NavigationBarThemeData(elevation: 0, backgroundColor: cs.surfaceContainer.withAlpha(170));
      break;
    default: // material
      transitions = const PageTransitionsTheme(builders: {
        TargetPlatform.android: ZoomPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      });
      cardRadius = 16;
      cardElevation = 1;
      cardTheme = CardThemeData(
        elevation: cardElevation,
        color: Color.alphaBlend(cs.primary.withAlpha(b == Brightness.dark ? 34 : 20), cs.surfaceContainerLow),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: cs.primary.withAlpha(40)),
        ),
      );
      appBar = AppBarTheme(
        centerTitle: true,
        scrolledUnderElevation: 0,
        backgroundColor: cs.primaryContainer,
        foregroundColor: cs.onPrimaryContainer,
        surfaceTintColor: Colors.transparent,
      );
      navBar = NavigationBarThemeData(
        backgroundColor: Color.alphaBlend(cs.primary.withAlpha(24), cs.surfaceContainer),
        indicatorColor: cs.primary.withAlpha(70),
      );
  }

  return base.copyWith(
    pageTransitionsTheme: transitions,
    cardTheme: cardTheme,
    appBarTheme: appBar,
    navigationBarTheme: navBar,
    listTileTheme: ListTileThemeData(iconColor: cs.primary),
    chipTheme: ChipThemeData(
      selectedColor: cs.primaryContainer,
      side: BorderSide(color: cs.primary.withAlpha(60)),
    ),
    dividerTheme: DividerThemeData(color: cs.primary.withAlpha(40)),
    textTheme: base.textTheme.apply(fontFamily: en, fontFamilyFallback: fallback),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: en, fontFamilyFallback: fallback),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          title: isSingleFaithEdition ? '${tr('app_title')} ${editionLabel()}' : tr('app_title'),
          debugShowCheckedModeBanner: false,
          locale: Locale(appState.appLang == 'ar' ? 'en' : appState.appLang), // আরবির জন্য আলাদা Material লোকালাইজেশন নেই
          supportedLocales: const [Locale('bn'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          themeMode: appState.themeMode,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          home: const Shell(),
        );
      },
    );
  }
}
