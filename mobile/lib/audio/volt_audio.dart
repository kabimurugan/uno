import 'dart:async';

import 'package:flutter/services.dart';

import '../fx_prefs.dart';
import 'sound_synth.dart';

/// Central SFX, BGM, and haptic feedback using synthesized PCM WAV buffers
/// dispatched over a lightweight platform channel (with safe test fallbacks).
abstract final class VoltAudio {
  static const _channel = MethodChannel('com.cardgame.card_game/audio');

  static bool _initialized = false;
  static bool _initializing = false;
  static bool _channelAvailable = true;

  static Future<void> init() async {
    if (_initialized || _initializing || !_channelAvailable) return;
    _initializing = true;
    try {
      FxPrefs.sound.addListener(_syncBgmFromPrefs);
      FxPrefs.bgm.addListener(_syncBgmFromPrefs);
      FxPrefs.bgmVolume.addListener(_syncBgmFromPrefs);
      FxPrefs.reduced.addListener(_syncBgmFromPrefs);

      final bank = <String, Uint8List>{
        'tap': SoundSynth.tap(),
        'join': SoundSynth.join(),
        'deal': SoundSynth.deal(),
        'slide': SoundSynth.slide(),
        'shuffle': SoundSynth.shuffle(),
        'play': SoundSynth.playCard(),
        'invalid': SoundSynth.invalid(),
        'turn': SoundSynth.turn(),
        'skip': SoundSynth.skip(),
        'reverse': SoundSynth.reverse(),
        'draw2': SoundSynth.drawTwo(),
        'wild': SoundSynth.wild(),
        'wild4': SoundSynth.wildFour(),
        'uno': SoundSynth.uno(),
        'win': SoundSynth.win(),
        'lose': SoundSynth.lose(),
      };
      await _channel.invokeMethod<void>('preload', {'sounds': bank});
      _initialized = true;
      await syncBgm();
    } on MissingPluginException {
      _channelAvailable = false;
    } on PlatformException {
      _channelAvailable = false;
    } finally {
      _initializing = false;
    }
  }

  static void _syncBgmFromPrefs() {
    unawaited(syncBgm());
  }

  static Future<void> syncBgm() async {
    if (!_channelAvailable) return;
    final shouldPlay =
        FxPrefs.sound.value && FxPrefs.bgm.value && !FxPrefs.reduced.value;
    try {
      if (shouldPlay) {
        await _channel.invokeMethod<void>('startBgm', {
          'data': SoundSynth.bgmLoop(),
          'volume': FxPrefs.bgmVolume.value,
        });
      } else {
        await _channel.invokeMethod<void>('stopBgm');
      }
    } on MissingPluginException {
      _channelAvailable = false;
    } on PlatformException {
      // Ignore transient platform audio issues
    }
  }

  static Future<void> tap() async {
    if (!_sfxOn) return;
    await _play('tap', fallback: SystemSoundType.click);
    await _haptic(HapticFeedback.selectionClick);
  }

  static Future<void> deal() async {
    if (!_sfxOn) return;
    await _play('deal', fallback: SystemSoundType.click);
    await _haptic(HapticFeedback.lightImpact);
  }

  static Future<void> slide() async {
    if (!_sfxOn) return;
    await _play('slide', fallback: SystemSoundType.click);
    await _haptic(HapticFeedback.selectionClick);
  }

  static Future<void> shuffle() async {
    if (!_sfxOn) return;
    await _play('shuffle', fallback: SystemSoundType.click);
    await _haptic(HapticFeedback.mediumImpact);
  }

  static Future<void> playCard() async {
    if (!_sfxOn) return;
    await _play('play', fallback: SystemSoundType.click);
    await _haptic(HapticFeedback.mediumImpact);
  }

  static Future<void> invalid() async {
    if (!_sfxOn) return;
    await _play('invalid', fallback: SystemSoundType.alert);
    await _haptic(HapticFeedback.heavyImpact);
  }

  static Future<void> turn() async {
    if (!_sfxOn) return;
    await _play('turn', fallback: SystemSoundType.click);
    await _haptic(HapticFeedback.selectionClick);
  }

  static Future<void> skip() async {
    if (!_sfxOn) return;
    await _play('skip', fallback: SystemSoundType.alert);
    await _haptic(HapticFeedback.mediumImpact);
  }

  static Future<void> reverse() async {
    if (!_sfxOn) return;
    await _play('reverse', fallback: SystemSoundType.alert);
    await _haptic(HapticFeedback.mediumImpact);
  }

  static Future<void> drawTwo() async {
    if (!_sfxOn) return;
    await _play('draw2', fallback: SystemSoundType.alert);
    await _haptic(HapticFeedback.heavyImpact);
  }

  static Future<void> wild() async {
    if (!_sfxOn) return;
    await _play('wild', fallback: SystemSoundType.alert);
    await _haptic(HapticFeedback.mediumImpact);
  }

  static Future<void> wildFour() async {
    if (!_sfxOn) return;
    await _play('wild4', fallback: SystemSoundType.alert);
    await _haptic(HapticFeedback.heavyImpact);
  }

  static Future<void> special() async {
    if (!_sfxOn) return;
    await _play('wild', fallback: SystemSoundType.alert);
    await _haptic(HapticFeedback.heavyImpact);
  }

  static Future<void> uno() async {
    if (!_sfxOn) return;
    await _play('uno', fallback: SystemSoundType.alert);
    await _haptic(HapticFeedback.heavyImpact);
  }

  static Future<void> win() async {
    if (!_sfxOn) return;
    await _play('win', fallback: SystemSoundType.alert);
    await _haptic(HapticFeedback.heavyImpact);
  }

  static Future<void> lose() async {
    if (!_sfxOn) return;
    await _play('lose', fallback: SystemSoundType.alert);
    await _haptic(HapticFeedback.mediumImpact);
  }

  static Future<void> join() async {
    if (!_sfxOn) return;
    await _play('join', fallback: SystemSoundType.click);
    await _haptic(HapticFeedback.lightImpact);
  }

  static Future<void> _play(
    String name, {
    SystemSoundType? fallback,
  }) async {
    if (_channelAvailable && _initialized) {
      try {
        await _channel.invokeMethod<void>('playSfx', {
          'name': name,
          'volume': FxPrefs.sfxVolume.value,
        });
        return;
      } on MissingPluginException {
        _channelAvailable = false;
      } on PlatformException {
        // Fall back to system sound
      }
    }
    if (fallback != null) {
      try {
        await SystemSound.play(fallback);
      } catch (_) {}
    }
  }

  static bool get _sfxOn =>
      FxPrefs.sound.value && FxPrefs.sfx.value && !FxPrefs.reduced.value;

  static Future<void> _haptic(Future<void> Function() fn) async {
    if (!FxPrefs.haptics.value || FxPrefs.reduced.value) return;
    try {
      await fn();
    } catch (_) {}
  }
}
