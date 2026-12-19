// ভৌগোলিক সেবা: স্থানাঙ্ক → শহর/দেশের নাম (reverse geocode), শহর খোঁজা (সারা বিশ্ব)।
import 'dart:convert';
import 'package:http/http.dart' as http;

class PlaceInfo {
  final String name; // যেমন "কালিয়াকৈর › গাজীপুর › ঢাকা বিভাগ, বাংলাদেশ"
  final String countryCode; // যেমন "BD"
  final List<String> admin; // সবচেয়ে নির্দিষ্ট থেকে সাধারণ: ইউনিয়ন, উপজেলা, জেলা, বিভাগ...
  final List<String> codes; // ISO 3166-2 কোড, যেমন US-CA, DE-BY (আঞ্চলিক ছুটি মেলাতে)
  const PlaceInfo(this.name, this.countryCode, this.admin, [this.codes = const []]);
}

class PlaceResult {
  final String name, country, countryCode, timezone;
  final double lat, lon;
  final List<String> admin; // admin4..admin1 (সবচেয়ে নির্দিষ্ট আগে)
  const PlaceResult(this.name, this.country, this.countryCode, this.timezone, this.lat, this.lon,
      this.admin);

  /// "গ্রাম › উপজেলা › জেলা › বিভাগ, দেশ"
  String get label {
    final parts = <String>[name, ...admin.where((a) => a != name)];
    final path = parts.take(4).join(' › ');
    return country.isEmpty ? path : '$path, $country';
  }
}

class GeoService {
  /// ইন্টারনেট না থাকলে বা ব্যর্থ হলে null
  Future<PlaceInfo?> reverse(double lat, double lon) async {
    try {
      final r = await http
          .get(Uri.parse(
              'https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=$lat&longitude=$lon&localityLanguage=bn'))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      String s(dynamic v) => (v as String?)?.trim() ?? '';

      final country = s(j['countryName']);
      final cc = s(j['countryCode']);

      // প্রশাসনিক স্তর (ইউনিয়ন/উপজেলা/জেলা/বিভাগ) — যত বড় adminLevel তত নির্দিষ্ট
      final adminRaw = ((j['localityInfo'] as Map<String, dynamic>?)?['administrative'] as List?) ?? [];
      final entries = <({int level, String name})>[];
      final codes = <String>[];
      for (final a in adminRaw) {
        final m = a as Map<String, dynamic>;
        final lvl = (m['adminLevel'] as num?)?.toInt() ?? 0;
        final nm = s(m['name']);
        for (final k in ['isoCode', 'isoName']) {
          final c = s(m[k]).toUpperCase();
          if (RegExp(r'^[A-Z]{2}-[A-Z0-9]{1,3}$').hasMatch(c) && !codes.contains(c)) codes.add(c);
        }
        if (nm.isEmpty || lvl <= 2) continue; // দেশ নিজে বাদ
        entries.add((level: lvl, name: nm));
      }
      entries.sort((a, b) => b.level.compareTo(a.level));

      final admin = <String>[];
      void add(String x) {
        if (x.isNotEmpty && !admin.contains(x)) admin.add(x);
      }

      add(s(j['locality']));
      add(s(j['city']));
      for (final e in entries) {
        add(e.name);
      }
      add(s(j['principalSubdivision']));

      if (admin.isEmpty && country.isEmpty) return null;
      final path = admin.take(3).join(' › ');
      final name = [path, country].where((e) => e.isNotEmpty).join(', ');
      return PlaceInfo(name.isEmpty ? 'আপনার বর্তমান অবস্থান' : name, cc, admin, codes);
    } catch (_) {
      return null;
    }
  }

  /// সারা বিশ্বের শহর খোঁজা (Open-Meteo Geocoding)
  Future<List<PlaceResult>> search(String q) async {
    if (q.trim().length < 2) return [];
    try {
      final r = await http
          .get(Uri.parse(
              'https://geocoding-api.open-meteo.com/v1/search?name=${Uri.encodeQueryComponent(q.trim())}&count=10&language=bn&format=json'))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return [];
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      final list = (j['results'] as List?) ?? [];
      return list.map((e) {
        final m = e as Map<String, dynamic>;
        return PlaceResult(
          (m['name'] ?? '') as String,
          (m['country'] ?? '') as String,
          (m['country_code'] ?? '') as String,
          (m['timezone'] ?? '') as String,
          (m['latitude'] as num).toDouble(),
          (m['longitude'] as num).toDouble(),
          [
            for (final k in ['admin4', 'admin3', 'admin2', 'admin1'])
              if ((m[k] as String?)?.isNotEmpty == true) m[k] as String,
          ],
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }
}

final geoService = GeoService();
