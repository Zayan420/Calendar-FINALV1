// "নফল নামায" ও "নামাযের নিষিদ্ধ সময়" কার্ড (এক নজরে-তে) + "আরও দেখুন" পাতা + বিস্তারিত শিট।
// ডিজাইন: রঙিন বাঁ-দিকের দাগসহ শিরোনাম, অনুভূমিক স্ক্রল কার্ড, ওপরে ⓘ / বেল আইকন, মাঝে পাতলা রেখার আইকন,
// নিচে "দুই বিন্দু + রেখা" টাইমলাইনে শুরু-শেষ সময়। বেল চাপলে ওই সময়ের রিমাইন্ডার চালু/বন্ধ হয়।
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/nafl.dart';
import '../core/names.dart';
import '../services/app_state.dart';
import '../services/notifier.dart';
import 'line_icons.dart';

LineIconKind _kind(SlotIcon i) => switch (i) {
      SlotIcon.sun => LineIconKind.sun,
      SlotIcon.sunrise => LineIconKind.sunrise,
      SlotIcon.sunset => LineIconKind.sunset,
      SlotIcon.moon => LineIconKind.moon,
      SlotIcon.moonStar => LineIconKind.moonStar,
      SlotIcon.cloudSun => LineIconKind.cloudSun,
    };

const _orange = Color(0xFFF5A623);

class _Pal {
  final Color card, cardActive, border, borderActive, ink, bar;
  const _Pal(this.card, this.cardActive, this.border, this.borderActive, this.ink, this.bar);

  static _Pal nafl(BuildContext c) {
    final dark = Theme.of(c).brightness == Brightness.dark;
    final cs = Theme.of(c).colorScheme;
    return dark
        ? _Pal(cs.surfaceContainerHigh, cs.surfaceContainerHighest, cs.outlineVariant, cs.primary, cs.onSurface,
            const Color(0xFF4A9BF0))
        : const _Pal(Color(0xFFE4EBF1), Color(0xFFDCE6EC), Color(0xFFD2DBE3), Color(0xFF3D5E52),
            Color(0xFF36524A), Color(0xFF3B8FE8));
  }

  static _Pal forbidden(BuildContext c) {
    final dark = Theme.of(c).brightness == Brightness.dark;
    final cs = Theme.of(c).colorScheme;
    return dark
        ? _Pal(const Color(0xFF3A2A2D), const Color(0xFF45313A), const Color(0xFF5A4348), const Color(0xFFD9606A),
            cs.onSurface, const Color(0xFFE05A5A))
        : const _Pal(Color(0xFFF0E5E7), Color(0xFFEBDADD), Color(0xFFE4D3D6), Color(0xFFB00020),
            Color(0xFF36524A), Color(0xFFB00000));
  }
}

String _t(DateTime? t) => formatSlotTime(t, appState.digitStyle);

String _range(TimeSlot s) => '${_t(s.start)} - ${_t(s.end)}';

Future<void> toggleSlotReminder(TimeSlot slot) async {
  final s = appState;
  if (s.slotReminders.contains(slot.key)) {
    s.slotReminders = {...s.slotReminders}..remove(slot.key);
  } else {
    s.slotReminders = {...s.slotReminders, slot.key};
    try {
      if (!await notifier.hasPermission()) await notifier.requestPermission();
    } catch (_) {}
  }
  await s.save();
}

// ---------------------------------------------------------------- বিস্তারিত শিট
void showSlotSheet(BuildContext context, TimeSlot slot) {
  final pal = slot.forbidden ? _Pal.forbidden(context) : _Pal.nafl(context);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => ListenableBuilder(
      listenable: appState,
      builder: (c, _) {
        final on = appState.slotReminders.contains(slot.key);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.62,
          minChildSize: 0.35,
          maxChildSize: 0.92,
          builder: (c, ctl) => ListView(
            controller: ctl,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: pal.card, borderRadius: BorderRadius.circular(16)),
                    alignment: Alignment.center,
                    child: LineIcon(_kind(slot.icon), size: 32, color: pal.ink),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(slot.name,
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: slot.forbidden ? pal.bar : Theme.of(c).colorScheme.onSurface)),
                        Text(slot.forbidden ? 'নামাযের নিষিদ্ধ সময়' : (slot.key.startsWith('p_') ? 'ফরজ নামায' : 'নফল নামায'),
                            style: Theme.of(c).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: pal.card, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    Expanded(child: _timeCell('শুরু', _t(slot.start), pal)),
                    Container(width: 1, height: 36, color: pal.border),
                    Expanded(child: _timeCell('শেষ', _t(slot.end), pal)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(slot.summary, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(slot.detail, style: const TextStyle(fontSize: 14.5, height: 1.55)),
              const SizedBox(height: 14),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(on ? Icons.notifications_active : Icons.notifications_none),
                title: const Text('রিমাইন্ডার'),
                subtitle: Text(slot.start == null
                    ? 'সময় শেষ হওয়ার ৪৫ মিনিট আগে জানাবে'
                    : (slot.forbidden ? 'নিষিদ্ধ সময় শুরুর সময় জানাবে' : 'সময় শুরু হলে জানাবে')),
                value: on,
                onChanged: (_) => toggleSlotReminder(slot),
              ),
              const Text(
                'সব সময় আনুমানিক হিসাবে — ক্যালকুলেশন-পদ্ধতিভেদে কয়েক মিনিট এদিক-ওদিক হতে পারে। '
                'ফিকহি বিধানের ক্ষেত্রে আপনার আলেমের নির্দেশনা অনুসরণ করুন।',
                style: TextStyle(fontSize: 11.5),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Widget _timeCell(String label, String time, _Pal pal) => Column(
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: pal.ink.withAlpha(170))),
        const SizedBox(height: 2),
        Text(time, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: pal.ink)),
      ],
    );

// ---------------------------------------------------------------- সেকশন-শিরোনাম
class _SectionHead extends StatelessWidget {
  final String title;
  final Color bar;
  final Color? titleColor;
  final VoidCallback onMore;
  const _SectionHead({required this.title, required this.bar, required this.onMore, this.titleColor});

  @override
  Widget build(BuildContext context) {
    final fg = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 12),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 24,
            decoration: BoxDecoration(color: bar, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: titleColor ?? fg)),
          ),
          InkWell(
            onTap: onMore,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  Text('আরও দেখুন', style: TextStyle(fontSize: 14, color: fg)),
                  const SizedBox(width: 2),
                  Icon(Icons.chevron_right, size: 20, color: Theme.of(context).colorScheme.primary),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- নফল নামায কার্ড
class NaflSection extends StatefulWidget {
  const NaflSection({super.key});
  @override
  State<NaflSection> createState() => _NaflSectionState();
}

class _NaflSectionState extends State<NaflSection> {
  final _ctl = ScrollController();
  bool _jumped = false;
  static const _w = 104.0, _gap = 10.0;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: appState, builder: (c, _) => _body(c));

  Widget _body(BuildContext context) {
    final s = appState;
    final today = dayOnly(DateTime.now());
    final slots = naflSlots(s.prayerOn(today));
    final now = s.nowAtPlace();
    final cur = currentOrNextSlot(slots, now);
    final pal = _Pal.nafl(context);
    if (!_jumped) {
      _jumped = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_ctl.hasClients && cur > 0) {
          _ctl.jumpTo(math.min(math.max(0.0, cur * (_w + _gap) - 14), _ctl.position.maxScrollExtent));
        }
      });
    }
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
        child: Column(
          children: [
            _SectionHead(
              title: 'নফল নামায',
              bar: pal.bar,
              onMore: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NaflScreen())),
            ),
            SizedBox(
              height: 156,
              child: ListView.separated(
                controller: _ctl,
                scrollDirection: Axis.horizontal,
                itemCount: slots.length,
                separatorBuilder: (_, __) => const SizedBox(width: _gap),
                itemBuilder: (c, i) => _NaflCard(slot: slots[i], active: i == cur, pal: pal, width: _w),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NaflCard extends StatelessWidget {
  final TimeSlot slot;
  final bool active;
  final _Pal pal;
  final double width;
  const _NaflCard({required this.slot, required this.active, required this.pal, required this.width});

  @override
  Widget build(BuildContext context) {
    final on = appState.slotReminders.contains(slot.key);
    final now = appState.nowAtPlace();
    final running = active &&
        (slot.start == null || !now.isBefore(slot.start!)) &&
        (slot.end == null || now.isBefore(slot.end!));
    return GestureDetector(
      onTap: () => showSlotSheet(context, slot),
      child: _RunBorder(
        active: running,
        radius: 20,
        color: pal.borderActive,
        child: Container(
        width: width,
        decoration: BoxDecoration(
          color: active ? pal.cardActive : pal.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? pal.borderActive : pal.border, width: active ? 1.3 : 1),
        ),
        child: Stack(
          children: [
            if (slot.special)
              const Positioned(left: 8, top: 8, child: Icon(Icons.info_outline, size: 18, color: _orange)),
            if (slot.badge)
              Positioned(left: 8, top: 8, child: Icon(Icons.verified_outlined, size: 18, color: pal.ink)),
            Positioned(
              right: 4,
              top: 4,
              child: InkResponse(
                onTap: () => toggleSlotReminder(slot),
                radius: 18,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(on ? Icons.notifications_active : Icons.notifications_none,
                      size: 19, color: on ? pal.borderActive : pal.ink.withAlpha(120)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 26, 6, 8),
              child: Column(
                children: [
                  LineIcon(_kind(slot.icon), size: 30, color: pal.ink),
                  const SizedBox(height: 6),
                  Text(slot.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15.5, color: pal.ink, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  _Timeline(start: _t(slot.start), end: _t(slot.end), ink: pal.ink),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

/// ওপরে বৃত্ত-বিন্দু, নিচে বর্গ-বিন্দু, মাঝে রেখা; ডানে শুরু ও শেষের সময়
class _Timeline extends StatelessWidget {
  final String start, end;
  final Color ink;
  const _Timeline({required this.start, required this.end, required this.ink});

  @override
  Widget build(BuildContext context) {
    final st = TextStyle(fontSize: 14.5, color: ink, fontWeight: FontWeight.w500);
    return SizedBox(
      height: 54,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(width: 4),
          Column(
            children: [
              Container(width: 9, height: 9, decoration: BoxDecoration(color: ink, shape: BoxShape.circle)),
              Expanded(child: Container(width: 1.6, color: ink)),
              Container(
                  width: 9, height: 9, decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(2.5))),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(start, style: st)),
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(end, style: st)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- নিষিদ্ধ সময় কার্ড
class ForbiddenSection extends StatelessWidget {
  const ForbiddenSection({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: appState, builder: (c, _) => _body(c));

  Widget _body(BuildContext context) {
    final s = appState;
    final today = dayOnly(DateTime.now());
    final slots = forbiddenSlots(s.prayerOn(today));
    final pal = _Pal.forbidden(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
        child: Column(
          children: [
            _SectionHead(
              title: 'নামাযের নিষিদ্ধ সময়',
              bar: pal.bar,
              titleColor: pal.bar,
              onMore: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NaflScreen())),
            ),
            SizedBox(
              height: 84,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: slots.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (c, i) => _ForbiddenCard(slot: slots[i], pal: pal),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ForbiddenCard extends StatelessWidget {
  final TimeSlot slot;
  final _Pal pal;
  final double? width; // null = ১৯০ (অনুভূমিক তালিকায়); double.infinity = ঘর ভরে
  const _ForbiddenCard({required this.slot, required this.pal, this.width});

  @override
  Widget build(BuildContext context) {
    final on = appState.slotReminders.contains(slot.key);
    final now = appState.nowAtPlace();
    final running = slot.start != null &&
        slot.end != null &&
        !now.isBefore(slot.start!) &&
        now.isBefore(slot.end!);
    return GestureDetector(
      onTap: () => showSlotSheet(context, slot),
      child: _RunBorder(
        active: running,
        radius: 18,
        color: pal.bar,
        child: Container(
        width: width ?? 190,
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        decoration: BoxDecoration(
          color: pal.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: pal.border),
        ),
        child: Row(
          children: [
            LineIcon(_kind(slot.icon), size: 30, color: pal.ink),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(slot.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 16, color: pal.ink, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(_range(slot),
                        style: TextStyle(fontSize: 15.5, color: pal.ink, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkResponse(
                  onTap: () => toggleSlotReminder(slot),
                  radius: 18,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(on ? Icons.notifications_active : Icons.notifications_none,
                        size: 19, color: on ? pal.borderActive : pal.ink.withAlpha(120)),
                  ),
                ),
                if (slot.special) const Icon(Icons.info_outline, size: 18, color: _orange) else const SizedBox(height: 18),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- "আরও দেখুন" পাতা
class NaflScreen extends StatefulWidget {
  const NaflScreen({super.key});
  @override
  State<NaflScreen> createState() => _NaflScreenState();
}

class _NaflScreenState extends State<NaflScreen> {
  DateTime date = dayOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final s = appState;
    final cs = Theme.of(context).colorScheme;
    final ds = s.digitStyle;
    final p = s.prayerOn(date);
    final nafl = naflSlots(p), forb = forbiddenSlots(p);
    final np = _Pal.nafl(context), fp = _Pal.forbidden(context);

    Widget tile(TimeSlot slot, _Pal pal) {
      final on = s.slotReminders.contains(slot.key);
      return Card(
        margin: const EdgeInsets.fromLTRB(12, 5, 12, 5),
        color: pal.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18), side: BorderSide(color: pal.border)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => showSlotSheet(context, slot),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Row(
              children: [
                LineIcon(_kind(slot.icon), size: 32, color: pal.ink),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(slot.name,
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: pal.ink)),
                          if (slot.special)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(Icons.info_outline, size: 16, color: _orange),
                            ),
                          if (slot.badge)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(Icons.verified_outlined, size: 16, color: pal.ink),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(_range(slot), style: TextStyle(fontSize: 15, color: pal.ink, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(slot.summary, style: TextStyle(fontSize: 12.5, color: pal.ink.withAlpha(190))),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () async {
                    await toggleSlotReminder(slot);
                    if (mounted) setState(() {});
                  },
                  icon: Icon(on ? Icons.notifications_active : Icons.notifications_none,
                      color: on ? pal.borderActive : pal.ink.withAlpha(130)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('নফল নামায ও নিষিদ্ধ সময়')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            color: cs.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  IconButton(
                      icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => date = addDays(date, -1))),
                  Expanded(
                    child: Text(
                      '${uiWd(sunIdx(date))}, ${digits(date.day, ds)} ${uiMonth(date.month)} ${digits(date.year, ds)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ),
                  IconButton(
                      icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => date = addDays(date, 1))),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(children: [
              Container(width: 5, height: 22, decoration: BoxDecoration(color: np.bar, borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 10),
              const Text('নফল নামায', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ]),
          ),
          for (final x in nafl) tile(x, np),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
            child: Row(children: [
              Container(width: 5, height: 22, decoration: BoxDecoration(color: fp.bar, borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 10),
              Text('নামাযের নিষিদ্ধ সময়',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: fp.bar)),
            ]),
          ),
          for (final x in forb) tile(x, fp),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Text(
              'বেল আইকনে চাপ দিলে ওই সময়ের রিমাইন্ডার চালু/বন্ধ হয়। ⓘ চিহ্নিত সময়ের বিশেষ নোট দেখতে কার্ডে চাপ দিন। '
              'সব সময় আনুমানিক; ফিকহি বিধানে আলেমের নির্দেশনা অনুসরণ করুন।',
              style: TextStyle(fontSize: 11.5),
            ),
          ),
        ],
      ),
    );
  }
}


/// চলমান ওয়াক্তের কার্ডের চার পাশ ঘিরে ঘুরন্ত আলোর রেখা (নরম আভাসহ)
class _RunBorder extends StatefulWidget {
  final Widget child;
  final bool active;
  final double radius;
  final Color color;
  const _RunBorder({required this.child, required this.active, required this.radius, required this.color});
  @override
  State<_RunBorder> createState() => _RunBorderState();
}

class _RunBorderState extends State<_RunBorder> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));

  @override
  void initState() {
    super.initState();
    if (widget.active) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant _RunBorder old) {
    super.didUpdateWidget(old);
    if (widget.active && !_c.isAnimating) _c.repeat();
    if (!widget.active && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    return RepaintBoundary(
      child: CustomPaint(
        foregroundPainter: _RunBorderPainter(_c, widget.radius, widget.color),
        child: widget.child,
      ),
    );
  }
}

class _RunBorderPainter extends CustomPainter {
  final Animation<double> anim;
  final double radius;
  final Color color;
  _RunBorderPainter(this.anim, this.radius, this.color) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius((Offset.zero & size).deflate(1), Radius.circular(radius));
    final metrics = (Path()..addRRect(rr)).computeMetrics().toList();
    if (metrics.isEmpty) return;
    final m = metrics.first;
    final len = m.length;
    final seg = len * 0.28;
    final start = len * anim.value;
    final end = start + seg;
    final path = Path();
    if (end <= len) {
      path.addPath(m.extractPath(start, end), Offset.zero);
    } else {
      path.addPath(m.extractPath(start, len), Offset.zero);
      path.addPath(m.extractPath(0, end - len), Offset.zero);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..color = color.withAlpha(80)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _RunBorderPainter old) => old.color != color || old.radius != radius;
}
