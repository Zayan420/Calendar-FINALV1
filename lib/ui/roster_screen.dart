import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../models/roster.dart';
import '../services/app_state.dart';
import 'widgets.dart';

/// নির্দিষ্ট একটি দিনের শিফট বদল (অথবা প্যাটার্নে ফেরত)
Future<void> pickShiftFor(BuildContext context, DateTime date) async {
  final r = appState.roster;
  final choice = await showDialog<String>(
    context: context,
    builder: (c) => SimpleDialog(
      title: Text('${digits(date.day, appState.digitStyle)} ${uiMonth(date.month)} — শিফট'),
      children: [
        for (final sh in r.shifts.values)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(c, sh.id),
            child: Row(children: [ColorDot(sh.colorValue), const SizedBox(width: 10), Text(sh.name)]),
          ),
        const Divider(),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(c, '__reset'),
          child: const Text('প্যাটার্ন অনুযায়ী (রিসেট)'),
        ),
      ],
    ),
  );
  if (choice == null) return;
  final key = ymd(date);
  if (choice == '__reset') {
    r.overrides.remove(key);
  } else {
    r.overrides[key] = choice;
  }
  await appState.save();
}

class RosterScreen extends StatelessWidget {
  const RosterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => _body(context),
    );
  }

  DigitStyle get ds => appState.digitStyle;
  RosterPattern get r => appState.roster;

  Widget _body(BuildContext context) {
    final ov = r.overrides.keys.toList()..sort();
    return Scaffold(
      appBar: AppBar(title: const Text('ডিউটি রোস্টার')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('ক্যালেন্ডারে রোস্টার দেখান'),
            value: appState.showRoster,
            onChanged: (v) {
              appState.showRoster = v;
              appState.save();
            },
          ),
          ListTile(
            leading: ColorIcon(Icons.flag_outlined),
            title: const Text('চক্র শুরুর তারিখ'),
            subtitle: Text(
                '${digits(r.startDate.day, ds)} ${uiMonth(r.startDate.month)} ${digits(r.startDate.year, ds)}'),
            onTap: () async {
              final p = await showDatePicker(
                context: context,
                initialDate: DateTime(r.startDate.year, r.startDate.month, r.startDate.day),
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (p != null) {
                r.startDate = dayOnly(p);
                appState.save();
              }
            },
          ),
          const SectionTitle('শিফটের ধরন'),
          for (final sh in r.shifts.values)
            ListTile(
              leading: ColorDot(sh.colorValue, size: 22),
              title: Text(sh.name),
              subtitle: Text(sh.isOff
                  ? 'ছুটি'
                  : '${fmtMin(sh.startMin, ds)} – ${fmtMin(sh.endMin, ds)}${sh.crossesMidnight ? ' (পরদিন)' : ''}'),
              onTap: () => _editShift(context, sh),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  if (r.steps.any((s) => s.shiftId == sh.id)) {
                    snack(context, 'এই শিফট প্যাটার্নে ব্যবহার হচ্ছে, আগে ধাপ থেকে সরান');
                    return;
                  }
                  r.shifts.remove(sh.id);
                  r.overrides.removeWhere((_, v) => v == sh.id);
                  appState.save();
                },
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _editShift(context, null),
              icon: const Icon(Icons.add),
              label: const Text('নতুন শিফট'),
            ),
          ),
          SectionTitle('প্যাটার্ন (চক্র: ${digits(r.cycleLength, ds)} দিন)'),
          for (var i = 0; i < r.steps.length; i++) _stepTile(i),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                r.steps.add(PatternStep(r.shifts.keys.first, 1));
                appState.save();
              },
              icon: const Icon(Icons.add),
              label: const Text('ধাপ যোগ করুন'),
            ),
          ),
          const SectionTitle('নির্দিষ্ট দিনে বদল'),
          for (final k in ov)
            ListTile(
              dense: true,
              title: Text(k),
              subtitle: Text(r.shifts[r.overrides[k]]?.name ?? '?'),
              trailing: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  r.overrides.remove(k);
                  appState.save();
                },
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                final p = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (p != null && context.mounted) await pickShiftFor(context, dayOnly(p));
              },
              icon: const Icon(Icons.edit_calendar),
              label: const Text('দিন বাছাই করে বদলান'),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _stepTile(int i) {
    final st = r.steps[i];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          SizedBox(width: 28, child: Text(digits(i + 1, ds))),
          Expanded(
            child: DropdownButton<String>(
              isExpanded: true,
              value: r.shifts.containsKey(st.shiftId) ? st.shiftId : r.shifts.keys.first,
              items: [
                for (final sh in r.shifts.values)
                  DropdownMenuItem(value: sh.id, child: Text(sh.name)),
              ],
              onChanged: (v) {
                st.shiftId = v!;
                appState.save();
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: st.days > 1
                ? () {
                    st.days--;
                    appState.save();
                  }
                : null,
          ),
          SizedBox(
              width: 44,
              child: Text('${digits(st.days, ds)} দিন', textAlign: TextAlign.center)),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () {
              st.days++;
              appState.save();
            },
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'up' && i > 0) {
                final t = r.steps.removeAt(i);
                r.steps.insert(i - 1, t);
              } else if (v == 'down' && i < r.steps.length - 1) {
                final t = r.steps.removeAt(i);
                r.steps.insert(i + 1, t);
              } else if (v == 'del') {
                r.steps.removeAt(i);
              }
              appState.save();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'up', child: Text('উপরে নিন')),
              PopupMenuItem(value: 'down', child: Text('নিচে নিন')),
              PopupMenuItem(value: 'del', child: Text('মুছুন')),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editShift(BuildContext context, ShiftType? old) async {
    final name = TextEditingController(text: old?.name ?? '');
    var start = old?.startMin ?? 8 * 60;
    var end = old?.endMin ?? 16 * 60;
    var color = old?.colorValue ?? 0xFF009688;
    var off = old?.isOff ?? false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(old == null ? 'নতুন শিফট' : 'শিফট সম্পাদনা'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'নাম')),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ছুটির দিন'),
                  value: off,
                  onChanged: (v) => set(() => off = v),
                ),
                if (!off) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('শুরু'),
                    trailing: Text(fmtMin(start, ds)),
                    onTap: () async {
                      final t = await showTimePicker(
                          context: c,
                          initialTime: TimeOfDay(hour: start ~/ 60, minute: start % 60));
                      if (t != null) set(() => start = t.hour * 60 + t.minute);
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('শেষ'),
                    trailing: Text(fmtMin(end, ds)),
                    onTap: () async {
                      final t = await showTimePicker(
                          context: c,
                          initialTime: TimeOfDay(hour: end ~/ 60, minute: end % 60));
                      if (t != null) set(() => end = t.hour * 60 + t.minute);
                    },
                  ),
                ],
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('রঙ'),
                  trailing: ColorDot(color, size: 26),
                  onTap: () async {
                    final v = await pickColor(c, color);
                    set(() => color = v);
                  },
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

    if (ok != true || name.text.trim().isEmpty) return;
    if (old == null) {
      final id = 'shift_${DateTime.now().millisecondsSinceEpoch}';
      r.shifts[id] = ShiftType(
        id: id,
        name: name.text.trim(),
        startMin: start,
        endMin: end,
        colorValue: color,
        isOff: off,
      );
    } else {
      old
        ..name = name.text.trim()
        ..startMin = start
        ..endMin = end
        ..colorValue = color
        ..isOff = off;
    }
    await appState.save();
  }
}
