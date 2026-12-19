// ব্যাটারি অপটিমাইজেশন: চালু থাকলে অনেক ফোন অ্যাপ বন্ধ অবস্থায় অ্যালার্ম আটকে দেয়। নেটিভ অংশ: MainActivity.kt
import 'package:flutter/services.dart';

class PowerService {
  static const _ch = MethodChannel('com.mycalendar/power');

  Future<bool> isIgnoring() async {
    try {
      return (await _ch.invokeMethod<bool>('isIgnoring')) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestIgnore() async {
    try {
      return (await _ch.invokeMethod<bool>('requestIgnore')) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openAppSettings() async {
    try {
      return (await _ch.invokeMethod<bool>('openAppSettings')) ?? false;
    } catch (_) {
      return false;
    }
  }
}

final powerService = PowerService();
