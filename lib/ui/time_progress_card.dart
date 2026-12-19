// "এখন চলছে" কার্ড (এক নজরে): এখন যে সময়টা চলছে তার নাম, শুরু-শেষ, প্রোগ্রেস বার ও বাকি সময়।
// সময় এগোলে ধাপে ধাপে নিজে বদলায়, বদলের সময় অ্যানিমেশন চলে:
//   ফরজ নামায • নফল নামায (তাহাজ্জুদ, ইশরাক, চাশত, যাওয়াল, আউয়াবীন) • সূর্য উঠছে • দুপুর • সূর্য ডুবছে (নামায নিষিদ্ধ সময়)
//   • সাহরির সময় • ইফতারের সময়।
// একসাথে একাধিক চললে অগ্রাধিকার: নিষিদ্ধ সময় > ইফতার > সাহরি > ফরজ > নফল। কিছুই না চললে পরেরটা "আসন্ন" হিসেবে দেখায়।
import 'dart:async';
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/nafl.dart';
import '../core/prayer.dart';
import '../services/app_state.dart';

class _Win {
  final String name;
  final DateTime a, b;
  final int prio; // বড় = অগ্রাধিকার বেশি
  final bool forbidden;
  const _Win(this.name, this.a, this.b, this.prio, {this.forbidden = false});
}

DateTime _m(DateTime t, int mins) => t.add(Duration(minutes: mins));

List<_Win> _windows(PrayerDay p, DateTime nextFajr) {
  final w = <_Win>[];
  // ফরজ
  for (final s in fardSlots(p, nextFajr)) {
    w.add(_Win(s.name, s.start!, s.end!, 2));
  }
  // নফল
  final nightMin = nextFajr.difference(p.isha).inMinutes;
  w.add(_Win('তাহাজ্জুদের সময়', _m(p.isha, (nightMin * 2 / 3).round()), _m(nextFajr, -5), 1));
  for (final s in naflSlots(p)) {
    switch (s.key) {
      case 'ishraq':
      case 'chasht':
        w.add(_Win(s.name, s.start!, s.end!, 1));
      case 'awwabin':
        w.add(_Win(s.name, s.start!, s.end!, 1));
      case 'zawal':
        w.add(_Win(s.name, s.start!, _m(p.asr, -1), 1));
      default:
        break;
    }
  }
  // নিষিদ্ধ সময়
  for (final s in forbiddenSlots(p)) {
    final label = switch (s.key) {
      'f_sunrise' => 'সূর্য উঠছে',
      'f_noon' => 'দুপুর',
      'f_sunset' => 'সূর্য ডুবছে',
      _ => s.name,
    };
    w.add(_Win(label, s.start!, s.end!, 5, forbidden: true));
  }
  // সাহরি ও ইফতার
  w.add(_Win('সাহরির সময়', _m(nextFajr, -60), _m(nextFajr, -5), 3));
  w.add(_Win('ইফতারের সময়', p.maghrib, _m(p.maghrib, 10), 4));
  return w;
}

class TimeProgressCard extends StatefulWidget {
  const TimeProgressCard({super.key});
  @override
  State<TimeProgressCard> createState() => _TimeProgressCardState();
}

class _TimeProgressCardState extends State<TimeProgressCard> with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _loop.dispose();
    super.dispose();
  }

  String _hm(DateTime t, DigitStyle ds) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '${digits(h.toString().padLeft(2, '0'), ds)}:${digits(t.minute.toString().padLeft(2, '0'), ds)}';
  }

  String _left(int mins, DigitStyle ds) {
    final m = mins < 0 ? 0 : mins;
    if (m >= 60) {
      final r = m % 60;
      return r == 0 ? '${digits(m ~/ 60, ds)} ঘণ্টা' : '${digits(m ~/ 60, ds)} ঘণ্টা ${digits(r, ds)} মিনিট';
    }
    return '${digits(m, ds)} মিনিট';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: appState, builder: (c, _) => _body(c));

  Widget _body(BuildContext context) {
    final s = appState;
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ds = s.digitStyle;
    final now = s.nowAtPlace();
    final today = dayOnly(DateTime.now());
    final y = s.prayerOn(addDays(today, -1));
    final p = s.prayerOn(today);
    final t1 = s.prayerOn(addDays(today, 1));
    final t2 = s.prayerOn(addDays(today, 2));
    final all = [..._windows(y, p.fajr), ..._windows(p, t1.fajr), ..._windows(t1, t2.fajr)];

    // এখন চলছে এমনগুলোর মধ্যে অগ্রাধিকার (সমান হলে যেটা পরে শুরু হয়েছে)
    _Win? run;
    for (final x in all) {
      if (!now.isBefore(x.a) && now.isBefore(x.b)) {
        if (run == null || x.prio > run.prio || (x.prio == run.prio && x.a.isAfter(run.a))) run = x;
      }
    }
    _Win? up;
    if (run == null) {
      for (final x in all) {
        if (x.a.isAfter(now) && (up == null || x.a.isBefore(up.a))) up = x;
      }
    }
    final cur = run ?? up;
    if (cur == null) return const SizedBox.shrink();
    final running = run != null;
    final total = cur.b.difference(cur.a).inSeconds <= 0 ? 1 : cur.b.difference(cur.a).inSeconds;
    final prog = running ? (now.difference(cur.a).inSeconds / total).clamp(0.0, 1.0).toDouble() : 0.0;
    final remain = running ? cur.b.difference(now).inMinutes + 1 : cur.a.difference(now).inMinutes + 1;
    final right = running ? '${_left(remain, ds)} বাকি' : '${_left(remain, ds)} পরে শুরু';

    final ink = dark ? cs.onSurface : const Color(0xFF2F5B4E);
    final panel = dark ? cs.surfaceContainerHigh : const Color(0xFFEFF3F6);
    final good = cur.forbidden ? const Color(0xFFD32F2F) : const Color(0xFF1E9E34);
    final statusColor = running ? good : const Color(0xFFD98A0B);
    final statusText = running ? (cur.forbidden ? 'নিষিদ্ধ সময় চলছে' : 'চলমান') : 'আসন্ন';

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: double.infinity,
        color: panel,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 550),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero).animate(anim),
              child: child,
            ),
          ),
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topLeft,
            children: [...previous, if (current != null) current],
          ),
          child: Column(
            key: ValueKey('${cur.name}-${cur.a.toIso8601String()}-$running'),
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(cur.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: cur.forbidden ? good : ink)),
                  ),
                  const SizedBox(width: 8),
                  Text('${_hm(cur.a, ds)} - ${_hm(cur.b, ds)}',
                      style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: ink)),
                ],
              ),
              const SizedBox(height: 14),
              _Bar(loop: _loop, value: prog, dark: dark, red: cur.forbidden),
              const SizedBox(height: 14),
              Row(
                children: [
                  _Pulse(loop: _loop, color: statusColor),
                  const SizedBox(width: 10),
                  Text(statusText, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: statusColor)),
                  const Spacer(),
                  Text(right, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: ink)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// প্রোগ্রেস বার: আগের মান থেকে নতুন মানে ধীরে ভরে, ওপর দিয়ে ঝিলিক চলে
class _Bar extends StatelessWidget {
  final Animation<double> loop;
  final double value;
  final bool dark, red;
  const _Bar({required this.loop, required this.value, required this.dark, required this.red});

  @override
  Widget build(BuildContext context) {
    final c1 = red ? const Color(0xFFE53935) : const Color(0xFF00C400);
    final c2 = red ? const Color(0xFFB71C1C) : const Color(0xFF1A8A33);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => AnimatedBuilder(
        animation: loop,
        builder: (context, _) => LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final fw = w * v;
            return ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 14,
                width: w,
                child: Stack(
                  children: [
                    Positioned.fill(child: ColoredBox(color: dark ? Colors.white.withAlpha(30) : const Color(0xFFE2E3E4))),
                    if (fw > 0)
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: fw,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [c1, c2]))),
                              ),
                              Positioned(
                                top: 0,
                                bottom: 0,
                                left: (fw + 56) * loop.value - 56,
                                width: 56,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [Colors.white.withAlpha(0), Colors.white.withAlpha(90), Colors.white.withAlpha(0)],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// স্পন্দিত বিন্দু
class _Pulse extends StatelessWidget {
  final Animation<double> loop;
  final Color color;
  const _Pulse({required this.loop, required this.color});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: loop,
      builder: (context, _) {
        const k = 1.0;
        final ph = (loop.value * 4) % 1.0; // ৮ সেকেন্ডে ৪ স্পন্দন
        final e = ph < 0.5 ? ph * 2 : (1 - ph) * 2;
        return SizedBox(
          width: 22,
          height: 22,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 12 + 10 * e * k,
                height: 12 + 10 * e * k,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color.withAlpha((70 * (1 - e)).round() + 14)),
              ),
              Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
            ],
          ),
        );
      },
    );
  }
}
