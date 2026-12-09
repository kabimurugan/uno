import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum GraphicsQuality { low, medium, high }

/// Local visual / audio preferences persisted across restarts.
abstract final class FxPrefs {
  static final ValueNotifier<bool> reduced = ValueNotifier(false);
  static final ValueNotifier<bool> sound = ValueNotifier(true);
  static final ValueNotifier<bool> bgm = ValueNotifier(true);
  static final ValueNotifier<bool> sfx = ValueNotifier(true);
  static final ValueNotifier<bool> haptics = ValueNotifier(true);
  static final ValueNotifier<GraphicsQuality> quality = ValueNotifier(
    GraphicsQuality.medium,
  );

  static const _kReduced = 'fx_reduced';
  static const _kSound = 'fx_sound';
  static const _kBgm = 'fx_bgm';
  static const _kSfx = 'fx_sfx';
  static const _kHaptics = 'fx_haptics';
  static const _kQuality = 'fx_quality';

  static int get particleBudget {
    if (reduced.value) return 0;
    return switch (quality.value) {
      GraphicsQuality.low => 0,
      GraphicsQuality.medium => 16,
      GraphicsQuality.high => 40,
    };
  }

  static bool get allowHeavyFx =>
      !reduced.value && quality.value == GraphicsQuality.high;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    reduced.value = prefs.getBool(_kReduced) ?? false;
    sound.value = prefs.getBool(_kSound) ?? true;
    bgm.value = prefs.getBool(_kBgm) ?? true;
    sfx.value = prefs.getBool(_kSfx) ?? true;
    haptics.value = prefs.getBool(_kHaptics) ?? true;
    final q = prefs.getString(_kQuality);
    quality.value = switch (q) {
      'low' => GraphicsQuality.low,
      'high' => GraphicsQuality.high,
      _ => GraphicsQuality.medium,
    };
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

  static Future<void> setBgm(bool value) async {
    bgm.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kBgm, value);
  }

  static Future<void> setSfx(bool value) async {
    sfx.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSfx, value);
  }

  static Future<void> setHaptics(bool value) async {
    haptics.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kHaptics, value);
  }

  static Future<void> setQuality(GraphicsQuality value) async {
    quality.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kQuality, switch (value) {
      GraphicsQuality.low => 'low',
      GraphicsQuality.medium => 'medium',
      GraphicsQuality.high => 'high',
    });
  }
}
