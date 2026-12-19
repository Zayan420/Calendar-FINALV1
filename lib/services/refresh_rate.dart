// স্ক্রিন রিফ্রেশ রেট (৬০ / ৯০ / ১২০ / ১৬৫ Hz বা অটো)। নেটিভ অংশ: android_overlay/kotlin/RefreshRate.kt
import 'package:flutter/services.dart';

class RefreshRateService {
  static const _ch = MethodChannel('com.mycalendar/refresh_rate');

  /// ফোনের সমর্থিত রেটগুলো (খালি = জানা যায়নি)
  Future<List<int>> supported() async {
    try {
      final r = await _ch.invokeMethod<List<dynamic>>('supported');
      return (r ?? const []).map((e) => (e as num).round()).toList();
    } catch (_) {
      return const [];
    }
  }

  /// [hz] = 0 মানে অটো। ফেরত দেয় যে রেট আসলে চাওয়া হয়েছে (০ = অটো/অজানা)
  Future<int> set(int hz) async {
    try {
      final r = await _ch.invokeMethod<num>('set', {'hz': hz.toDouble()});
      return (r ?? 0).round();
    } catch (_) {
      return 0;
    }
  }
}

final refreshRate = RefreshRateService();
