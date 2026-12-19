import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/edition.dart';
import 'app_icons.dart';
import 'duo_icons.dart';
import 'holiday_screen.dart';
import 'panchang_screen.dart';
import 'sky_effects.dart';
import 'tide_screen.dart';
import 'tools.dart';
import 'weather_screen.dart';
import 'widgets.dart';

/// বিবিধ — তথ্য ও উপযোগিতা
class MiscScreen extends StatelessWidget {
  const MiscScreen({super.key});

  static const _emoji = <String, String>{'timeDiff': '⏱️'};

  void _open(BuildContext c, Widget w) =>
      Navigator.push(c, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Widget tile(String icon, String label, Widget page) => InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _open(context, page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
                            // সব আইকন একই ধাঁচের (তারিখ পার্থক্য/সরকারি ছুটির মতো স্কুইর্কল-টাইল, অ্যানিমেটেড)
              if (AppIcon.has(icon))
                AppIcon(icon, size: 62, animate: true)
              else if (DuoCircleIcon.has(icon))
                DuoCircleIcon(icon, size: 62)
              else
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [accentForText(icon).withAlpha(70), accentForText(icon).withAlpha(150)],
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(_emoji[icon] ?? '•', style: const TextStyle(fontSize: 28)),
                ),
              const SizedBox(height: 8),
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: accentForText(icon), fontWeight: FontWeight.w800, fontSize: 13)),
            ],
          ),
        );

    // প্রতি সারিতে ৪টি; অসম্পূর্ণ সারি (৩টি বা ১টি) মাঝ বরাবর বসে, নতুন আইকন যোগ হলে দুই পাশে বাড়ে
    Widget grid(List<Widget> items) => LayoutBuilder(
          builder: (context, box) {
            const perRow = 4;
            final cellW = (box.maxWidth - 24) / perRow;
            final cellH = cellW / 0.78;
            final rows = <Widget>[];
            for (var i = 0; i < items.length; i += perRow) {
              final chunk = items.sublist(i, math.min(i + perRow, items.length));
              rows.add(Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [for (final w in chunk) SizedBox(width: cellW, height: cellH, child: w)],
                ),
              ));
            }
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(children: rows),
            );
          },
        );

    Widget title(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 14),
          child: Text(t,
              textAlign: TextAlign.center,
              style: TextStyle(color: cs.primary, fontSize: 24, fontWeight: FontWeight.w800)),
        );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text('বিবিধ',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cs.primary, fontSize: 30, fontWeight: FontWeight.w800)),
            ),
            title('তথ্য'),
            grid([
              tile('holiday', 'সরকারি ছুটি', const HolidayScreen()),
              tile('weatherLocation', 'আবহাওয়া (অবস্থান)', const WeatherScreen()),
              tile('tide', 'জোয়ার ভাটা', const TideScreen()),
            ]),
            title('পঞ্জিকা ও আকাশ'),
            grid([
              if (showTithiFeatures) tile('panjika', 'পঞ্জিকা', const PanchangScreen()),
              tile('eclipse', 'সূর্য ও চন্দ্রগ্রহণ', const EclipseScreen()),
              tile('seasons', 'ছয় ঋতু', const SeasonScreen()),
              tile('sky', 'আকাশ ইফেক্ট', const SkyPreviewScreen()),
            ]),
            title('বিবিধ উপযোগিতা'),
            grid([
              tile('age', 'বয়স গণনা', const AgeScreen()),
              tile('dateDiff', 'তারিখ পার্থক্য', const DateDiffScreen()),
              tile('timeDiff', 'সময় পার্থক্য', const TimeDiffScreen()),
              tile('dayCounter', 'দিন গণনা', const DayCounterScreen()),
              if (showIslamFeatures) tile('compass', 'দিক নির্ণয় (কিবলা)', const QiblaScreen()),
            ]),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
