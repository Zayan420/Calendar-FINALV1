import 'dart:convert';
import 'package:http/http.dart' as http;

/// একটি জোয়ার বা ভাটার মুহূর্ত (স্থানীয় ঘড়ির সময়, UTC-ফ্ল্যাগ)
class TidePoint {
  final DateTime time;
  final double level; // মিটার (গড় সমুদ্রপৃষ্ঠ থেকে)
  final bool high;
  const TidePoint(this.time, this.level, this.high);
}

class TideResult {
  final List<TidePoint> points;
  final bool available; // এই এলাকায় সমুদ্র-মডেলের ডাটা আছে কি
  const TideResult(this.points, this.available);
}

/// Open-Meteo Marine API (বিশ্বব্যাপী সমুদ্র মডেল, নিবন্ধন লাগে না)।
/// নদীর জোয়ার-ভাটা এই মডেলে সরাসরি থাকে না; মোহনার কাছের স্থানে কিছুটা মেলে।
class TideService {
  TideResult? _cache;
  String _key = '';

  Future<TideResult?> fetch(double lat, double lon, {bool force = false}) async {
    final key = '${lat.toStringAsFixed(2)},${lon.toStringAsFixed(2)}';
    if (!force && _cache != null && _key == key) return _cache;
    try {
      final uri = Uri.parse('https://marine-api.open-meteo.com/v1/marine'
          '?latitude=$lat&longitude=$lon&hourly=sea_level_height_msl'
          '&timezone=auto&forecast_days=4');
      final r = await http.get(uri).timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final h = j['hourly'] as Map<String, dynamic>?;
      if (h == null) return null;
      final times = (h['time'] as List).cast<String>();
      final vals = (h['sea_level_height_msl'] as List).map((e) => (e as num?)?.toDouble()).toList();
      if (vals.where((v) => v != null).length < 12) {
        _cache = const TideResult([], false);
        _key = key;
        return _cache;
      }
      final out = <TidePoint>[];
      for (var i = 1; i < vals.length - 1; i++) {
        final a = vals[i - 1], b = vals[i], c = vals[i + 1];
        if (a == null || b == null || c == null) continue;
        final isHigh = b > a && b >= c;
        final isLow = b < a && b <= c;
        if (!isHigh && !isLow) continue;
        final den = a - 2 * b + c;
        final off = den == 0 ? 0.0 : 0.5 * (a - c) / den; // ঘণ্টার ভগ্নাংশ
        final t = DateTime.parse('${times[i]}Z').add(Duration(minutes: (off * 60).round()));
        out.add(TidePoint(t, b, isHigh));
      }
      _cache = TideResult(out, true);
      _key = key;
      return _cache;
    } catch (_) {
      return null;
    }
  }
}

final tideService = TideService();
