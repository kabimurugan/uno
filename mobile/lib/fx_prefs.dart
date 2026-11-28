import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local visual preferences persisted across restarts.
abstract final class FxPrefs {
  static final ValueNotifier<bool> reduced = ValueNotifier(false);
  static final ValueNotifier<bool> sound = ValueNotifier(true);

  static const _kReduced = 'fx_reduced';
  static const _kSound = 'fx_sound';

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    reduced.value = prefs.getBool(_kReduced) ?? false;
    sound.value = prefs.getBool(_kSound) ?? true;
  }

  static Future<void> setReduced(bool value) async {
    reduced.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kReduced, value);
  }

  static Future<void> setSound(bool value) async {
    sound.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSound, value);
  }
}
