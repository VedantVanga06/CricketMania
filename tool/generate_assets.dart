import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const int sampleRate = 22050;

void main() {
  Directory('assets/audio').createSync(recursive: true);

  // V2 Upgraded multi-layered synthesized cricket audio SFX (22.05 kHz mono 16-bit PCM)
  _writeWav('assets/audio/ui_tap.wav', _genTap());
  _writeWav('assets/audio/ui_swipe.wav', _genSwipe());
  _writeWav('assets/audio/dot.wav', _genDot());
  _writeWav('assets/audio/pitch_bounce.wav', _genBounce());
  _writeWav('assets/audio/bat_hit.wav', _genBatHit(power: 0.80, resonant: false));
  _writeWav('assets/audio/bat_perfect.wav', _genBatHit(power: 1.0, resonant: true));
  _writeWav('assets/audio/bat_edge.wav', _genEdge());
  _writeWav('assets/audio/stumps.wav', _genStumps());
  _writeWav('assets/audio/crowd_cheer.wav', _genCrowdCheer(duration: 1.15, peak: 0.50));
  _writeWav('assets/audio/crowd_ambience.wav', _genAmbienceLoop(duration: 3.2));
  _writeWav('assets/audio/boundary.wav', _genBoundary(isSix: false));
  _writeWav('assets/audio/six.wav', _genBoundary(isSix: true));
  _writeWav('assets/audio/wicket.wav', _genWicket());
  _writeWav('assets/audio/victory.wav', _genFanfare(win: true));
  _writeWav('assets/audio/defeat.wav', _genFanfare(win: false));

  stdout.writeln('Generated 15 V2 audio assets at ${sampleRate}Hz.');
}

void _writeWav(String path, Float64List samples) {
  final numSamples = samples.length;
  final dataSize = numSamples * 2;
  final buffer = ByteData(44 + dataSize);

  void writeAscii(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      buffer.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  writeAscii(0, 'RIFF');
  buffer.setUint32(4, 36 + dataSize, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  buffer.setUint32(16, 16, Endian.little);
  buffer.setUint16(20, 1, Endian.little);
  buffer.setUint16(22, 1, Endian.little);
  buffer.setUint32(24, sampleRate, Endian.little);
  buffer.setUint32(28, sampleRate * 2, Endian.little);
  buffer.setUint16(32, 2, Endian.little);
  buffer.setUint16(34, 16, Endian.little);
  writeAscii(36, 'data');
  buffer.setUint32(40, dataSize, Endian.little);

  for (var i = 0; i < numSamples; i++) {
    final clamped = samples[i].clamp(-1.0, 1.0);
    buffer.setInt16(44 + i * 2, (clamped * 32767).round(), Endian.little);
  }
  File(path).writeAsBytesSync(buffer.buffer.asUint8List());
}

Float64List _genTap() {
  final len = (sampleRate * 0.055).round();
  final out = Float64List(len);
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final env = exp(-t * 105);
    out[i] = env * (0.42 * sin(2 * pi * 740 * t) + 0.25 * sin(2 * pi * 1480 * t));
  }
  return out;
}

Float64List _genSwipe() {
  final len = (sampleRate * 0.09).round();
  final out = Float64List(len);
  final rng = Random(31);
  var lp = 0.0;
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final norm = t / 0.09;
    final env = sin(pi * norm) * 0.45;
    lp = lp * 0.72 + (rng.nextDouble() * 2 - 1) * 0.28;
    out[i] = env * (lp + 0.2 * sin(2 * pi * (320 + norm * 420) * t));
  }
  return out;
}

Float64List _genDot() {
  final len = (sampleRate * 0.14).round();
  final out = Float64List(len);
  final rng = Random(11);
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final env = exp(-t * 42);
    out[i] = env * (0.42 * sin(2 * pi * 165 * t) + 0.18 * (rng.nextDouble() * 2 - 1));
  }
  return out;
}

Float64List _genBounce() {
  final len = (sampleRate * 0.08).round();
  final out = Float64List(len);
  final rng = Random(23);
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final env = exp(-t * 78);
    out[i] = env * (0.40 * sin(2 * pi * (190 - t * 650) * t) + 0.22 * (rng.nextDouble() * 2 - 1));
  }
  return out;
}

/// Layered English willow crack: low body thump + woody formants + sharp transient snap + optional sweet-spot ring.
Float64List _genBatHit({double power = 0.85, bool resonant = false}) {
  final dur = resonant ? 0.34 : 0.20;
  final len = (sampleRate * dur).round();
  final out = Float64List(len);
  final rng = Random(resonant ? 42 : 7);
  var lp = 0.0;
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final bodyEnv = exp(-t * 28);
    final midEnv = exp(-t * 46);
    final snapEnv = exp(-t * 210);
    final body = 0.52 * sin(2 * pi * (215 - t * 140) * t) * bodyEnv;
    final willow = (0.40 * sin(2 * pi * 490 * t) + 0.28 * sin(2 * pi * 870 * t)) * midEnv;
    lp = lp * 0.45 + (rng.nextDouble() * 2 - 1) * 0.55;
    final snap = lp * snapEnv * 0.85;
    final sweetRing = resonant
        ? (0.20 * exp(-t * 11) * sin(2 * pi * 1180 * t) + 0.14 * exp(-t * 15) * sin(2 * pi * 1760 * t))
        : 0.0;
    out[i] = (body + willow + snap + sweetRing) * power;
  }
  return out;
}

Float64List _genEdge() {
  final len = (sampleRate * 0.09).round();
  final out = Float64List(len);
  final rng = Random(99);
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final env = exp(-t * 105);
    out[i] = env * (0.48 * (rng.nextDouble() * 2 - 1) + 0.36 * sin(2 * pi * 2100 * t));
  }
  return out;
}

Float64List _genStumps() {
  final len = (sampleRate * 0.48).round();
  final out = Float64List(len);
  final rng = Random(123);
  final hits = [0.0, 0.048, 0.11, 0.175, 0.25, 0.33];
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    var val = 0.0;
    for (var h = 0; h < hits.length; h++) {
      final dt = t - hits[h];
      if (dt >= 0) {
        final env = exp(-dt * (58 + h * 11)) * (1.0 - h * 0.12);
        val += env *
            (0.45 * sin(2 * pi * (520 + h * 110) * dt) +
                0.28 * sin(2 * pi * (1120 + h * 85) * dt) +
                0.30 * (rng.nextDouble() * 2 - 1));
      }
    }
    out[i] = val * 0.62;
  }
  return out;
}

Float64List _genCrowdCheer({double duration = 1.15, double peak = 0.50}) {
  final len = (sampleRate * duration).round();
  final out = Float64List(len);
  final rng = Random(2026);
  var lp1 = 0.0;
  var lp2 = 0.0;
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final norm = t / duration;
    final attack = norm < 0.12 ? norm / 0.12 : 1.0;
    final decay = norm > 0.55 ? (1.0 - norm) / 0.45 : 1.0;
    final swell = attack * decay * (0.86 + 0.14 * sin(2 * pi * 5.2 * t));
    final n = rng.nextDouble() * 2 - 1;
    lp1 = lp1 * 0.84 + n * 0.16;
    lp2 = lp2 * 0.62 + lp1 * 0.38;
    out[i] = lp2 * swell * peak * 2.5;
  }
  return out;
}

/// Soft low-volume seamless stadium crowd hum loop.
Float64List _genAmbienceLoop({double duration = 3.2}) {
  final len = (sampleRate * duration).round();
  final out = Float64List(len);
  final rng = Random(707);
  var lp = 0.0;
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final mod = 0.78 + 0.22 * sin(2 * pi * t / duration * 2);
    lp = lp * 0.92 + (rng.nextDouble() * 2 - 1) * 0.08;
    out[i] = lp * mod * 0.55;
  }
  // Crossfade ends for smooth looping
  final fade = (sampleRate * 0.25).round();
  for (var i = 0; i < fade; i++) {
    final w = i / fade;
    out[i] = out[i] * w + out[len - fade + i] * (1.0 - w);
  }
  return out;
}

Float64List _genBoundary({required bool isSix}) {
  final dur = isSix ? 1.30 : 0.92;
  final len = (sampleRate * dur).round();
  final out = _genCrowdCheer(duration: dur, peak: isSix ? 0.58 : 0.46);
  final notes = isSix
      ? [523.25, 659.25, 783.99, 1046.5, 1318.5]
      : [440.0, 554.37, 659.25, 880.0];
  for (var n = 0; n < notes.length; n++) {
    final start = (n * 0.085 * sampleRate).round();
    final noteLen = (0.38 * sampleRate).round();
    for (var j = 0; j < noteLen && start + j < len; j++) {
      final t = j / sampleRate;
      final env = exp(-t * 6.8);
      out[start + j] += 0.19 * env * (sin(2 * pi * notes[n] * t) + 0.3 * sin(4 * pi * notes[n] * t));
    }
  }
  return out;
}

Float64List _genWicket() {
  final stumps = _genStumps();
  final len = (sampleRate * 0.85).round();
  final out = Float64List(len);
  final rng = Random(515);
  var lp = 0.0;
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final s = i < stumps.length ? stumps[i] : 0.0;
    // Brief crowd gasp
    lp = lp * 0.82 + (rng.nextDouble() * 2 - 1) * 0.18;
    final gasp = lp * exp(-pow((t - 0.25) / 0.22, 2)) * 0.65;
    final sting = 0.26 * exp(-t * 4.2) * sin(2 * pi * (300 - t * 145) * t);
    out[i] = (s + gasp + sting).clamp(-1.0, 1.0);
  }
  return out;
}

Float64List _genFanfare({required bool win}) {
  final notes = win
      ? [523.25, 659.25, 783.99, 1046.5, 1318.5]
      : [392.0, 349.23, 311.13, 261.63];
  final step = win ? 0.115 : 0.18;
  final len = (sampleRate * (notes.length * step + 0.5)).round();
  final out = Float64List(len);
  for (var n = 0; n < notes.length; n++) {
    final start = (n * step * sampleRate).round();
    final noteLen = (0.52 * sampleRate).round();
    for (var j = 0; j < noteLen && start + j < len; j++) {
      final t = j / sampleRate;
      final env = exp(-t * (win ? 5.0 : 4.0));
      out[start + j] += 0.26 * env *
          (sin(2 * pi * notes[n] * t) + 0.28 * sin(4 * pi * notes[n] * t));
    }
  }
  return out;
}
