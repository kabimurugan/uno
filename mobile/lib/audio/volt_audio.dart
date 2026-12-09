import 'package:flutter/services.dart';

import '../fx_prefs.dart';

/// Central SFX / haptic feedback. Uses system sounds + haptics (no large assets).
abstract final class VoltAudio {
  static Future<void> tap() async {
    if (!_sfxOn) return;
    await SystemSound.play(SystemSoundType.click);
    await _haptic(HapticFeedback.selectionClick);
  }

  static Future<void> deal() async {
    if (!_sfxOn) return;
    await SystemSound.play(SystemSoundType.click);
    await _haptic(HapticFeedback.lightImpact);
  }

  static Future<void> playCard() async {
    if (!_sfxOn) return;
    await SystemSound.play(SystemSoundType.click);
    await _haptic(HapticFeedback.mediumImpact);
  }

  static Future<void> special() async {
    if (!_sfxOn) return;
    await SystemSound.play(SystemSoundType.alert);
    await _haptic(HapticFeedback.heavyImpact);
  }

  static Future<void> uno() async {
    if (!_sfxOn) return;
    await SystemSound.play(SystemSoundType.alert);
    await _haptic(HapticFeedback.heavyImpact);
  }

  static Future<void> win() async {
    if (!_sfxOn) return;
    await SystemSound.play(SystemSoundType.alert);
    await _haptic(HapticFeedback.heavyImpact);
  }

  static Future<void> join() async {
    if (!_sfxOn) return;
    await SystemSound.play(SystemSoundType.click);
  }

  static bool get _sfxOn =>
      FxPrefs.sound.value && FxPrefs.sfx.value && !FxPrefs.reduced.value;

  static Future<void> _haptic(Future<void> Function() fn) async {
    if (!FxPrefs.haptics.value || FxPrefs.reduced.value) return;
    await fn();
  }
}
