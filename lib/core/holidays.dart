import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'cal.dart';
import 'edition.dart';

const holidayTypeNames = {
  'govt': 'সরকারি ছুটি',
  'muslim': 'মুসলিম (আরবি মাস)',
  'hindu': 'হিন্দু',
  'buddhist': 'বৌদ্ধ',
  'christian': 'খ্রিস্টান',
  'local': 'স্থানীয় ছুটি (বর্তমান দেশ)',
  'other': 'অন্যান্য',
};

/// এই সংস্করণে দেখানোর মতো ছুটির ধরন (ইসলামিক হলে হিন্দু/বৌদ্ধ/খ্রিস্টান বাদ)
Map<String, String> get editionHolidayTypeNames => {
      for (final e in holidayTypeNames.entries)
        if (holidayTypeAllowed(e.key)) e.key: e.value,
    };

const holidayDefaultColors = {
  'govt': 0xFFD32F2F,
  'muslim': 0xFF2E7D32,
  'hindu': 0xFFEF6C00,
  'buddhist': 0xFFF9A825,
  'christian': 0xFF1565C0,
  'local': 0xFF00838F,
  'other': 0xFF6A1B9A,
};

class Holiday {
  final String key, name, type, note;
  final DateTime date;
  /// খালি = সারা দেশে। থাকলে শুধু এই জেলা/অঞ্চলের নামের সাথে মিললে দেখাবে।
  final List<String> regions;
  /// false হলে শুধু বিশেষ দিন/উৎসব (ছুটি নয়) — লাল রঙ হবে না
  final bool off;
  const Holiday({
    required this.key,
    required this.name,
    required this.type,
    required this.date,
    this.note = '',
    this.regions = const [],
    this.off = true,
  });

  Map<String, dynamic> toJson() => {
        'key': key,
        'name': name,
        'type': type,
        'date': ymd(date),
        'note': note,
        'regions': regions,
        'off': off,
      };

  factory Holiday.fromJson(Map<String, dynamic> m) => Holiday(
        key: (m['key'] ?? 'x_${m['date']}') as String,
        name: m['name'] as String,
        type: (m['type'] ?? 'govt') as String,
        date: parseYmd(m['date'] as String),
        note: (m['note'] ?? '') as String,
        regions: ((m['regions'] as List?) ?? const []).cast<String>(),
        off: (m['off'] ?? true) as bool,
      );
}

class _Rule {
  final String key, name, type;
  final bool off;
  const _Rule(this.key, this.name, this.type, [this.off = true]);
}

class HolidayService {
  final Map<String, List<Holiday>> _byDate = {};
  final Map<int, Set<String>> _keys = {};
  final Set<int> _loaded = {};
  final Set<int> _remoteTried = {};
  List<Holiday> custom = [];

  // অন্য দেশের সরকারি ছুটি (Nager.Date, ফ্রি): '$cc-$year' -> তারিখ -> তালিকা
  final Map<String, Map<String, List<Holiday>>> _local = {};
  final Set<String> _localTried = {};

  void _parseLocal(String cc, int y, String txt) {
    final list = jsonDecode(txt) as List;
    final map = <String, List<Holiday>>{};
    for (final e in list) {
      final m = e as Map<String, dynamic>;
      final types = (m['types'] as List?)?.cast<String>();
      if (types != null && types.isNotEmpty && !types.contains('Public')) continue;
      final date = m['date'] as String;
      final name = ((m['localName'] ?? m['name']) as String);
      final en = (m['name'] ?? '') as String;
      // global == false হলে শুধু নির্দিষ্ট রাজ্য/অঞ্চলের ছুটি; counties = ISO 3166-2 কোড তালিকা
      final regional = m['global'] == false;
      final counties = ((m['counties'] as List?) ?? const []).cast<String>();
      final note = [
        if (regional) 'আঞ্চলিক ছুটি',
        if (en != name) en,
      ].join(' • ');
      (map[date] ??= []).add(Holiday(
        key: 'local_${cc}_${date}_${name.hashCode}',
        name: name,
        type: 'local',
        date: parseYmd(date),
        note: note,
        regions: regional ? counties : const [],
      ));
    }
    _local['$cc-$y'] = map;
  }

  /// দেশ ও বছর অনুযায়ী ছুটি আনা (ক্যাশ + অনলাইন)। নতুন কিছু এলে true।
  Future<bool> ensureCountry(String cc, int y, SharedPreferences p) async {
    final key = '$cc-$y';
    var changed = false;
    if (!_local.containsKey(key)) {
      final cached = p.getString('nh_$key');
      if (cached != null) {
        try {
          _parseLocal(cc, y, cached);
          changed = true;
        } catch (_) {}
      }
    }
    if (_localTried.add(key)) {
      try {
        final r = await http
            .get(Uri.parse('https://date.nager.at/api/v3/PublicHolidays/$y/$cc'))
            .timeout(const Duration(seconds: 10));
        if (r.statusCode == 200) {
          final txt = utf8.decode(r.bodyBytes);
          _parseLocal(cc, y, txt);
          await p.setString('nh_$key', txt);
          changed = true;
        }
      } catch (_) {}
    }
    return changed;
  }

  // ইংরেজি তারিখে স্থির ছুটি: key = মাস*100 + দিন
  static const Map<int, _Rule> _fixed = {
    221: _Rule('shaheed', 'শহীদ দিবস ও আন্তর্জাতিক মাতৃভাষা দিবস', 'govt'),
    326: _Rule('independence', 'স্বাধীনতা ও জাতীয় দিবস', 'govt'),
    414: _Rule('boishakh1', 'পহেলা বৈশাখ (বাংলা নববর্ষ)', 'govt'),
    501: _Rule('mayday', 'মে দিবস', 'govt'),
    805: _Rule('july_uprising', 'জুলাই গণঅভ্যুত্থান দিবস', 'govt'),
    1216: _Rule('victory', 'বিজয় দিবস', 'govt'),
    1225: _Rule('christmas', 'বড়দিন', 'christian'),
  };

  // হিজরি তারিখে ছুটি/দিবস: key = মাস*100 + দিন
  static const Map<int, _Rule> _hijri = {
    110: _Rule('ashura', 'পবিত্র আশুরা', 'muslim'),
    312: _Rule('eid_miladunnabi', 'ঈদে মিলাদুন্নবী (সা.)', 'muslim'),
    727: _Rule('shab_e_meraj', 'শবে মেরাজ', 'muslim', false),
    815: _Rule('shab_e_barat', 'শবে বরাত', 'muslim'),
    901: _Rule('ramadan_start', 'রমজান মাস শুরু', 'muslim', false),
    927: _Rule('shab_e_qadr', 'শবে কদর', 'muslim'),
    1001: _Rule('eid_fitr', 'ঈদুল ফিতর', 'muslim'),
    1210: _Rule('eid_adha', 'ঈদুল আজহা', 'muslim'),
  };

  void _parse(int y, String txt) {
    final j = jsonDecode(txt) as Map<String, dynamic>;
    _byDate.removeWhere((k, _) => k.startsWith('$y-'));
    final keys = <String>{};
    for (final e in (j['holidays'] as List)) {
      final h = Holiday.fromJson(e as Map<String, dynamic>);
      keys.add(h.key);
      (_byDate[ymd(h.date)] ??= []).add(h);
    }
    _keys[y] = keys;
  }

  /// অ্যাপের ভেতরের/ক্যাশ করা JSON লোড (অফলাইনে কাজ করে)
  Future<bool> ensureLocal(int y, SharedPreferences p) async {
    if (!_loaded.add(y)) return false;
    String? txt = p.getString('hol_$y');
    if (txt == null) {
      try {
        txt = await rootBundle.loadString('assets/holidays/$y.json');
      } catch (_) {}
    }
    if (txt == null) return false;
    try {
      _parse(y, txt);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// GitHub raw URL থেকে নতুন তালিকা আনা। base উদাহরণ:
  /// https://raw.githubusercontent.com/USER/REPO/main/holidays
  Future<bool> refreshRemote(int y, SharedPreferences p, String base) async {
    if (base.trim().isEmpty || !_remoteTried.add(y)) return false;
    try {
      final r = await http
          .get(Uri.parse('${base.trim().replaceAll(RegExp(r'/+$'), '')}/$y.json'))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return false;
      final txt = utf8.decode(r.bodyBytes);
      _parse(y, txt);
      await p.setString('hol_$y', txt);
      return true;
    } catch (_) {
      return false;
    }
  }

  void resetRemoteTries() => _remoteTried.clear();

  List<Holiday> on(DateTime d, int hijriAdj, [String? localCc]) {
    final date = dayOnly(d);
    final res = <Holiday>[];
    final keys = _keys[date.year] ?? const <String>{};

    res.addAll(_byDate[ymd(date)] ?? const []);

    final f = _fixed[date.month * 100 + date.day];
    if (f != null && !keys.contains(f.key)) {
      res.add(Holiday(key: f.key, name: f.name, type: f.type, date: date, off: f.off));
    }

    final h = hijriOf(date, hijriAdj);
    final hr = _hijri[h.m * 100 + h.d];
    if (hr != null && !keys.contains(hr.key)) {
      res.add(Holiday(
          key: hr.key,
          name: hr.name,
          type: hr.type,
          date: date,
          note: 'চাঁদ দেখার উপর নির্ভরশীল',
          off: hr.off));
    }

    for (final c in custom) {
      if (c.date == date) res.add(c);
    }

    if (localCc != null && localCc.isNotEmpty) {
      final lm = _local['$localCc-${date.year}']?[ymd(date)];
      if (lm != null) res.addAll(lm);
    }
    return res;
  }
}
