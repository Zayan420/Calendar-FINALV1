import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../models/event.dart';
import '../services/app_state.dart';
import '../services/notifier.dart';
import 'settings_screen.dart';
import 'widgets.dart';

Future<void> openEventEditor(BuildContext context, {required DateTime date, CalEvent? event}) {
  return Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => EventEditor(date: date, event: event)),
  );
}

class EventEditor extends StatefulWidget {
  final DateTime date;
  final CalEvent? event;
  const EventEditor({super.key, required this.date, this.event});
  @override
  State<EventEditor> createState() => _EventEditorState();
}

class _EventEditorState extends State<EventEditor> {
  late final TextEditingController title;
  late final TextEditingController note;
  late DateTime date;
  late bool allDay;
  late int startMin, endMin, color;
  late Repeat repeat;
  late int remind;

  DigitStyle get ds => appState.digitStyle;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    title = TextEditingController(text: e?.title ?? '');
    note = TextEditingController(text: e?.note ?? '');
    date = e?.date ?? widget.date;
    allDay = e?.allDay ?? true;
    startMin = e?.startMin ?? 9 * 60;
    endMin = e?.endMin ?? 10 * 60;
    color = e?.color ?? 0xFF3F51B5;
    repeat = e?.repeat ?? Repeat.none;
    remind = e?.remind ?? -1;
  }

  @override
  void dispose() {
    title.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool isStart) async {
    final cur = isStart ? startMin : endMin;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60),
    );
    if (t == null) return;
    setState(() {
      if (isStart) {
        startMin = t.hour * 60 + t.minute;
      } else {
        endMin = t.hour * 60 + t.minute;
      }
    });
  }

  Future<void> _save() async {
    if (title.text.trim().isEmpty) {
      snack(context, 'শিরোনাম লিখুন');
      return;
    }
    final e = CalEvent(
      id: widget.event?.id ?? 'ev_${DateTime.now().microsecondsSinceEpoch}',
      title: title.text.trim(),
      note: note.text.trim(),
      date: dayOnly(date),
      allDay: allDay,
      startMin: startMin,
      endMin: endMin,
      color: color,
      repeat: repeat,
      remind: remind,
    );
    await appState.upsertEvent(e);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('ইভেন্ট মুছবেন?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('না')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('মুছুন')),
        ],
      ),
    );
    if (ok != true) return;
    await appState.deleteEvent(widget.event!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bn = banglaOf(date, appState.banglaAdj);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.event == null ? 'নতুন ইভেন্ট' : 'ইভেন্ট সম্পাদনা'),
        actions: [
          if (widget.event != null)
            IconButton(icon: const Icon(Icons.delete_outline), onPressed: _delete),
          TextButton(onPressed: _save, child: const Text('সেভ')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: title,
            decoration: const InputDecoration(labelText: 'শিরোনাম', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: note,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'নোট', border: OutlineInputBorder()),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: ColorIcon(Icons.event),
            title: Text('${digits(date.day, ds)} ${uiMonth(date.month)} ${digits(date.year, ds)}'),
            subtitle: Text('${digits(bn.d, ds)} ${monthName(CalKind.bangla, bn.m)} ${digits(bn.y, ds)}'),
            onTap: () async {
              final p = await showDatePicker(
                context: context,
                initialDate: DateTime(date.year, date.month, date.day),
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (p != null) setState(() => date = dayOnly(p));
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('সারাদিন'),
            value: allDay,
            onChanged: (v) => setState(() => allDay = v),
          ),
          if (!allDay) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ColorIcon(Icons.schedule),
              title: const Text('শুরু'),
              trailing: Text(fmtMin(startMin, ds)),
              onTap: () => _pickTime(true),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ColorIcon(Icons.schedule),
              title: const Text('শেষ'),
              trailing: Text(fmtMin(endMin, ds)),
              onTap: () => _pickTime(false),
            ),
          ],
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: ColorIcon(Icons.palette_outlined),
            title: const Text('রঙ'),
            trailing: ColorDot(color, size: 26),
            onTap: () async {
              final c = await pickColor(context, color);
              setState(() => color = c);
            },
          ),
          const SizedBox(height: 8),
          const Text('পুনরাবৃত্তি'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final r in Repeat.values)
                ChoiceChip(
                  label: Text(repeatNames[r]!),
                  selected: repeat == r,
                  onSelected: (_) => setState(() => repeat = r),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('রিমাইন্ডার'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final r in remindNames.entries)
                ChoiceChip(
                  label: Text(r.key == 1440 && !allDay ? '১ দিন আগে' : r.value),
                  selected: remind == r.key,
                  onSelected: (_) async {
                    setState(() => remind = r.key);
                    if (r.key >= 0) {
                      final ok = await notifier.hasPermission();
                      if (!ok) await notifier.requestPermission();
                    }
                  },
                ),
            ],
          ),
          if (allDay && remind >= 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: InkWell(
                onTap: () => openSettingsSection(context, 'reminder'),
                child: Text(
                  'সারাদিনের ইভেন্টে রিমাইন্ডার যাবে সকাল ${fmtMin(appState.allDayRemindAt, ds)}-এ (বদলাতে এখানে চাপুন)',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary, decoration: TextDecoration.underline),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
