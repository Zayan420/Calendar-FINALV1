import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../core/holidays.dart';
import '../services/app_state.dart';
import 'widgets.dart';

class HolidayScreen extends StatefulWidget {
  const HolidayScreen({super.key});
  @override
  State<HolidayScreen> createState() => _HolidayScreenState();
}

class _HolidayScreenState extends State<HolidayScreen> {
  int year = DateTime.now().year;
  DigitStyle get ds => appState.digitStyle;

  @override
  void initState() {
    super.initState();
    appState.ensureHolidays(year);
  }

  void _changeYear(int d) {
    setState(() => year += d);
    appState.ensureHolidays(year);
  }

  Future<void> _addCustom() async {
    final name = TextEditingController();
    var date = dayOnly(DateTime(year, DateTime.now().month, DateTime.now().day));
    var type = 'other';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('নিজের ছুটি/দিবস যোগ'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'নাম')),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${digits(date.day, ds)} ${uiMonth(date.month)} ${digits(date.year, ds)}'),
                  trailing: const Icon(Icons.edit_calendar),
                  onTap: () async {
                    final p = await showDatePicker(
                      context: c,
                      initialDate: DateTime(date.year, date.month, date.day),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (p != null) set(() => date = dayOnly(p));
                  },
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final e in editionHolidayTypeNames.entries)
                      ChoiceChip(
                        label: Text(e.value),
                        selected: type == e.key,
                        onSelected: (_) => set(() => type = e.key),
                      ),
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
    if (ok != true || name.text.trim().isEmpty) return;
    appState.holidays.custom.add(Holiday(
      key: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: name.text.trim(),
      type: type,
      date: date,
    ));
    await appState.save();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final items = <Holiday>[];
        var d = DateTime.utc(year, 1, 1);
        while (d.year == year) {
          items.addAll(appState.info(d).holidays);
          d = addDays(d, 1);
        }
        final children = <Widget>[];
        var lastMonth = 0;
        for (final h in items) {
          if (h.date.month != lastMonth) {
            lastMonth = h.date.month;
            children.add(SectionTitle(uiMonth(lastMonth)));
          }
          final isCustom = h.key.startsWith('custom_');
          children.add(ListTile(
            leading: CircleAvatar(
              backgroundColor: Color(appState.colorOfType(h.type)),
              child: Text(digits(h.date.day, ds), style: const TextStyle(color: Colors.white)),
            ),
            title: Text(h.name),
            subtitle: Text(
                '${uiWd(sunIdx(h.date))} • ${holidayTypeNames[h.type] ?? ''}${h.note.isEmpty ? '' : ' • ${h.note}'}'),
            trailing: isCustom
                ? IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      appState.holidays.custom.removeWhere((x) => x.key == h.key);
                      appState.save();
                    },
                  )
                : null,
          ));
        }
        return Scaffold(
          appBar: AppBar(
            title: Text('ছুটির তালিকা ${digits(year, ds)}'),
            actions: [
              IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _changeYear(-1)),
              IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _changeYear(1)),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: _addCustom,
            child: const Icon(Icons.add),
          ),
          body: children.isEmpty
              ? const Center(child: Text('এই বছরের জন্য কোনো ছুটি নেই'))
              : ListView(padding: const EdgeInsets.only(bottom: 90), children: children),
        );
      },
    );
  }
}
