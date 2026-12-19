// ফোকাস: পোমোডোরো টাইমার ও স্টপওয়াচ (সাদা-শব্দ/অডিও নেই)
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/cal.dart';
import '../services/app_state.dart';
import '../services/store.dart';

class FocusTab extends StatefulWidget {
  const FocusTab({super.key});
  @override
  State<FocusTab> createState() => _FocusTabState();
}

class _FocusTabState extends State<FocusTab> {
  bool stopwatchMode = false;
  // পোমোডোরো
  List<int> mins = [25, 5, 15];
  int mode = 0;
  int left = 25 * 60;
  bool running = false;
  int doneToday = 0;
  Timer? _t;
  // স্টপওয়াচ
  final sw = Stopwatch();
  final laps = <Duration>[];

  static const names = ['ফোকাস', 'ছোট বিরতি', 'লম্বা বিরতি'];

  @override
  void initState() {
    super.initState();
    final raw = store.read('pomo', [25, 5, 15]);
    if (raw is List && raw.length == 3) mins = raw.map((e) => (e as num).toInt()).toList();
    left = mins[0] * 60;
  }

  @override
  void dispose() {
    _t?.cancel();
    _swTimer?.cancel();
    super.dispose();
  }

  void _startStop() {
    if (running) {
      _t?.cancel();
      setState(() => running = false);
      return;
    }
    setState(() => running = true);
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (left <= 1) {
        _t?.cancel();
        HapticFeedback.heavyImpact();
        setState(() {
          running = false;
          if (mode == 0) {
            doneToday++;
            mode = doneToday % 4 == 0 ? 2 : 1;
          } else {
            mode = 0;
          }
          left = mins[mode] * 60;
        });
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('সময় শেষ! এবার: ${names[mode]}')));
        }
      } else {
        setState(() => left--);
      }
    });
  }

  void _setMode(int m) {
    _t?.cancel();
    setState(() {
      mode = m;
      running = false;
      left = mins[m] * 60;
    });
  }

  void _adjust(int delta) {
    if (running) return;
    setState(() {
      mins[mode] = (mins[mode] + delta).clamp(1, 120).toInt();
      left = mins[mode] * 60;
    });
    store.write('pomo', mins);
  }

  String _mmss(int sec) =>
      '${(sec ~/ 60).toString().padLeft(2, '0')}:${(sec % 60).toString().padLeft(2, '0')}';

  String _sw(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    final c = ((d.inMilliseconds % 1000) ~/ 10).toString().padLeft(2, '0');
    return '$m:$s.$c';
  }

  Timer? _swTimer;

  void _swToggle() {
    if (sw.isRunning) {
      sw.stop();
      _swTimer?.cancel();
    } else {
      sw.start();
      _swTimer?.cancel();
      _swTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
        if (mounted) setState(() {});
      });
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ds = appState.digitsFor(CalKind.english);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 30),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text('ফোকাস',
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: cs.primary)),
                  ),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: false, label: Text('Pomodoro')),
                      ButtonSegment(value: true, label: Text('Stopwatch')),
                    ],
                    selected: {stopwatchMode},
                    onSelectionChanged: (v) => setState(() => stopwatchMode = v.first),
                  ),
                ],
              ),
            ),
            if (!stopwatchMode) ..._pomodoro(cs, ds) else ..._stopwatch(cs),
          ],
        ),
      ),
    );
  }

  List<Widget> _pomodoro(ColorScheme cs, DigitStyle ds) {
    final total = mins[mode] * 60;
    return [
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          for (var i = 0; i < 3; i++)
            ChoiceChip(label: Text(names[i]), selected: mode == i, onSelected: (_) => _setMode(i)),
        ],
      ),
      const SizedBox(height: 18),
      Center(
        child: SizedBox(
          width: 250,
          height: 250,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 250,
                height: 250,
                child: CircularProgressIndicator(
                  value: total == 0 ? 0 : 1 - left / total,
                  strokeWidth: 12,
                  strokeCap: StrokeCap.round,
                  backgroundColor: cs.primaryContainer,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(digits(_mmss(left), ds), style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w300)),
                  Text(names[mode], style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700)),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton.filledTonal(onPressed: () => _adjust(-5), icon: const Icon(Icons.remove)),
          const SizedBox(width: 14),
          FilledButton.icon(
            onPressed: _startStop,
            icon: Icon(running ? Icons.pause : Icons.play_arrow),
            label: Text(running ? 'থামান' : 'শুরু'),
            style: FilledButton.styleFrom(minimumSize: const Size(140, 50)),
          ),
          const SizedBox(width: 14),
          IconButton.filledTonal(onPressed: () => _adjust(5), icon: const Icon(Icons.add)),
        ],
      ),
      TextButton(onPressed: () => _setMode(mode), child: const Text('রিসেট')),
      Center(child: Text('আজ সম্পন্ন ফোকাস: ${digits(doneToday, ds)} 🍅', style: const TextStyle(fontSize: 14))),
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text('+/− বোতামে বর্তমান ধরনের সময় ৫ মিনিট করে বদলান (টাইমার বন্ধ থাকলে)।', style: TextStyle(fontSize: 11.5)),
      ),
    ];
  }

  List<Widget> _stopwatch(ColorScheme cs) {
    return [
      const SizedBox(height: 30),
      Center(child: Text(_sw(sw.elapsed), style: const TextStyle(fontSize: 58, fontWeight: FontWeight.w300))),
      const SizedBox(height: 20),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          OutlinedButton(
            onPressed: () {
              if (sw.isRunning) {
                laps.insert(0, sw.elapsed);
              } else {
                sw.reset();
                laps.clear();
              }
              setState(() {});
            },
            child: Text(sw.isRunning ? 'ল্যাপ' : 'রিসেট'),
          ),
          const SizedBox(width: 16),
          FilledButton(
            onPressed: _swToggle,
            style: FilledButton.styleFrom(minimumSize: const Size(130, 48)),
            child: Text(sw.isRunning ? 'থামান' : 'শুরু'),
          ),
        ],
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < laps.length; i++)
        ListTile(
          dense: true,
          leading: Text('#${laps.length - i}'),
          title: Text(_sw(laps[i])),
        ),
    ];
  }
}
