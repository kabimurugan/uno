import 'dart:math' as math;
import 'dart:typed_data';

/// Pure-Dart procedural 16-bit PCM WAV synthesizer for original SFX and BGM.
abstract final class SoundSynth {
  static const int sampleRate = 22050;

  static Uint8List tap() => _synth(0.065, (t, dur) {
    final env = math.exp(-t * 58);
    final f = 920 - t * 4200;
    return math.sin(2 * math.pi * f * t) * env * 0.45;
  });

  static Uint8List join() => _synth(0.24, (t, dur) {
    final note1 = t < 0.11 ? _tone(523.25, t, 18) : 0.0;
    final note2 = t >= 0.08 ? _tone(659.25, t - 0.08, 14) : 0.0;
    return (note1 + note2) * 0.42;
  });

  static Uint8List deal() => _synth(0.11, (t, dur) {
    final env = math.sin(math.pi * (t / dur)) * math.exp(-t * 14);
    final sweep = math.sin(2 * math.pi * (380 - t * 1800) * t);
    final hiss = _hashNoise((t * sampleRate).toInt()) * 0.55;
    return (sweep * 0.35 + hiss * 0.65) * env * 0.48;
  });

  static Uint8List slide() => _synth(0.085, (t, dur) {
    final env = math.sin(math.pi * (t / dur)) * math.exp(-t * 12);
    final sweep = math.sin(2 * math.pi * (280 + t * 2200) * t);
    final hiss = _hashNoise((t * sampleRate).toInt()) * 0.45;
    return (sweep * 0.3 + hiss * 0.7) * env * 0.38;
  });

  static Uint8List shuffle() => _synth(0.42, (t, dur) {
    // 7 rapid crisp card riffle flaps across 420ms
    final flapIdx = (t / 0.055).floor();
    final local = t - flapIdx * 0.055;
    final env = math.exp(-local * 65) * math.sin(math.pi * (t / dur));
    final snap = _hashNoise((t * sampleRate).toInt()) * 0.75;
    final body = math.sin(2 * math.pi * (260 + flapIdx * 18) * local) * 0.25;
    return (snap + body) * env * 0.6;
  });

  static Uint8List playCard() => _synth(0.12, (t, dur) {
    final thud = math.sin(2 * math.pi * (190 * math.exp(-t * 28)) * t) * math.exp(-t * 32);
    final snap = _hashNoise((t * sampleRate).toInt()) * math.exp(-t * 75);
    return (thud * 0.72 + snap * 0.42) * 0.65;
  });

  static Uint8List invalid() => _synth(0.22, (t, dur) {
    final pulse = (t < 0.09 || (t > 0.11 && t < 0.21)) ? 1.0 : 0.0;
    final f = t < 0.1 ? 155.0 : 120.0;
    final phase = (f * t) % 1.0;
    final saw = (phase * 2 - 1) * 0.5 + math.sin(2 * math.pi * f * t) * 0.5;
    return saw * pulse * math.exp(-((t % 0.11) * 16)) * 0.45;
  });

  static Uint8List turn() => _synth(0.28, (t, dur) {
    final a = _tone(587.33, t, 14) * 0.5;
    final b = t >= 0.09 ? _tone(880.0, t - 0.09, 11) * 0.6 : 0.0;
    return (a + b) * 0.42;
  });

  static Uint8List skip() => _synth(0.26, (t, dur) {
    final f = 780 * math.exp(-t * 7.5);
    final env = math.exp(-t * 14);
    final ping = t > 0.08 ? _tone(311.13, t - 0.08, 16) * 0.4 : 0.0;
    return (math.sin(2 * math.pi * f * t) * env * 0.55 + ping) * 0.5;
  });

  static Uint8List reverse() => _synth(0.32, (t, dur) {
    final u = t / dur;
    final f = 320 + 520 * math.sin(u * math.pi);
    final env = math.sin(u * math.pi);
    return (math.sin(2 * math.pi * f * t) * 0.65 +
            math.sin(4 * math.pi * f * t) * 0.2) *
        env *
        0.48;
  });

  static Uint8List drawTwo() => _synth(0.32, (t, dur) {
    final a = _tone(392.0, t, 15) * 0.55;
    final b = t >= 0.12 ? _tone(523.25, t - 0.12, 12) * 0.65 : 0.0;
    final pop = _hashNoise((t * sampleRate).toInt()) * math.exp(-t * 50) * 0.2;
    return (a + b + pop) * 0.5;
  });

  static Uint8List wild() => _synth(0.45, (t, dur) {
    const notes = [523.25, 659.25, 783.99, 987.77];
    var sum = 0.0;
    for (var i = 0; i < notes.length; i++) {
      final dt = t - i * 0.055;
      if (dt >= 0) sum += _tone(notes[i], dt, 8.5) * 0.35;
    }
    return sum * 0.55;
  });

  static Uint8List wildFour() => _synth(0.55, (t, dur) {
    final sub = math.sin(2 * math.pi * (140 * math.exp(-t * 4.5)) * t) * math.exp(-t * 5.5);
    final chord =
        _tone(261.63, t, 6) * 0.25 +
        _tone(392.0, t, 6) * 0.25 +
        (t > 0.08 ? _tone(587.33, t - 0.08, 7) * 0.3 : 0.0);
    final crack = _hashNoise((t * sampleRate).toInt()) * math.exp(-t * 28) * 0.25;
    return (sub * 0.55 + chord + crack) * 0.58;
  });

  static Uint8List uno() => _synth(0.5, (t, dur) {
    final c5 = _tone(523.25, t, 7);
    final e5 = t > 0.05 ? _tone(659.25, t - 0.05, 6.5) : 0.0;
    final g5 = t > 0.1 ? _tone(783.99, t - 0.1, 6) : 0.0;
    final c6 = t > 0.15 ? _tone(1046.5, t - 0.15, 5.5) : 0.0;
    return (c5 + e5 + g5 + c6) * 0.28;
  });

  static Uint8List win() => _synth(0.85, (t, dur) {
    const arp = [(0.0, 523.25), (0.11, 659.25), (0.22, 783.99), (0.34, 1046.5)];
    var sum = 0.0;
    for (final (start, freq) in arp) {
      final dt = t - start;
      if (dt >= 0) sum += _tone(freq, dt, 4.5) * 0.34;
    }
    return sum * 0.55;
  });

  static Uint8List lose() => _synth(0.65, (t, dur) {
    const notes = [(0.0, 392.0), (0.16, 349.23), (0.32, 311.13)];
    var sum = 0.0;
    for (final (start, freq) in notes) {
      final dt = t - start;
      if (dt >= 0) sum += _tone(freq, dt, 5.5) * 0.42;
    }
    return sum * 0.45;
  });

  static Uint8List? _cachedBgm;

  /// Seamless 8-second chill electronic arena loop (integer cycles -> zero click at wrap).
  static Uint8List bgmLoop() => _cachedBgm ??= _buildBgmLoop();

  static Uint8List _buildBgmLoop() {
    const dur = 8.0;
    // Snap frequencies to integer cycles over 8s so phase wraps cleanly.
    double q(double hz) => (hz * dur).round() / dur;
    final bassA = q(65.41); // C2
    final bassB = q(58.27); // Bb1
    final pad1 = q(196.0); // G3
    final pad2 = q(233.08); // Bb3
    final pad3 = q(293.66); // D4
    final chime = q(523.25); // C5

    return _synth(dur, (t, total) {
      final bassFreq = t < 4.0 ? bassA : bassB;
      final beat = (t * 2.0) % 1.0; // 120 BPM half-beat pulse
      final pulse = math.exp(-beat * 3.8);
      final bass = math.sin(2 * math.pi * bassFreq * t) * 0.24 * (0.45 + 0.55 * pulse);

      final breath = 0.65 + 0.35 * math.sin(2 * math.pi * (t / dur));
      final pad =
          (math.sin(2 * math.pi * pad1 * t) * 0.34 +
              math.sin(2 * math.pi * pad2 * t) * 0.32 +
              math.sin(2 * math.pi * pad3 * t) * 0.24) *
          0.16 *
          breath;

      // Soft sparkle every 2 seconds
      final barLocal = t % 2.0;
      final bell = math.sin(2 * math.pi * chime * t) * math.exp(-barLocal * 4.5) * 0.08;

      return bass + pad + bell;
    });
  }

  static double _tone(double freq, double dt, double decay) {
    final env = math.exp(-dt * decay) * (1 - math.exp(-dt * 180));
    return (math.sin(2 * math.pi * freq * dt) * 0.78 +
            math.sin(4 * math.pi * freq * dt) * 0.22) *
        env;
  }

  static double _hashNoise(int i) {
    var x = i * 374761393 + 668265263;
    x = (x ^ (x >> 13)) * 1274126177;
    x = x ^ (x >> 16);
    return (x & 0xFFFF) / 32768.0 - 1.0;
  }

  static Uint8List _synth(
    double durationSec,
    double Function(double t, double dur) sampleAt,
  ) {
    final numSamples = (durationSec * sampleRate).round();
    final dataBytes = numSamples * 2;
    final buf = ByteData(44 + dataBytes);

    // RIFF WAV header
    _writeAscii(buf, 0, 'RIFF');
    buf.setUint32(4, 36 + dataBytes, Endian.little);
    _writeAscii(buf, 8, 'WAVE');
    _writeAscii(buf, 12, 'fmt ');
    buf.setUint32(16, 16, Endian.little); // PCM
    buf.setUint16(20, 1, Endian.little); // Linear PCM
    buf.setUint16(22, 1, Endian.little); // Mono
    buf.setUint32(24, sampleRate, Endian.little);
    buf.setUint32(28, sampleRate * 2, Endian.little);
    buf.setUint16(32, 2, Endian.little);
    buf.setUint16(34, 16, Endian.little);
    _writeAscii(buf, 36, 'data');
    buf.setUint32(40, dataBytes, Endian.little);

    for (var i = 0; i < numSamples; i++) {
      final t = i / sampleRate;
      final v = sampleAt(t, durationSec).clamp(-0.98, 0.98);
      buf.setInt16(44 + i * 2, (v * 32767).round(), Endian.little);
    }
    return buf.buffer.asUint8List();
  }

  static void _writeAscii(ByteData buf, int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      buf.setUint8(offset + i, s.codeUnitAt(i));
    }
  }
}
