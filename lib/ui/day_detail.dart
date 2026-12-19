import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../core/edition.dart';
import '../core/holidays.dart';
import '../core/hindu.dart';
import '../core/moon.dart';
import '../core/panchang.dart';
import '../models/event.dart';
import '../services/app_state.dart';
import 'event_editor.dart';
import 'moon_icon.dart';
import 'roster_screen.dart';
import 'widgets.dart';

/// নির্বাচিত দিনের বিস্তারিত: তিন তারিখ, তিথি, ছুটি, ডিউটি, ইভেন্ট
class DayDetailCard extends StatelessWidget {
  final DateTime date;
  const DayDetailCard({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    final s = appState;
    final ds = s.digitStyle;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final i = s.info(date);
    final tn = s.tithiOn(date);
    final hd = showTithiFeatures ? s.hinduDay(date) : null;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${uiWd(sunIdx(date))}, ${digits(date.day, ds)} ${uiMonth(date.month)} ${digits(date.year, ds)}',
                    style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                MoonIcon(elong: s.elongOn(date), size: 26),
              ],
            ),
            if (showIslamFeatures && s.showArabicDay)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(arabicDayName(sunIdx(date)),
                    style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600)),
              ),
            const SizedBox(height: 4),
            Text('${digits(i.bn.d, s.digitsFor(CalKind.bangla))} ${monthName(CalKind.bangla, i.bn.m)} ${digits(i.bn.y, s.digitsFor(CalKind.bangla))} ${eraName(CalKind.bangla)}',
                style: TextStyle(color: cs.secondary)),
            if (showIslamFeatures)
              Text('${digits(i.hj.d, s.digitsFor(CalKind.hijri))} ${monthName(CalKind.hijri, i.hj.m)} ${digits(i.hj.y, s.digitsFor(CalKind.hijri))} ${eraName(CalKind.hijri)}',
                  style: TextStyle(color: cs.tertiary)),
            if (hd != null)
              Text(hd.summary, style: TextStyle(color: cs.onSurfaceVariant)),
            if (hd != null)
              Text('${weekdayNames[sunIdx(date)]} • ${weekdayDeva[sunIdx(date)]} • চন্দ্র রাশি ${rashiNames[hd.moonRashi]}',
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
            if (s.showPanchang && showTithiFeatures)
              Text(panchangLine(s.sunriseInstant(date)),
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
            if (i.weekend && !i.holidays.any((h) => h.off))
              const Padding(padding: EdgeInsets.only(top: 6), child: Text('সাপ্তাহিক ছুটি')),
            if (hd != null)
              for (final o in hd.others)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Text(o.emoji, style: const TextStyle(fontSize: 22)),
                  title: Text(o.title),
                  subtitle: Text(o.note.isEmpty ? (o.kind == 'vrata' ? 'তিথি-ব্রত' : 'পালনীয় দিন') : o.note),
                ),
            for (final h in i.holidays)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(h.off ? Icons.celebration : Icons.auto_awesome,
                    color: Color(s.colorOfType(h.type))),
                title: Text(h.name),
                subtitle: Text(h.note.isEmpty
                    ? holidayTypeNames[h.type] ?? ''
                    : '${holidayTypeNames[h.type]} • ${h.note}'),
              ),
            if (i.shift != null || i.spill != null) const Divider(),
            if (i.spill != null)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: ColorDot(i.spill!.colorValue),
                title: Text('গতরাতের ${i.spill!.name} শিফট ${fmtMin(i.spill!.endMin, ds)}-এ শেষ'),
              ),
            if (i.shift != null)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: ColorDot(i.shift!.colorValue),
                title: Text(i.shift!.isOff
                    ? 'ডিউটি: ${i.shift!.name}'
                    : 'ডিউটি: ${i.shift!.name} (${fmtMin(i.shift!.startMin, ds)}–${fmtMin(i.shift!.endMin, ds)})'),
                trailing: TextButton(
                  onPressed: () => pickShiftFor(context, date),
                  child: const Text('বদলান'),
                ),
              ),
            if (i.events.isNotEmpty) const Divider(),
            for (final e in i.events)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: ColorDot(e.color, size: 16),
                title: Text(e.title),
                subtitle: Text(e.allDay
                    ? 'সারাদিন'
                    : '${fmtMin(e.startMin, ds)}–${fmtMin(e.endMin, ds)}${e.repeat == Repeat.none ? '' : ' • ${repeatNames[e.repeat]}'}'),
                onTap: () => openEventEditor(context, date: date, event: e),
              ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => openEventEditor(context, date: date),
                icon: const Icon(Icons.add),
                label: const Text('ইভেন্ট যোগ করুন'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "আজ" — নিচের শিট হিসেবে দেখানো
void showDaySheet(BuildContext context, DateTime date) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (c, sc) => ListView(controller: sc, children: [DayDetailCard(date: date)]),
    ),
  );
}
