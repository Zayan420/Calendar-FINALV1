// আবহাওয়া: Open-Meteo (ফ্রি, API key লাগে না)। অফলাইনে শেষ ক্যাশ দেখায়।
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'app_state.dart';

class DayWeather {
  final int code;
  final double max, min;
  final int rainPct;
  const DayWeather(this.code, this.max, this.min, this.rainPct);
}

class WeatherData {
  final DateTime fetchedAt;
  final double nowTemp;
  final int nowCode;
  final int humidity;
  final double wind;
  final Map<String, DayWeather> daily; // 'yyyy-MM-dd' -> তথ্য
  const WeatherData(this.fetchedAt, this.nowTemp, this.nowCode, this.humidity, this.wind, this.daily);

  static WeatherData? fromApi(String body) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      final cur = j['current'] as Map<String, dynamic>;
      final dl = j['daily'] as Map<String, dynamic>;
      final dates = (dl['time'] as List).cast<String>();
      final codes = dl['weather_code'] as List;
      final mx = dl['temperature_2m_max'] as List;
      final mn = dl['temperature_2m_min'] as List;
      final rain = dl['precipitation_probability_max'] as List;
      final daily = <String, DayWeather>{};
      for (var i = 0; i < dates.length; i++) {
        daily[dates[i]] = DayWeather(
          (codes[i] as num?)?.toInt() ?? 0,
          (mx[i] as num?)?.toDouble() ?? 0,
          (mn[i] as num?)?.toDouble() ?? 0,
          (rain[i] as num?)?.toInt() ?? 0,
        );
      }
      return WeatherData(
        DateTime.now(),
        (cur['temperature_2m'] as num).toDouble(),
        (cur['weather_code'] as num).toInt(),
        (cur['relative_humidity_2m'] as num?)?.toInt() ?? 0,
        (cur['wind_speed_10m'] as num?)?.toDouble() ?? 0,
        daily,
      );
    } catch (_) {
      return null;
    }
  }
}

/// WMO weather code -> (বাংলা বিবরণ, ইমোজি)
({String text, String icon}) weatherLabel(int c) {
  if (c == 0) return (text: 'পরিষ্কার আকাশ', icon: '☀️');
  if (c == 1 || c == 2) return (text: 'আংশিক মেঘলা', icon: '⛅');
  if (c == 3) return (text: 'মেঘলা', icon: '☁️');
  if (c == 45 || c == 48) return (text: 'কুয়াশা', icon: '🌫️');
  if (c >= 51 && c <= 57) return (text: 'গুঁড়ি গুঁড়ি বৃষ্টি', icon: '🌦️');
  if (c >= 61 && c <= 67) return (text: 'বৃষ্টি', icon: '🌧️');
  if (c >= 71 && c <= 77) return (text: 'তুষারপাত', icon: '❄️');
  if (c >= 80 && c <= 82) return (text: 'বৃষ্টির ঝাপটা', icon: '🌧️');
  if (c >= 95) return (text: 'বজ্রসহ বৃষ্টি', icon: '⛈️');
  return (text: 'আবহাওয়া', icon: '🌡️');
}

class WeatherService {
  DateTime? _last;

  Future<void> loadCache(AppState s) async {
    final txt = s.prefs.getString('weather_cache');
    if (txt == null) return;
    final w = WeatherData.fromApi(txt);
    if (w != null) {
      s.weather = w;
      s.refreshUi();
    }
  }

  /// force=false হলে ৪ মিনিটের মধ্যে আবার আনে না
  Future<bool> refresh(AppState s, {bool force = false}) async {
    if (!s.showWeather) return false;
    final now = DateTime.now();
    if (!force && _last != null && now.difference(_last!).inMinutes < 4) return false;
    _last = now;
    try {
      final uri = Uri.parse(
          'https://api.open-meteo.com/v1/forecast?latitude=${s.lat}&longitude=${s.lon}'
          '&current=temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m'
          '&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max'
          '&timezone=auto&forecast_days=7');
      final r = await http.get(uri).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return false;
      final body = utf8.decode(r.bodyBytes);
      final w = WeatherData.fromApi(body);
      if (w == null) return false;
      s.weather = w;
      await s.prefs.setString('weather_cache', body);
      s.refreshUi();
      return true;
    } catch (_) {
      return false;
    }
  }
}

final weatherService = WeatherService();
