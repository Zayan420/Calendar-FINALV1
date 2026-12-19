// অগ্রাধিকার ম্যাট্রিক্স (আইজেনহাওয়ার): জরুরি/গুরুত্বপূর্ণ অনুযায়ী ৪টি ঘর
import 'package:flutter/material.dart';
import '../services/store.dart';

class _Q {
  final String roman, bn, en;
  final Color color;
  const _Q(this.roman, this.bn, this.en, this.color);
}

const _qs = <_Q>[
  _Q('I', 'জরুরি ও গুরুত্বপূর্ণ', 'Urgent & Important', Color(0xFFE53935)),
  _Q('II', 'গুরুত্বপূর্ণ, জরুরি নয়', 'Not Urgent & Important', Color(0xFFFFA000)),
  _Q('III', 'জরুরি, গুরুত্বহীন', 'Urgent & Unimportant', Color(0xFF3F51B5)),
  _Q('IV', 'জরুরিও নয়, গুরুত্বহীন', 'Not Urgent & Unimportant', Color(0xFF00A67E)),
];

class MatrixTab extends StatefulWidget {
  const MatrixTab({super.key});
  @override
  State<MatrixTab> createState() => _MatrixTabState();
}

class _MatrixTabState extends State<MatrixTab> {
  List<Map<String, dynamic>> tasks = [];

  @override
  void initState() {
    super.initState();
    final raw = store.read('matrix', []);
    if (raw is List) tasks = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  void _save() {
    store.write('matrix', tasks);
    setState(() {});
  }

  Future<void> _add(int q) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${_qs[q].roman} — ${_qs[q].bn}'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(labelText: 'কাজ')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('যোগ')),
        ],
      ),
    );
    if (ok == true && c.text.trim().isNotEmpty) {
      tasks.add({'id': '${DateTime.now().microsecondsSinceEpoch}', 'title': c.text.trim(), 'q': q, 'done': false});
      _save();
    }
  }

  void _menu(Map<String, dynamic> t) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(t['title'], style: const TextStyle(fontWeight: FontWeight.bold))),
            for (var i = 0; i < 4; i++)
              if (i != t['q'])
                ListTile(
                  leading: CircleAvatar(radius: 12, backgroundColor: _qs[i].color, child: Text(_qs[i].roman, style: const TextStyle(fontSize: 9, color: Colors.white))),
                  title: Text('${_qs[i].bn} ঘরে নিন'),
                  onTap: () {
                    t['q'] = i;
                    Navigator.pop(ctx);
                    _save();
                  },
                ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('মুছুন'),
              onTap: () {
                tasks.remove(t);
                Navigator.pop(ctx);
                _save();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(int q) {
    final list = tasks.where((t) => t['q'] == q).toList();
    final meta = _qs[q];
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(6),
        padding: const EdgeInsets.all(10),
        constraints: const BoxConstraints(minHeight: 190),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: meta.color.withAlpha(120), width: 1.4),
          boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                    radius: 11,
                    backgroundColor: meta.color,
                    child: Text(meta.roman, style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w800))),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(meta.bn,
                      style: TextStyle(color: meta.color, fontWeight: FontWeight.w800, fontSize: 12.5)),
                ),
              ],
            ),
            Text(meta.en, style: const TextStyle(fontSize: 9.5, color: Colors.grey)),
            const SizedBox(height: 4),
            for (final t in list)
              InkWell(
                onTap: () {
                  t['done'] = !(t['done'] == true);
                  _save();
                },
                onLongPress: () => _menu(t),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(t['done'] == true ? Icons.check_box : Icons.check_box_outline_blank, size: 19, color: meta.color),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(t['title'],
                            style: TextStyle(
                                fontSize: 13.5,
                                decoration: t['done'] == true ? TextDecoration.lineThrough : null,
                                color: t['done'] == true ? Colors.grey : null)),
                      ),
                    ],
                  ),
                ),
              ),
            const Spacer(),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.add_circle, color: meta.color),
                onPressed: () => _add(q),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 40),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Text('অগ্রাধিকার ম্যাট্রিক্স',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: cs.primary)),
            ),
            IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_card(0), _card(1)])),
            IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_card(2), _card(3)])),
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text('ট্যাপ = সম্পন্ন চিহ্ন, চেপে ধরলে অন্য ঘরে সরান বা মুছুন।', style: TextStyle(fontSize: 11.5)),
            ),
          ],
        ),
      ),
    );
  }
}
