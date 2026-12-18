import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum GraphicsQuality { low, medium, high }

/// Local visual, audio, and profile preferences persisted across restarts.
abstract final class FxPrefs {
  static final ValueNotifier<bool> reduced = ValueNotifier(false);
  static final ValueNotifier<bool> sound = ValueNotifier(true);
  static final ValueNotifier<bool> bgm = ValueNotifier(true);
  static final ValueNotifier<bool> sfx = ValueNotifier(true);
  static final ValueNotifier<double> bgmVolume = ValueNotifier(0.45);
  static final ValueNotifier<double> sfxVolume = ValueNotifier(0.85);
  static final ValueNotifier<bool> haptics = ValueNotifier(true);
  static final ValueNotifier<GraphicsQuality> quality = ValueNotifier(
    GraphicsQuality.medium,
  );
  static final ValueNotifier<String> playerName = ValueNotifier('');
  static final ValueNotifier<int> avatarIndex = ValueNotifier(0);
  static final ValueNotifier<bool> seenTutorial = ValueNotifier(false);

  static const _kReduced = 'fx_reduced';
  static const _kSound = 'fx_sound';
  static const _kBgm = 'fx_bgm';
  static const _kSfx = 'fx_sfx';
  static const _kBgmVol = 'fx_bgm_vol';
  static const _kSfxVol = 'fx_sfx_vol';
  static const _kHaptics = 'fx_haptics';
  static const _kQuality = 'fx_quality';
  static const _kName = 'player_name';
  static const _kAvatar = 'player_avatar';
  static const _kTutorial = 'seen_tutorial';

  static int get particleBudget {
    if (reduced.value) return 0;
    return switch (quality.value) {
      GraphicsQuality.low => 0,
      GraphicsQuality.medium => 20,
      GraphicsQuality.high => 46,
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
    bgmVolume.value = (prefs.getDouble(_kBgmVol) ?? 0.45).clamp(0.0, 1.0);
    sfxVolume.value = (prefs.getDouble(_kSfxVol) ?? 0.85).clamp(0.0, 1.0);
    haptics.value = prefs.getBool(_kHaptics) ?? true;
    playerName.value = prefs.getString(_kName) ?? '';
    avatarIndex.value = (prefs.getInt(_kAvatar) ?? 0).clamp(0, 7);
    seenTutorial.value = prefs.getBool(_kTutorial) ?? false;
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

  static Future<void> setBgmVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    bgmVolume.value = clamped;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kBgmVol, clamped);
  }

  static Future<void> setSfxVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    sfxVolume.value = clamped;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kSfxVol, clamped);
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

  static Future<void> setPlayerName(String value) async {
    final trimmed = value.trim();
    playerName.value = trimmed;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kName, trimmed);
  }

  static Future<void> setAvatarIndex(int value) async {
    final clamped = value.clamp(0, 7);
    avatarIndex.value = clamped;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kAvatar, clamped);
  }

  static Future<void> setSeenTutorial(bool value) async {
    seenTutorial.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kTutorial, value);
  }
}
