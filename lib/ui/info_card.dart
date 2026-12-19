import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/edition.dart';
import '../services/app_state.dart';
import '../services/weather_service.dart';

String fmt12(DateTime t, DigitStyle ds) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '${digits(h, ds)}:${digits(m, ds)}';
}

String ampm(DateTime t) => t.hour < 12 ? 'AM' : 'PM';

/// নির্বাচিত দিনের নামাজের সময় ও আবহাওয়া
class InfoCard extends StatelessWidget {
  final DateTime date;
  const InfoCard({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    final s = appState;
    final showPrayer = s.showPrayer && showIslamFeatures;
    if (!showPrayer && !s.showWeather) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final ds = s.digitStyle;
    final today = dayOnly(DateTime.now());
    final isToday = date == today;

    // ---- আবহাওয়া ----
    Widget? weather;
    final w = s.weather;
    if (s.showWeather && w != null) {
      if (isToday) {
        final l = weatherLabel(w.nowCode);
        final d = w.daily[ymd(date)];
        weather = Text(
          '${l.icon} ${digits(w.nowTemp.round(), ds)}°  ${l.text}'
          '${d == null ? '' : '  •  ${digits(d.max.round(), ds)}°/${digits(d.min.round(), ds)}°  ☔${digits(d.rainPct, ds)}%'}',
          style: Theme.of(context).textTheme.bodyMedium,
        );
      } else {
        final d = w.daily[ymd(date)];
        if (d != null) {
          final l = weatherLabel(d.code);
          weather = Text(
            '${l.icon} ${l.text}  •  ${digits(d.max.round(), ds)}°/${digits(d.min.round(), ds)}°  ☔${digits(d.rainPct, ds)}%',
            style: Theme.of(context).textTheme.bodyMedium,
          );
        }
      }
    }

    // ---- নামাজ ----
    Widget? prayer;
    if (showPrayer) {
      final p = s.prayerOn(date);
      final now = s.nowAtPlace();
      String? nextName;
      if (isToday) {
        for (final e in p.list) {
          if (e.isPrayer && e.time.isAfter(now)) {
            nextName = e.name;
            break;
          }
        }
      }
      prayer = Row(
        children: [
          for (final e in p.list)
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: e.name == nextName ? cs.primaryContainer : cs.surfaceContainerHighest.withAlpha(110),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(e.name,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: e.isPrayer ? FontWeight.w600 : FontWeight.normal,
                            color: e.isPrayer ? cs.onSurface : cs.onSurfaceVariant)),
                    const SizedBox(height: 3),
                    Text(fmt12(e.time, ds),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    Text(ampm(e.time), style: TextStyle(fontSize: 9, color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(10, 4, 10, 0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(s.useGps ? Icons.my_location : Icons.location_on_outlined,
                    size: 16, color: cs.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(s.placeName,
                      style: Theme.of(context).textTheme.labelMedium,
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            if (weather != null) ...[const SizedBox(height: 6), weather],
            if (prayer != null) ...[const SizedBox(height: 10), prayer],
          ],
        ),
      ),
    );
  }
}
