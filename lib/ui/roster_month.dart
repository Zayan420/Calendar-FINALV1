import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../services/app_state.dart';
import 'day_detail.dart';
import 'roster_screen.dart';

/// "ডিউটি" ট্যাব — শুধু ডিউটি রোস্টার: কোন দিন কোন শিফট বা ছুটি
class RosterMonthView extends StatefulWidget {
  const RosterMonthView({super.key});
  @override
  State<RosterMonthView> createState() => _RosterMonthViewState();
}

class _RosterMonthViewState extends State<RosterMonthView> {
  DateTime month = DateTime.utc(DateTime.now().year, DateTime.now().month, 1);

  AppState get s => appState;

  void _shift(int n) => setState(() => month = DateTime.utc(month.year, month.month + n, 1));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final ds = s.digitStyle;
        final r = s.roster;
        final today = dayOnly(DateTime.now());
        final n = DateTime.utc(month.year, month.month + 1, 0).day;
        final lead = (sunIdx(month) - s.weekStart + 7) % 7;
        final total = ((lead + n) / 7).ceil() * 7;

        // মাসের হিসাব: প্রতিটি শিফটে কত দিন
        final counts = <String, int>{};
        for (var d = 1; d <= n; d++) {
          final sh = r.shiftFor(DateTime.utc(month.year, month.month, d));
          if (sh != null) counts[sh.id] = (counts[sh.id] ?? 0) + 1;
        }

        Widget cell(int i) {
          final dayNum = i - lead + 1;
          if (dayNum < 1 || dayNum > n) return const SizedBox();
          final d = DateTime.utc(month.year, month.month, dayNum);
          final sh = r.shiftFor(d);
          final isToday = d == today;
          final c = sh == null ? cs.outline : Color(sh.colorValue);
          final bn = banglaOf(d, s.banglaAdj);
          // বাইরের মার্জিনে বর্ডারের জায়গা রাখা হয়েছে — নির্বাচিত/আজকের রাউন্ড আকার কোথাও কাটে না;
          // শিফটের নাম একটু ওপরে (নিচে বাড়তি প্যাডিং) ও FittedBox-এ — লেখা কাটা পড়ে না।
          return Padding(
            padding: const EdgeInsets.all(2.5),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => showDaySheet(context, d),
              onLongPress: () => pickShiftFor(context, d),
              child: Container(
                decoration: BoxDecoration(
                  color: c.withAlpha(sh != null && sh.isOff ? 45 : 85),
                  borderRadius: BorderRadius.circular(12),
                  border: isToday ? Border.all(color: cs.primary, width: 2.2) : null,
                ),
                padding: const EdgeInsets.fromLTRB(2, 5, 2, 9),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(digits(dayNum, ds),
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: cs.onSurface)),
                      Text(digits(bn.d, ds), style: TextStyle(fontSize: 9, color: cs.onSurfaceVariant)),
                      const SizedBox(height: 2),
                      Text(sh?.name ?? '—',
                          maxLines: 1,
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: s.tc('duty') ?? c)),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: GestureDetector(
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -300) _shift(1);
                if (v > 300) _shift(-1);
              },
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
                    child: Row(
                      children: [
                        IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _shift(-1)),
                        Expanded(
                          child: Column(
                            children: [
                              Text('${uiMonth(month.month)} ${digits(month.year, ds)}',
                                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: cs.primary)),
                              Text('ডিউটি রোস্টার — ${r.name}', style: Theme.of(context).textTheme.labelMedium),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'আজ',
                          icon: const Icon(Icons.today),
                          onPressed: () => setState(
                              () => month = DateTime.utc(DateTime.now().year, DateTime.now().month, 1)),
                        ),
                        IconButton(
                          tooltip: 'রোস্টার সম্পাদনা',
                          icon: const Icon(Icons.edit_calendar),
                          onPressed: () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => const RosterScreen())),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.fromLTRB(8, 8, 8, 4),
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
                              child: Text(wdShort(CalKind.bangla, (s.weekStart + i) % 7),
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: s.weekend.contains((s.weekStart + i) % 7)
                                          ? Color(s.colors['weekend']!)
                                          : cs.primary)),
                            ),
                          ),
                      ],
                    ),
                  ),
                  GridView.count(
                    crossAxisCount: 7,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 0.74,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    mainAxisSpacing: 0,
                    crossAxisSpacing: 0,
                    children: [for (var i = 0; i < total; i++) cell(i)],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 8,
                      children: [
                        for (final sh in r.shifts.values)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                    color: Color(sh.colorValue), borderRadius: BorderRadius.circular(4)),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                  '${sh.name}${sh.isOff ? '' : ' (${fmtMin(sh.startMin, ds)}–${fmtMin(sh.endMin, ds)})'}'
                                  ' — ${digits(counts[sh.id] ?? 0, ds)} দিন',
                                  style: const TextStyle(fontSize: 12.5)),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Text('তারিখে ট্যাপ করলে বিবরণ, চেপে ধরলে সেদিনের শিফট বদল। বাঁ-ডানে সোয়াইপ করে মাস বদলান।',
                        style: TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
