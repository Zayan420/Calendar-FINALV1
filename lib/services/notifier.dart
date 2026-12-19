// রিমাইন্ডার: ইভেন্ট, ডিউটি শিফট, ছুটির আগের দিন।
// আগামী ৪৫ দিনের রিমাইন্ডার প্রতিবার ডাটা বদলালে নতুন করে সাজানো হয়।
// সময় ডিভাইসের বর্তমান টাইমজোন অনুযায়ী (বিদেশে গেলে লোকেশন বদলের সাথে নতুন করে সাজানো হয়)।
import 'dart:typed_data';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../core/cal.dart';
import '../core/edition.dart';
import '../core/nafl.dart';
import 'app_state.dart';

/// সাধারণ নোটিফিকেশন
const _normalDetails = NotificationDetails(
  android: AndroidNotificationDetails(
    'reminders',
    'রিমাইন্ডার',
    channelDescription: 'ইভেন্ট, ডিউটি ও ছুটির রিমাইন্ডার',
    importance: Importance.high,
    priority: Priority.high,
    icon: 'ic_stat_calendar',
  ),
);

/// অ্যালার্ম ধাঁচ: অ্যালার্মের ভলিউমে বাজে (সাইলেন্ড/ভাইব্রেট মোডেও), বন্ধ না করা পর্যন্ত বারবার বাজে (timeout পর্যন্ত),
/// লক স্ক্রিনে পুরো পর্দায় দেখায়। (নতুন চ্যানেল আইডি — পুরনো চ্যানেলের সেটিং বদলানো যায় না বলে)
NotificationDetails _alarmDetailsFor(int timeoutMs) => NotificationDetails(
      android: AndroidNotificationDetails(
        'reminders_alarm',
        'অ্যালার্ম',
        channelDescription: 'ইভেন্ট, নামাজ ও নিষিদ্ধ সময়ের অ্যালার্ম',
        importance: Importance.max,
        priority: Priority.max,
        icon: 'ic_stat_calendar',
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 800, 500, 800, 500, 800]),
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
        visibility: NotificationVisibility.public,
        timeoutAfter: timeoutMs,
        additionalFlags: Int32List.fromList(<int>[4]), // FLAG_INSISTENT
        actions: const [
          AndroidNotificationAction('stop', 'বন্ধ করুন', cancelNotification: true, showsUserInterface: true),
        ],
      ),
    );

final _alarmDetails = _alarmDetailsFor(60000);

/// সময়সহ ইভেন্টের অ্যালার্ম: একটানা ৫ মিনিট বাজে, তারপর ৩০ মিনিট বন্ধ, আবার ৫ মিনিট — এভাবে চলে
const _evRingMin = 5;
const _evGapMin = 30;
const _evMaxRepeats = 8; // প্রথমটা বাদে সর্বোচ্চ কয়টা পুনরাবৃত্তি
const _evRepeatBase = 100000; // পুনরাবৃত্তির আইডি পরিসর (সাধারণ আইডির সাথে না মেলার জন্য)

class Notifier {
  final FlutterLocalNotificationsPlugin _p = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool alarmStyle = true; // rescheduleAll-এ AppState থেকে সেট হয়

  NotificationDetails get _details => alarmStyle ? _alarmDetails : _normalDetails;
  static const _horizonDays = 45;
  static const _maxCount = 400;

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      await _p.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_calendar'),
        ),
        // নোটিফিকেশনে ট্যাপ বা "বন্ধ করুন" চাপলে ওই ইভেন্টের পরের সব পুনরাবৃত্তি বাতিল
        onDidReceiveNotificationResponse: (r) => _stopRepeats(r.payload),
      );
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  /// payload: 'ev:<গ্রুপ আইডি>:<পুনরাবৃত্তি সংখ্যা>'
  void _stopRepeats(String? payload) {
    if (payload == null || !payload.startsWith('ev:')) return;
    final parts = payload.split(':');
    if (parts.length < 3) return;
    final g = int.tryParse(parts[1]);
    final n = int.tryParse(parts[2]);
    if (g == null || n == null) return;
    for (var k = 1; k <= n; k++) {
      _p.cancel(_evRepeatBase + g * 10 + k);
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _p
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// নোটিফিকেশন (ও দরকার হলে এক্স্যাক্ট অ্যালার্ম) অনুমতি চায়। সফল হলে true।
  Future<bool> requestPermission() async {
    final a = _android;
    if (a == null) return false;
    final ok = await a.requestNotificationsPermission() ?? false;
    try {
      final can = await a.canScheduleExactNotifications();
      if (can == false) await a.requestExactAlarmsPermission();
    } catch (_) {}
    try {
      await a.requestFullScreenIntentPermission();
    } catch (_) {}
    return ok;
  }

  Future<bool> hasPermission() async =>
      await _android?.areNotificationsEnabled() ?? false;

  Future<void> test() async {
    if (!_ready) return;
    await _p.show(
      0,
      'টেস্ট রিমাইন্ডার',
      'রিমাইন্ডার ঠিকভাবে কাজ করছে ✓',
      _details,
    );
  }

  /// ১ মিনিট পরে বাজবে — অ্যালার্ম সত্যিই কাজ করছে কিনা যাচাই (অ্যাপ বন্ধ করে ফোন লক করে অপেক্ষা করুন)
  Future<bool> testIn1Minute(bool alarm) async {
    if (!_ready) return false;
    alarmStyle = alarm;
    try {
      final when = tz.TZDateTime.from(DateTime.now().add(const Duration(minutes: 1)), tz.UTC);
      await _p.zonedSchedule(
        9999,
        'টেস্ট অ্যালার্ম',
        'অ্যালার্ম ঠিকভাবে বাজছে ✓',
        when,
        _details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _schedule(int id, String title, String body, tz.TZDateTime when,
      {NotificationDetails? details, String? payload}) async {
    try {
      await _p.zonedSchedule(
        id,
        title,
        body,
        when,
        details ?? _details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {
      try {
        await _p.zonedSchedule(
          id,
          title,
          body,
          when,
          details ?? _details,
          payload: payload,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } catch (_) {}
    }
  }

  /// d-এর তারিখে ডিভাইসের স্থানীয় ঘড়ির minuteOfDay সময়কে নির্দিষ্ট মুহূর্তে রূপান্তর
  tz.TZDateTime _at(DateTime d, int minuteOfDay) =>
      tz.TZDateTime.from(DateTime(d.year, d.month, d.day, 0, minuteOfDay), tz.UTC);

  Future<void> rescheduleAll(AppState s) async {
    if (!_ready) return;
    alarmStyle = s.alarmStyle;
    try {
      await _p.cancelAll();
      final now = DateTime.now();
      final today = DateTime.utc(now.year, now.month, now.day);
      final ds = s.digitStyle;
      var id = 1;

      for (var i = 0; i < _horizonDays && id < _maxCount; i++) {
        final d = addDays(today, i);
        final info = s.info(d);

        // ১) ইভেন্ট
        for (final e in info.events) {
          if (e.remind < 0 || id >= _maxCount) continue;
          final base = e.allDay ? s.allDayRemindAt : e.startMin;
          final when = _at(d, base).subtract(Duration(minutes: e.remind));
          if (!when.isAfter(now)) continue;
          final timeTxt = e.allDay
              ? 'সারাদিন'
              : '${fmtMin(e.startMin, ds)}–${fmtMin(e.endMin, ds)}';
          final body = e.note.isEmpty ? timeTxt : '$timeTxt\n${e.note}';
          if (!e.allDay && alarmStyle) {
            // সময়সহ ইভেন্ট: ৫ মিনিট বাজে → ৩০ মিনিট বিরতি → আবার ৫ মিনিট … (ইভেন্ট শেষ পর্যন্ত, সর্বোচ্চ ৮ বার পুনরাবৃত্তি)
            final g = id; // গ্রুপ আইডি = প্রথম অ্যালার্মের আইডি
            final endMin = e.endMin > e.startMin ? e.endMin : e.startMin + 24 * 60;
            final endAt = _at(d, endMin);
            final ring = _alarmDetailsFor(_evRingMin * 60 * 1000);
            const step = Duration(minutes: _evRingMin + _evGapMin);
            var reps = 0;
            for (var k = 1; k <= _evMaxRepeats; k++) {
              final w = when.add(step * k);
              if (!w.isBefore(endAt)) break;
              reps = k;
            }
            await _schedule(id++, e.title, body, when, details: ring, payload: 'ev:$g:$reps');
            for (var k = 1; k <= reps; k++) {
              await _schedule(_evRepeatBase + g * 10 + k, e.title, body, when.add(step * k),
                  details: ring, payload: 'ev:$g:$reps');
            }
          } else {
            await _schedule(id++, e.title, body, when);
          }
        }

        // ২) ডিউটি শিফট
        final sh = info.shift;
        if (s.shiftRemindMin >= 0 && sh != null && !sh.isOff && id < _maxCount) {
          final when = _at(d, sh.startMin).subtract(Duration(minutes: s.shiftRemindMin));
          if (when.isAfter(now)) {
            final lead = s.shiftRemindMin == 0
                ? 'এখন'
                : '${digits(s.shiftRemindMin, ds)} মিনিট পর';
            await _schedule(
              id++,
              '${sh.name} শিফট',
              '$lead শুরু • ${fmtMin(sh.startMin, ds)}–${fmtMin(sh.endMin, ds)}',
              when,
            );
          }
        }

        // ৩) নামাজের ওয়াক্ত (আগামী ৭ দিন) — বর্তমান স্থানের সময় অনুযায়ী
        if (showIslamFeatures && s.prayerRemind && i < 7) {
          final p = s.prayerOn(d);
          final offMin = (s.tzHoursFor(d) * 60).round();
          for (final e in p.list) {
            if (!e.isPrayer || id >= _maxCount) continue;
            final instant = e.time.subtract(Duration(minutes: offMin)); // UTC মুহূর্ত
            final when = tz.TZDateTime.from(instant, tz.UTC);
            if (!when.isAfter(now)) continue;
            await _schedule(id++, '${e.name} — নামাজের সময়',
                '${s.placeName} • নামাজের ওয়াক্ত শুরু হয়েছে', when);
          }
        }

        // ৩-ক) নফল নামায ও নিষিদ্ধ সময়ের রিমাইন্ডার (কার্ডে বেল চালু করা স্লট; আগামী ৭ দিন)
        if (showIslamFeatures && s.slotReminders.isNotEmpty && i < 7) {
          final p = s.prayerOn(d);
          final offMin = (s.tzHoursFor(d) * 60).round();
          for (final slot in [...naflSlots(p), ...forbiddenSlots(p)]) {
            if (!s.slotReminders.contains(slot.key) || id >= _maxCount) continue;
            final at = slot.remindAt;
            if (at == null) continue;
            final when = tz.TZDateTime.from(at.subtract(Duration(minutes: offMin)), tz.UTC);
            if (!when.isAfter(now)) continue;
            await _schedule(id++, slot.name, slot.remindBody, when);
          }
        }

        // ৩-খ) ফরজ নামাযের কার্ডের বেল (প্রতি ওয়াক্তের শুরুতে) ও "সতর্কতা সহ" (তাহাজ্জুদ, সাহরি শেষ, মাগরিব/ইফতার)
        if (showIslamFeatures && (s.slotReminders.any((k) => k.startsWith('p_')) || s.prayerAlerts) && i < 7) {
          final p = s.prayerOn(d);
          final offMin = (s.tzHoursFor(d) * 60).round();
          tz.TZDateTime? utc(DateTime wall) => tz.TZDateTime.from(wall.subtract(Duration(minutes: offMin)), tz.UTC);
          for (final slot in fardSlots(p, s.prayerOn(addDays(d, 1)).fajr)) {
            if (!s.slotReminders.contains(slot.key) || id >= _maxCount) continue;
            final when = utc(slot.start!);
            if (when == null || !when.isAfter(now)) continue;
            await _schedule(id++, slot.name, slot.remindBody, when);
          }
          if (s.prayerAlerts) {
            final alerts = <(String, String, DateTime?)>[
              ('তাহাজ্জুদ', 'তাহাজ্জুদের সময় — রাতের শেষ অংশ শুরু', naflSlots(p).first.remindAt),
              ('সাহরি শেষ', 'সাহরির সময় শেষ হয়েছে (ফজরের ওয়াক্ত আসন্ন)', p.fajr.subtract(const Duration(minutes: 5))),
              ('মাগরিব — ইফতার', 'ইফতারের সময় হয়েছে', p.maghrib),
            ];
            for (final a in alerts) {
              if (a.$3 == null || id >= _maxCount) continue;
              final when = utc(a.$3!);
              if (when == null || !when.isAfter(now)) continue;
              await _schedule(id++, a.$1, a.$2, when);
            }
          }
        }

        // ৪) ছুটির আগের দিন সন্ধ্যা ৮টায়
        if (s.holidayEve && info.holidays.any((h) => h.off) && id < _maxCount) {
          final when = _at(addDays(d, -1), 20 * 60);
          if (when.isAfter(now)) {
            await _schedule(
              id++,
              'কাল ছুটি',
              info.holidays.map((h) => h.name).join(' • '),
              when,
            );
          }
        }
      }
    } catch (_) {
      // রিমাইন্ডার সাজাতে সমস্যা হলে অ্যাপ চলবে
    }
  }
}

final notifier = Notifier();
