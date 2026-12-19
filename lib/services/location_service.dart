// লোকেশন: অনুমতি, GPS অন/অফ ধরা, নেটওয়ার্ক (মোবাইল ডাটা/ওয়াইফাই) বদলালে নতুন করে চেক।
// অ্যাপ চালু থাকা অবস্থায় (ব্যাকগ্রাউন্ডে থাকলেও প্রসেস বেঁচে থাকলে) কাজ করে।
import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'app_state.dart';
import 'weather_service.dart';

class LocationService {
  StreamSubscription? _svcSub;
  StreamSubscription? _netSub;
  DateTime? _lastTry;

  /// সফল হলে null, নইলে সমস্যার বিবরণ
  Future<String?> refresh(AppState s, {bool askPermission = false}) async {
    if (!s.useGps) return null;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return 'ফোনের লোকেশন (GPS) বন্ধ আছে — চালু করুন';
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && askPermission) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        return 'লোকেশন অনুমতি স্থায়ীভাবে বন্ধ — অ্যাপ সেটিংস থেকে চালু করুন';
      }
      if (perm == LocationPermission.denied) return 'লোকেশন অনুমতি দেওয়া হয়নি';

      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 20),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }
      if (pos == null) return 'লোকেশন পাওয়া যায়নি';
      await _apply(s, pos);
      return null;
    } catch (e) {
      return 'লোকেশন ত্রুটি: $e';
    }
  }

  /// নতুন অবস্থান বসানো — প্রতি মিনিটে ডাকলেও অকারণে সেভ/অ্যালার্ম পুনর্বিন্যাস হয় না:
  /// শুধু ~২০০ মিটার সরলে, ১০ মিনিটের বেশি পুরনো হলে, বা জায়গার নাম/দেশ অজানা থাকলে পুরোটা আপডেট
  Future<void> _apply(AppState s, Position pos) async {
    final moved = Geolocator.distanceBetween(s.lat, s.lon, pos.latitude, pos.longitude);
    final stale = s.locationAt == null || DateTime.now().difference(s.locationAt!).inMinutes >= 10;
    final unknown = s.countryCode.isEmpty || s.placeName == 'আপনার বর্তমান অবস্থান';
    if (moved > 200 || stale || unknown || s.tzName.isNotEmpty) {
      await s.setGpsLocation(pos.latitude, pos.longitude);
      weatherService.refresh(s, force: true);
    } else {
      s.locationAt = DateTime.now(); // একই জায়গা — শুধু \"সর্বশেষ আপডেট\" সময়
    }
  }

  // ---- ব্যাকগ্রাউন্ড: ফোরগ্রাউন্ড সার্ভিস (স্থায়ী নোটিফিকেশন) দিয়ে অ্যাপ প্রসেস বাঁচিয়ে রাখা ----
  StreamSubscription<Position>? _posSub;
  bool get backgroundRunning => _posSub != null;

  Future<void> stopBackground() async {
    await _posSub?.cancel();
    _posSub = null;
  }

  /// অ্যাপ খোলা অবস্থায় চালু করতে হয় (Android-এর নিয়ম)। অনুমতি/GPS না থাকলে চুপচাপ বাদ।
  Future<void> startBackground(AppState s) async {
    await stopBackground();
    if (!s.useGps || !s.keepAlive) return;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return;
      final settings = AndroidSettings(
        accuracy: LocationAccuracy.low,
        distanceFilter: 50,
        intervalDuration: const Duration(minutes: 1),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'আমার ক্যালেন্ডার',
          notificationText: 'লোকেশন, আবহাওয়া ও সময় নিজে আপডেট হচ্ছে',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
      _posSub = Geolocator.getPositionStream(locationSettings: settings).listen(
        (pos) {
          if (!s.useGps) return;
          // সেটিংসে বাছা ব্যবধানের আগে আবার বসানো হয় না (ব্যাটারি/সেভ বাঁচাতে)
          final last = s.locationAt;
          if (last != null && DateTime.now().difference(last).inMinutes < s.locIntervalMin) return;
          _apply(s, pos);
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  void _maybeRefresh(AppState s) {
    final now = DateTime.now();
    if (_lastTry != null && now.difference(_lastTry!).inSeconds < 20) return;
    _lastTry = now;
    refresh(s);
  }

  /// লোকেশন সার্ভিস অন হলে অথবা নেটওয়ার্ক কানেক্ট হলে স্বয়ংক্রিয় চেক
  void startListening(AppState s) {
    _svcSub?.cancel();
    _netSub?.cancel();
    try {
      _svcSub = Geolocator.getServiceStatusStream().listen((st) {
        if (st == ServiceStatus.enabled) _maybeRefresh(s);
      });
    } catch (_) {}
    try {
      _netSub = Connectivity().onConnectivityChanged.listen((results) {
        final online = results.any((r) => r != ConnectivityResult.none);
        if (online) {
          _maybeRefresh(s);
          weatherService.refresh(s);
        }
      });
    } catch (_) {}
  }
}

final locationService = LocationService();
