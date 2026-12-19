// "ফরজ নামায" কার্ড (এক নজরে): সবুজ দাগসহ শিরোনাম, ডানে "সতর্কতা সহ ⌄" ক্যাপসুল (চাপলে "সতর্কতা সেটিংস" শিট),
// প্রতি সারিতে বিন্দু • ওয়াক্তের নাম • (ⓘ) • শুরু - শেষ • বেল। যে ওয়াক্ত চলছে তার বিন্দু সবুজ হয়ে জ্বলতে থাকে।
// সারিতে চাপলে বিস্তারিত শিট, বেলে চাপলে ওই ওয়াক্তের রিমাইন্ডার চালু/বন্ধ।
import 'dart:async';
import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/nafl.dart';
import '../services/app_state.dart';
import '../services/notifier.dart';
import 'nafl_cards.dart';
import 'settings_screen.dart';

class FardCard extends StatefulWidget {
  const FardCard({super.key});
  @override
  State<FardCard> createState() => _FardCardState();
}

class _FardCardState extends State<FardCard> with SingleTickerProviderStateMixin {
  late final AnimationController _glow =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: appState, builder: (c, _) => _body(c));

  String _t(DateTime t, DigitStyle ds) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '${digits(h, ds)}:${digits(t.minute.toString().padLeft(2, '0'), ds)}';
  }

  Future<void> _setAlerts(bool v) async {
    appState.prayerAlerts = v;
    if (v) {
      try {
        if (!await notifier.hasPermission()) await notifier.requestPermission();
      } catch (_) {}
    }
    await appState.save();
  }

  void _openAlertSheet() {
    showModalBottomSheet(
      context: context,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(0))),
      builder: (ctx) => ListenableBuilder(
        listenable: appState,
        builder: (ctx, _) {
          final cs = Theme.of(ctx).colorScheme;
          final on = appState.prayerAlerts;
          Widget opt(String text, bool selected, bool value) => InkWell(
                onTap: () {
                  _setAlerts(value);
                  Navigator.pop(ctx);
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 20, 28, 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: Text(text, style: const TextStyle(fontSize: 17.5, height: 1.45))),
                      SizedBox(
                        width: 44,
                        child: selected ? Icon(Icons.check, size: 32, color: cs.primary.withAlpha(200)) : null,
                      ),
                    ],
                  ),
                ),
              );
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(24, 30, 24, 18),
                  child: Text('সতর্কতা সেটিংস', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
                ),
                opt('সতর্কতা ছাড়া', !on, false),
                opt('সতর্কতা সহ (তাহাজ্জুদ, সাহরি শেষ ও মাগরিব, ইফতারের শুরুর সময়ে সতর্কতা)', on, true),
                const SizedBox(height: 10),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context) {
    final s = appState;
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ds = s.digitStyle;
    final today = dayOnly(DateTime.now());
    final p = s.prayerOn(today);
    final tom = s.prayerOn(addDays(today, 1));
    final yes = s.prayerOn(addDays(today, -1));
    final now = s.nowAtPlace();
    final slots = fardSlots(p, tom.fajr);
    final ySlots = fardSlots(yes, p.fajr);
    final cur = currentFard(slots, now, ySlots[4].start!, ySlots[4].end!);

    final green = dark ? const Color(0xFF55D17A) : const Color(0xFF1B8F3A);
    final ink = dark ? cs.onSurface : const Color(0xFF2F4B43);
    final rowHi = dark ? Colors.white.withAlpha(14) : const Color(0xFFDDE6E8).withAlpha(150);
    final divider = dark ? Colors.white.withAlpha(24) : const Color(0xFFD5DDE2);
    final bellBg = dark ? Colors.white.withAlpha(20) : const Color(0xFFDDE4EA);
    final on = s.prayerAlerts;

    Widget row(int i) {
      final slot = slots[i];
      final isCur = cur != null && cur.index == i;
      final reminder = s.slotReminders.contains(slot.key);
      Widget info;
      if (slot.special) {
        info = const Icon(Icons.info_outline, size: 22, color: Color(0xFFF5A623));
      } else if (slot.key == 'p_maghrib') {
        info = Icon(Icons.info_outline, size: 22, color: ink.withAlpha(200));
      } else {
        info = const SizedBox(width: 22);
      }
      return Column(
        children: [
          InkWell(
            onTap: () => showSlotSheet(context, slot),
            child: Container(
              color: isCur ? rowHi : null,
              padding: const EdgeInsets.fromLTRB(2, 12, 2, 12),
              child: Row(
                children: [
                  _Dot(glow: _glow, active: isCur, color: green),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 5,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(slot.name,
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: ink)),
                    ),
                  ),
                  info,
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 6,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('${_t(slot.start!, ds)} - ${_t(slot.end!, ds)}',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: ink)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkResponse(
                    onTap: () => toggleSlotReminder(slot),
                    radius: 24,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: bellBg, shape: BoxShape.circle),
                      child: Icon(reminder ? Icons.notifications_active : Icons.notifications_none,
                          size: 22, color: reminder ? green : ink.withAlpha(170)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (i < slots.length - 1) Divider(height: 1, thickness: 1, color: divider),
        ],
      );
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 5,
                  height: 26,
                  decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(3)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('ফরজ নামায',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: dark ? green : const Color(0xFF1C5A33))),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: _openAlertSheet,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: ink.withAlpha(70), width: 1.2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(on ? Icons.verified_outlined : Icons.notifications_off_outlined, size: 20, color: ink),
                        const SizedBox(width: 8),
                        Text(on ? 'সতর্কতা সহ' : 'সতর্কতা ছাড়া',
                            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: ink)),
                        const SizedBox(width: 4),
                        Icon(Icons.keyboard_arrow_down, size: 20, color: ink),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < slots.length; i++) row(i),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => openSettingsSection(context, 'place'), // লোকেশন ও নামাজের হিসাব-পদ্ধতি বদলানোর জায়গা
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text('${s.placeName} • ${s.prayerMethod.name}',
                    textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ওয়াক্তের বিন্দু: চলমান হলে সবুজ ও চারপাশে আলো জ্বলে-নেভে; নইলে ধূসর
class _Dot extends StatelessWidget {
  final Animation<double> glow;
  final bool active;
  final Color color;
  const _Dot({required this.glow, required this.active, required this.color});

  @override
  Widget build(BuildContext context) {
    if (!active) {
      return Container(
        width: 14,
        height: 14,
        margin: const EdgeInsets.all(6),
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF86948F)),
      );
    }
    return AnimatedBuilder(
      animation: glow,
      builder: (context, _) {
        final k = Curves.easeInOut.transform(glow.value);
        return SizedBox(
          width: 26,
          height: 26,
          child: Center(
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                boxShadow: [
                  BoxShadow(color: color.withOpacity(0.35 + 0.45 * k), blurRadius: 6 + 8 * k, spreadRadius: 1 + 2.5 * k),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
