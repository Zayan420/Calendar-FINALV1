// সাধারণ অ্যাক্সিলেরোমিটার দিয়ে মোটামুটি গতির ধরন (স্থির/হাঁটা/গাড়ি) অনুমান — প্রকৃত activity-recognition নয়,
// শুধু দোয়ার প্রসঙ্গ বাছাইয়ে সাহায্যকারী একটি ইঙ্গিত। সিঁড়ি ওঠা/নামা বা বাথরুম সাধারণ সেন্সর দিয়ে নির্ভরযোগ্যভাবে
// বোঝা যায় না — তাই এগুলোর জন্য এক নজরে দোয়া কার্ডে ম্যানুয়াল বেছে নেওয়ার চিপ রাখা হয়েছে (dashboard.dart দেখুন)।
import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';

enum MotionState { still, walking, vehicle }

class MotionService {
  StreamSubscription? _sub;
  final List<double> _window = [];
  MotionState state = MotionState.still;
  void Function()? onChange;

  void start() {
    if (_sub != null) return;
    try {
      _sub = userAccelerometerEvents.listen((e) {
        final mag = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
        _window.add(mag);
        if (_window.length > 50) _window.removeAt(0);
        if (_window.length < 15) return;
        final mean = _window.reduce((a, b) => a + b) / _window.length;
        final variance = _window.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) / _window.length;
        // রুক্ষ থ্রেশহোল্ড: হাঁটার তাল মাঝারি ওঠানামা তৈরি করে, গাড়িতে কম্পন কম কিন্তু স্থির নয়, স্থির অবস্থায় প্রায় শূন্য
        final next = variance < 0.15
            ? MotionState.still
            : (variance < 1.6 ? MotionState.vehicle : MotionState.walking);
        if (next != state) {
          state = next;
          onChange?.call();
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }
}

final motionService = MotionService();
