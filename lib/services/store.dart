// ছোট JSON স্টোর: অভ্যাস, অগ্রাধিকার ম্যাট্রিক্স, বিশেষ দিন ইত্যাদির জন্য
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'app_state.dart';

class ModuleStore extends ChangeNotifier {
  dynamic read(String key, dynamic fallback) {
    try {
      final t = appState.prefs.getString('mod_$key');
      if (t == null) return fallback;
      return jsonDecode(t);
    } catch (_) {
      return fallback;
    }
  }

  Future<void> write(String key, dynamic value) async {
    await appState.prefs.setString('mod_$key', jsonEncode(value));
    notifyListeners();
  }
}

final store = ModuleStore();
