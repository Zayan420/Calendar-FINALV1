// "কাউন্টডাউন" ট্যাব — যেকোনো তারিখ (বাংলা/ইংরেজি/আরবি) পর্যন্ত বালুঘড়ির মতো আস্তে আস্তে কমতে থাকা রাউন্ড ইফেক্ট।
// appState.counters-এর সাথেই সংরক্ষিত হয় (বিবিধ → দিন গণনার সাথে একই তালিকা), শুধু বাড়তি ঐচ্ছিক ফিল্ড যোগ করে।
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/edition.dart';
import '../core/names.dart';
import '../services/app_state.dart';

class _Entry {
  final String title, raw;
  final DateTime date;
  final CalKind kind;
  final bool recurring;
  final String emoji;
  final int index;
  const _Entry(this.title, this.raw, this.date, this.kind, this.recurring, this.emoji, this.index);
}

_Entry _parse(String raw, int i) {
  final p = raw.split('|');
  final title = p[0];
  final date = parseYmd(p[1]);
  final ki = p.length > 2 ? (int.tryParse(p[2]) ?? 0) : 0;
  final k0 = CalKind.values[ki < 0 ? 0 : (ki > 2 ? 2 : ki)];
  final kind = (k0 == CalKind.hijri && !showIslamFeatures) ? CalKind.english : k0;
  final recurring = p.length > 3 && p[3] == '1';
  final emoji = p.length > 4 && p[4].isNotEmpty ? p[4] : '📌';
  return _Entry(title, raw, date, kind, recurring, emoji, i);
}

/// পুনরাবৃত্ত (মাসিক) এন্ট্রির জন্য পরবর্তী সংঘটনের তারিখ (আজকের মাস বা পরের মাসে একই দিন)
DateTime _nextOccurrence(DateTime anchorDay, DateTime today) {
  DateTime tryMonth(int y, int m) {
    final last = DateTime.utc(y, m + 1, 0).day;
    return DateTime.utc(y, m, math.min(anchorDay.day, last));
  }

  var d = tryMonth(today.year, today.month);
  if (d.isBefore(today)) d = tryMonth(today.year, today.month + 1);
  return d;
}

class CountdownTab extends StatefulWidget {
  const CountdownTab({super.key});
  @override
  State<CountdownTab> createState() => _CountdownTabState();
}

class _CountdownTabState extends State<CountdownTab> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  AppState get s => appState;

  Future<void> _add() async {
    final title = TextEditingController();
    var date = dayOnly(DateTime.now());
    var kind = CalKind.english;
    var recurring = false;
    var emoji = '📌';
    const emojis = ['📌', '🎂', '💍', '🕯️', '🎉', '🏆', '✈️', '💼', '🎓', '🏠'];
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('নতুন কাউন্টডাউন'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: title, decoration: const InputDecoration(labelText: 'শিরোনাম')),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                      '${digits(date.day, s.digitStyle)}-${digits(date.month, s.digitStyle)}-${digits(date.year, s.digitStyle)}'),
                  trailing: const Icon(Icons.edit_calendar),
                  onTap: () async {
                    final p = await showDatePicker(
                        context: c, initialDate: date, firstDate: DateTime(1990), lastDate: DateTime(2100));
                    if (p != null) set(() => date = dayOnly(p));
                  },
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final k in CalKind.values)
                      if (k != CalKind.hijri || showIslamFeatures)
                        ChoiceChip(
                        label: Text(calTitle(k)),
                        selected: kind == k,
                        onSelected: (_) => set(() => kind = k),
                      ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('প্রতি মাসে পুনরাবৃত্তি (যেমন বেতনের দিন)'),
                  value: recurring,
                  onChanged: (v) => set(() => recurring = v),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final e in emojis)
                      ChoiceChip(
                          label: Text(e, style: const TextStyle(fontSize: 18)),
                          selected: emoji == e,
                          onSelected: (_) => set(() => emoji = e)),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('বাতিল')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('সেভ')),
          ],
        ),
      ),
    );
    if (ok == true && title.text.trim().isNotEmpty) {
      final raw =
          '${title.text.trim().replaceAll('|', ' ')}|${ymd(date)}|${kind.index}|${recurring ? 1 : 0}|$emoji';
      s.counters = [...s.counters, raw];
      await s.save();
    }
    title.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final today = dayOnly(DateTime.now());
        final entries = [for (var i = 0; i < s.counters.length; i++) _parse(s.counters[i], i)];
        return Scaffold(
          appBar: AppBar(title: const Text('কাউন্টডাউন')),
          floatingActionButton: FloatingActionButton(onPressed: _add, child: const Icon(Icons.add)),
          body: entries.isEmpty
              ? const Center(child: Text('+ চেপে একটি কাউন্টডাউন যোগ করুন'))
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.82, crossAxisSpacing: 10, mainAxisSpacing: 10),
                  itemCount: entries.length,
                  itemBuilder: (context, i) => _card(context, entries[i], today),
                ),
        );
      },
    );
  }

  Widget _card(BuildContext context, _Entry e, DateTime today) {
    final cs = Theme.of(context).colorScheme;
    final ds = s.digitsFor(e.kind);
    final target = e.recurring ? _nextOccurrence(e.date, today) : e.date;
    final diff = target.difference(today).inDays;
    final cycle = e.recurring ? DateTime.utc(target.year, target.month + 1, 0).day : 365;
    final progress = (1 - (diff.clamp(0, cycle) / cycle)).toDouble();
    final ymdShown = ymdIn(e.kind, target, s.banglaAdj, s.hijriAdj);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onLongPress: () async {
          final ok = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: Text(e.title),
              content: const Text('এই কাউন্টডাউনটি মুছে ফেলবেন?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('না')),
                FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('মুছুন')),
              ],
            ),
          );
          if (ok == true) {
            s.counters = [...s.counters]..removeAt(e.index);
            await s.save();
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Expanded(
                child: AnimatedBuilder(
                  animation: _ctl,
                  builder: (context, _) => CustomPaint(
                    painter: _SandRing(progress, cs.primary, cs.primaryContainer, _ctl.value),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(e.emoji, style: const TextStyle(fontSize: 20)),
                          Text(digits(ymdShown.d, ds),
                              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: cs.primary)),
                          Text(monthName(e.kind, ymdShown.m),
                              style: TextStyle(fontSize: 11, color: cs.primary), textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(
                diff == 0 ? 'আজই!' : (diff > 0 ? '${digits(diff, ds)} দিন বাকি' : '${digits(-diff, ds)} দিন আগে'),
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// রাউন্ড রিং + পড়তে থাকা বালুকণা — সময় যত কমে, রিং তত ভরে ওঠে
class _SandRing extends CustomPainter {
  final double progress; // ০–১
  final Color fg, bg;
  final double t;
  _SandRing(this.progress, this.fg, this.bg, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = math.min(size.width, size.height) / 2 - 6;
    canvas.drawCircle(c, r, Paint()..color = bg..style = PaintingStyle.stroke..strokeWidth = 7);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = fg
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    // পড়তে থাকা বালুকণা (ইফেক্ট): বাকি অংশের চারপাশে ছোট বিন্দু নিচের দিকে নামছে
    final remain = 1 - progress.clamp(0.0, 1.0);
    if (remain > 0.02) {
      final grains = (remain * 10).clamp(1, 10).round();
      final p = Paint()..color = fg.withAlpha(180);
      for (var i = 0; i < grains; i++) {
        final a = -math.pi / 2 + 2 * math.pi * progress + (i / grains) * 2 * math.pi * remain;
        final wobble = math.sin(2 * math.pi * (t * 2 + i / grains)) * 2;
        final rr = r + wobble;
        canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * rr, 1.6, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SandRing old) => old.progress != progress || old.t != t;
}
