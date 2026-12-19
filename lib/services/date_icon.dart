// লঞ্চার আইকনে আজকের তারিখ (Google Calendar-এর মতো)। নেটিভ অংশ: android_overlay/kotlin/DateIcon.kt
import 'package:flutter/services.dart';

class DateIconService {
  static const _ch = MethodChannel('com.mycalendar/date_icon');

  /// চালু/বন্ধ জানায়; চালু থাকলে নেটিভ নিজে প্রতি মধ্যরাতে আইকন বদলায় (অ্যাপ বন্ধ থাকলেও)
  /// style: 0 = ইংরেজি (17), 1 = বাংলা (১৭), 2 = আরবি সংখ্যা (١٧)
  /// font: 0..২ — প্রতিটি স্টাইলের তিনটি ফন্টের একটি
  Future<void> setEnabled(bool on, [int style = 0, int font = 0]) async {
    try {
      await _ch.invokeMethod('set', {'on': on, 'style': style, 'font': font});
    } catch (_) {}
  }

  Future<void> refresh() async {
    try {
      await _ch.invokeMethod('refresh');
    } catch (_) {}
  }
}

final dateIcon = DateIconService();
