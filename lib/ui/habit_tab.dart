// অভ্যাস ট্র্যাকার: প্রতিদিনের চেক-ইন, লক্ষ্য (যেমন ৩ কাপ পানি), ধারাবাহিক দিন ও মোট দিন
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../services/app_state.dart';
import '../services/store.dart';

class Habit {
  String id, name, emoji, unit;
  int color, goal;
  Map<String, int> log;
  Habit(this.id, this.name, this.emoji, this.color, {this.goal = 1, this.unit = '', Map<String, int>? log})
      : log = log ?? {};

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'emoji': emoji, 'unit': unit, 'color': color, 'goal': goal, 'log': log};

  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
        j['id'],
        j['name'],
        j['emoji'] ?? '✅',
        j['color'] ?? 0xFF26A69A,
        goal: j['goal'] ?? 1,
        unit: j['unit'] ?? '',
        log: Map<String, int>.from((j['log'] ?? {}) as Map),
      );
}

String _k(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _emojis = ['😊', '💧', '🍞', '🍌', '🌞', '😴', '📖', '📚', '🏋️', '🧘', '🚶', '🏃', '🥗', '🚭', '🕌', '📿', '✍️', '🧹', '💊', '🎧', '🌱', '💰', '🙏', '🥛', '🛏️'];  // ২৫টি = ৫×৫ গ্রিড
const _colors = [0xFF26A69A, 0xFF7E57C2, 0xFFEF5350, 0xFFFFB300, 0xFF42A5F5, 0xFF66BB6A, 0xFFEC407A, 0xFFFF7043, 0xFF5C6BC0, 0xFF8D6E63]; // ১০টি = ৫×২ গ্রিড

class HabitTab extends StatefulWidget {
  const HabitTab({super.key});
  @override
  State<HabitTab> createState() => _HabitTabState();
}

class _HabitTabState extends State<HabitTab> {
  List<Habit> habits = [];
  DateTime date = dayOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    final raw = store.read('habits', []);
    if (raw is List) {
      habits = raw.map((e) => Habit.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    }
  }

  void _save() {
    store.write('habits', habits.map((h) => h.toJson()).toList());
    setState(() {});
  }

  int _val(Habit h, DateTime d) => h.log[_k(d)] ?? 0;
  bool _done(Habit h, DateTime d) => _val(h, d) >= h.goal;
  int _total(Habit h) => h.log.values.where((v) => v >= h.goal).length;

  int _streak(Habit h) {
    var d = dayOnly(DateTime.now());
    if (!_done(h, d)) d = addDays(d, -1); // আজ বাকি থাকলেও গতকাল পর্যন্ত ধারা গোনা
    var n = 0;
    while (_done(h, d)) {
      n++;
      d = addDays(d, -1);
    }
    return n;
  }

  void _tap(Habit h) {
    final v = _val(h, date);
    if (h.goal <= 1) {
      h.log[_k(date)] = v >= 1 ? 0 : 1;
    } else {
      h.log[_k(date)] = v >= h.goal ? 0 : v + 1;
    }
    _save();
  }

  void _addDefaults() {
    final base = DateTime.now().millisecondsSinceEpoch;
    habits.addAll([
      Habit('d$base-1', 'ব্যায়াম', '🏋️', 0xFF7E57C2),
      Habit('d$base-2', 'পানি পান', '💧', 0xFF26A69A, goal: 3, unit: 'কাপ'),
      Habit('d$base-3', 'বই পড়া', '📖', 0xFF42A5F5, goal: 20, unit: 'পৃষ্ঠা'),
      Habit('d$base-4', 'ভোরে ওঠা', '🌞', 0xFFFFB300),
      Habit('d$base-5', 'ফল খাওয়া', '🍌', 0xFF66BB6A),
      Habit('d$base-6', 'দৈনিক চেক-ইন', '😊', 0xFFEC407A),
    ]);
    _save();
  }

  Future<void> _edit({Habit? h}) async {
    final name = TextEditingController(text: h?.name ?? '');
    final goal = TextEditingController(text: '${h?.goal ?? 1}');
    final unit = TextEditingController(text: h?.unit ?? '');
    var emoji = h?.emoji ?? '✅';
    var color = h?.color ?? _colors[0];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(h == null ? 'নতুন অভ্যাস' : 'অভ্যাস সম্পাদনা'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'নাম')),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: goal,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'দৈনিক লক্ষ্য (সংখ্যা)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: unit, decoration: const InputDecoration(labelText: 'একক (কাপ, পৃষ্ঠা…)'))),
                  ],
                ),
                const SizedBox(height: 10),
                // একই ৫ কলামের সোজা সারি (প্রতি ঘর ৪৮×৪৮, মোট প্রস্থ ২৮০) — ইমোজি ও রঙ একটার নিচে আরেকটা মিলে থাকে
                SizedBox(
                  width: 280,
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final e in _emojis)
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setD(() => emoji = e),
                          child: Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: emoji == e ? Colors.teal.withAlpha(70) : null,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(e, style: const TextStyle(fontSize: 24)),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: 280,
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final c in _colors)
                        GestureDetector(
                          onTap: () => setD(() => color = c),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: CircleAvatar(
                                radius: 18,
                                backgroundColor: Color(c),
                                child: color == c ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (h != null)
              TextButton(
                onPressed: () {
                  habits.remove(h);
                  Navigator.pop(ctx, false);
                  _save();
                },
                child: const Text('মুছুন', style: TextStyle(color: Colors.red)),
              ),
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('সংরক্ষণ')),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    final g = int.tryParse(goal.text.trim()) ?? 1;
    if (h == null) {
      habits.add(Habit('h${DateTime.now().millisecondsSinceEpoch}', name.text.trim(), emoji, color,
          goal: g < 1 ? 1 : g, unit: unit.text.trim()));
    } else {
      h.name = name.text.trim();
      h.emoji = emoji;
      h.color = color;
      h.goal = g < 1 ? 1 : g;
      h.unit = unit.text.trim();
    }
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ds = appState.digitsFor(CalKind.bangla);
    final ws = appState.weekStart;
    final lead = (sunIdx(date) - ws + 7) % 7;
    final weekStart = addDays(date, -lead);
    final today = dayOnly(DateTime.now());
    final doneToday = habits.where((h) => _done(h, date)).length;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_habit',
        onPressed: () => _edit(),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 90),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text('অভ্যাস',
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: cs.primary)),
                  ),
                  if (habits.isNotEmpty)
                    Text('${digits(doneToday, ds)}/${digits(habits.length, ds)} সম্পন্ন',
                        style: TextStyle(fontWeight: FontWeight.w700, color: cs.secondary)),
                ],
              ),
            ),
            // সপ্তাহের সারি
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: Builder(builder: (_) {
                        final d = addDays(weekStart, i);
                        final sel = d == date;
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setState(() => date = d),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: sel ? cs.primary : null,
                              borderRadius: BorderRadius.circular(14),
                              border: d == today && !sel ? Border.all(color: cs.primary) : null,
                            ),
                            child: Column(
                              children: [
                                Text(wdShort(CalKind.bangla, sunIdx(d)),
                                    style: TextStyle(fontSize: 11, color: sel ? cs.onPrimary : cs.onSurfaceVariant)),
                                const SizedBox(height: 2),
                                Text(digits(d.day, ds),
                                    style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: sel ? cs.onPrimary : cs.onSurface)),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                ],
              ),
            ),
            if (habits.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Text('🌱', style: TextStyle(fontSize: 48)),
                    const SizedBox(height: 8),
                    const Text('এখনো কোনো অভ্যাস নেই', style: TextStyle(fontSize: 16)),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                        onPressed: _addDefaults,
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text('ডিফল্ট ৬টি অভ্যাস যোগ করুন')),
                  ],
                ),
              ),
            for (final h in habits)
              Card(
                margin: const EdgeInsets.fromLTRB(12, 5, 12, 5),
                child: ListTile(
                  onTap: () => _tap(h),
                  onLongPress: () => _edit(h: h),
                  leading: SizedBox(
                    width: 48,
                    height: 48,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: CircularProgressIndicator(
                            value: (_val(h, date) / h.goal).clamp(0.0, 1.0).toDouble(),
                            strokeWidth: 4,
                            color: Color(h.color),
                            backgroundColor: Color(h.color).withAlpha(45),
                          ),
                        ),
                        Text(h.emoji, style: const TextStyle(fontSize: 22)),
                      ],
                    ),
                  ),
                  title: Text(h.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  subtitle: Text(
                    h.goal > 1
                        ? '${digits(_val(h, date), ds)} / ${digits(h.goal, ds)} ${h.unit}'
                        : (_done(h, date) ? 'আজকের কাজ সম্পন্ন ✔' : 'ট্যাপ করে সম্পন্ন করুন'),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(digits(_total(h), ds), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      const Text('মোট দিন', style: TextStyle(fontSize: 10.5)),
                      if (_streak(h) > 1) Text('🔥 ${digits(_streak(h), ds)}', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ),
            if (habits.isNotEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('ট্যাপ = সম্পন্ন/এক ধাপ বাড়ান (যেমন পানি), চেপে ধরলে সম্পাদনা বা মুছে ফেলা।',
                    style: TextStyle(fontSize: 11.5)),
              ),
          ],
        ),
      ),
    );
  }
}
