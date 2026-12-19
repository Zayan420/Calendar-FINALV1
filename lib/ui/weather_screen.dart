import 'package:flutter/material.dart';
import '../core/cal.dart';
import '../core/names.dart';
import '../services/app_state.dart';
import '../services/weather_service.dart';

/// আবহাওয়ার বিস্তারিত (বর্তমান + ৭ দিন)
class WeatherBody extends StatelessWidget {
  final WeatherData data;
  final String title;
  const WeatherBody({super.key, required this.data, required this.title});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ds = appState.digitStyle;
    final l = weatherLabel(data.nowCode);
    final dates = data.daily.keys.toList()..sort();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          color: cs.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text('${l.icon} ${digits(data.nowTemp.round(), ds)}°',
                    style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w800)),
                Text(l.text, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text('আর্দ্রতা ${digits(data.humidity, ds)}%  •  বাতাস ${digits(data.wind.round(), ds)} কিমি/ঘণ্টা'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final k in dates)
          Builder(builder: (_) {
            final d = data.daily[k]!;
            final date = parseYmd(k);
            final wl = weatherLabel(d.code);
            return ListTile(
              leading: Text(wl.icon, style: const TextStyle(fontSize: 28)),
              title: Text('${uiWd(sunIdx(date))}, ${digits(date.day, ds)} ${uiMonth(date.month)}'),
              subtitle: Text('${wl.text}  •  ☔ ${digits(d.rainPct, ds)}%'),
              trailing: Text('${digits(d.max.round(), ds)}° / ${digits(d.min.round(), ds)}°',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            );
          }),
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text('তথ্যসূত্র: Open-Meteo', style: TextStyle(fontSize: 11)),
        ),
      ],
    );
  }
}

/// আবহাওয়া (অবস্থান)
class WeatherScreen extends StatelessWidget {
  const WeatherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final w = appState.weather;
        return Scaffold(
          appBar: AppBar(
            title: const Text('আবহাওয়া (অবস্থান)'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => weatherService.refresh(appState, force: true),
              ),
            ],
          ),
          body: w == null
              ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('আবহাওয়া আনা হয়নি। ইন্টারনেট চালু করে ওপরের রিফ্রেশ চাপুন।')))
              : WeatherBody(data: w, title: appState.placeName),
        );
      },
    );
  }
}
