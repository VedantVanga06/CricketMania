import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const int sampleRate = 16000;

void main() {
  Directory('assets/audio').createSync(recursive: true);

  // Sound effects (small 16-bit mono PCM WAV at 16 kHz)
  _writeWav('assets/audio/ui_tap.wav', _genTap());
  _writeWav('assets/audio/dot.wav', _genDot());
  _writeWav('assets/audio/bat_hit.wav', _genBatHit(power: 0.75));
  _writeWav('assets/audio/bat_perfect.wav', _genBatHit(power: 1.0, resonant: true));
  _writeWav('assets/audio/bat_edge.wav', _genEdge());
  _writeWav('assets/audio/stumps.wav', _genStumps());
  _writeWav('assets/audio/crowd_cheer.wav', _genCrowdCheer(duration: 0.9, peak: 0.45));
  _writeWav('assets/audio/boundary.wav', _genBoundary(isSix: false));
  _writeWav('assets/audio/six.wav', _genBoundary(isSix: true));
  _writeWav('assets/audio/wicket.wav', _genWicket());
  _writeWav('assets/audio/victory.wav', _genFanfare(win: true));
  _writeWav('assets/audio/defeat.wav', _genFanfare(win: false));

  // Generate launcher icons for Android mipmaps & web
  final densities = <String, int>{
    'android/app/src/main/res/mipmap-mdpi/ic_launcher.png': 48,
    'android/app/src/main/res/mipmap-hdpi/ic_launcher.png': 72,
    'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png': 96,
    'android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png': 144,
    'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png': 192,
    'web/icons/Icon-192.png': 192,
    'web/icons/Icon-512.png': 512,
  };
  for (final entry in densities.entries) {
    final file = File(entry.key);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(_generateIconPng(entry.value));
  }

  stdout.writeln('Generated 12 audio files and ${densities.length} launcher icons.');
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
  buffer.setUint32(16, 16, Endian.little); // PCM chunk size
  buffer.setUint16(20, 1, Endian.little); // PCM format
  buffer.setUint16(22, 1, Endian.little); // mono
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
  final len = (sampleRate * 0.06).round();
  final out = Float64List(len);
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final env = exp(-t * 95);
    out[i] = env * (0.45 * sin(2 * pi * 920 * t) + 0.25 * sin(2 * pi * 1480 * t));
  }
  return out;
}

Float64List _genDot() {
  final len = (sampleRate * 0.14).round();
  final out = Float64List(len);
  final rng = Random(11);
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final env = exp(-t * 36);
    out[i] = env * (0.4 * sin(2 * pi * 155 * t) + 0.15 * (rng.nextDouble() * 2 - 1));
  }
  return out;
}

Float64List _genBatHit({double power = 0.8, bool resonant = false}) {
  final dur = resonant ? 0.28 : 0.18;
  final len = (sampleRate * dur).round();
  final out = Float64List(len);
  final rng = Random(resonant ? 42 : 7);
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final woodEnv = exp(-t * 34);
    final crackEnv = exp(-t * 140);
    final wood =
        0.55 * sin(2 * pi * 260 * t) +
        0.35 * sin(2 * pi * 540 * t) +
        (resonant ? 0.28 * sin(2 * pi * 810 * t) : 0.12 * sin(2 * pi * 760 * t));
    final crack = (rng.nextDouble() * 2 - 1) * crackEnv * 0.65;
    final ping = resonant ? 0.25 * exp(-t * 14) * sin(2 * pi * 1046 * t) : 0.0;
    out[i] = (wood * woodEnv + crack + ping) * power;
  }
  return out;
}

Float64List _genEdge() {
  final len = (sampleRate * 0.09).round();
  final out = Float64List(len);
  final rng = Random(99);
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final env = exp(-t * 95);
    out[i] = env * (0.45 * (rng.nextDouble() * 2 - 1) + 0.35 * sin(2 * pi * 1900 * t));
  }
  return out;
}

Float64List _genStumps() {
  final len = (sampleRate * 0.42).round();
  final out = Float64List(len);
  final rng = Random(123);
  final hits = [0.0, 0.055, 0.12, 0.19, 0.27];
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    var val = 0.0;
    for (var h = 0; h < hits.length; h++) {
      final dt = t - hits[h];
      if (dt >= 0) {
        final env = exp(-dt * (55 + h * 12)) * (1.0 - h * 0.15);
        val += env *
            (0.45 * sin(2 * pi * (480 + h * 95) * dt) +
                0.35 * (rng.nextDouble() * 2 - 1));
      }
    }
    out[i] = val * 0.65;
  }
  return out;
}

Float64List _genCrowdCheer({double duration = 0.9, double peak = 0.45}) {
  final len = (sampleRate * duration).round();
  final out = Float64List(len);
  final rng = Random(2026);
  var lp = 0.0;
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final norm = t / duration;
    final env = sin(pi * norm) * (0.85 + 0.15 * sin(2 * pi * 6.5 * t));
    final noise = rng.nextDouble() * 2 - 1;
    // Simple low-pass filter to sound like stadium roar
    lp = lp * 0.78 + noise * 0.22;
    out[i] = lp * env * peak * 2.2;
  }
  return out;
}

Float64List _genBoundary({required bool isSix}) {
  final dur = isSix ? 1.05 : 0.78;
  final len = (sampleRate * dur).round();
  final out = _genCrowdCheer(duration: dur, peak: isSix ? 0.55 : 0.42);
  final notes = isSix ? [523.25, 659.25, 783.99, 1046.5] : [440.0, 554.37, 659.25];
  for (var n = 0; n < notes.length; n++) {
    final start = (n * 0.095 * sampleRate).round();
    final noteLen = (0.32 * sampleRate).round();
    for (var j = 0; j < noteLen && start + j < len; j++) {
      final t = j / sampleRate;
      final env = exp(-t * 7.5);
      out[start + j] += 0.22 * env * sin(2 * pi * notes[n] * t);
    }
  }
  return out;
}

Float64List _genWicket() {
  final stumps = _genStumps();
  final len = (sampleRate * 0.65).round();
  final out = Float64List(len);
  for (var i = 0; i < len; i++) {
    final t = i / sampleRate;
    final s = i < stumps.length ? stumps[i] : 0.0;
    final sting = 0.28 * exp(-t * 4.5) * sin(2 * pi * (290 - t * 140) * t);
    out[i] = (s + sting).clamp(-1.0, 1.0);
  }
  return out;
}

Float64List _genFanfare({required bool win}) {
  final notes = win ? [523.25, 659.25, 783.99, 1046.5] : [392.0, 349.23, 311.13, 261.63];
  final step = win ? 0.13 : 0.18;
  final len = (sampleRate * (notes.length * step + 0.4)).round();
  final out = Float64List(len);
  for (var n = 0; n < notes.length; n++) {
    final start = (n * step * sampleRate).round();
    final noteLen = (0.45 * sampleRate).round();
    for (var j = 0; j < noteLen && start + j < len; j++) {
      final t = j / sampleRate;
      final env = exp(-t * (win ? 5.5 : 4.2));
      out[start + j] += 0.28 * env *
          (sin(2 * pi * notes[n] * t) + 0.25 * sin(4 * pi * notes[n] * t));
    }
  }
  return out;
}

// --- Pure Dart PNG generator for original CricketMania launcher icons ---

Uint8List _generateIconPng(int size) {
  final pixels = Uint8List(size * size * 4);
  final cx = size * 0.5;
  final cy = size * 0.5;
  final rMax = size * 0.46;

  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final dx = x - cx;
      final dy = y - cy;
      final dist = sqrt(dx * dx + dy * dy);
      final idx = (y * size + x) * 4;

      // Dark navy gradient background
      final grad = y / size;
      var r = (10 + grad * 14).round();
      var g = (17 + grad * 22).round();
      var b = (36 + grad * 38).round();

      // Subtle glowing stadium ring
      if ((dist - rMax * 0.88).abs() < size * 0.032) {
        r = 25;
        g = 195;
        b = 125;
      }

      // Stylized diagonal cricket bat (warm cream/gold handle + blade)
      final rotX = dx * 0.72 + dy * 0.69;
      final rotY = -dx * 0.69 + dy * 0.72;
      final inBlade = rotX.abs() < size * 0.085 && rotY > -size * 0.08 && rotY < size * 0.31;
      final inHandle = rotX.abs() < size * 0.028 && rotY > -size * 0.34 && rotY <= -size * 0.07;
      if (inBlade) {
        r = 245;
        g = 197;
        b = 66;
        if (rotX < -size * 0.015) {
          r = 218;
          g = 166;
          b = 42;
        }
      } else if (inHandle) {
        r = 255;
        g = 107;
        b = 43;
      }

      // Cricket ball (vibrant orange-red with gold seam)
      final bdx = x - size * 0.62;
      final bdy = y - size * 0.36;
      final bDist = sqrt(bdx * bdx + bdy * bdy);
      final ballR = size * 0.145;
      if (bDist < ballR) {
        final light = (1.0 - (bdx + ballR * 0.35).abs() / (ballR * 1.4)).clamp(0.45, 1.0);
        r = (255 * light).round();
        g = (95 * light).round();
        b = (38 * light).round();
        // Ball seam highlight
        if ((bdx * 0.7 - bdy * 0.7).abs() < size * 0.016) {
          r = 255;
          g = 225;
          b = 140;
        }
      }

      // Rounded-corner mask
      final cornerR = size * 0.22;
      final px = x < cornerR ? cornerR - x : (x > size - cornerR ? x - (size - cornerR) : 0.0);
      final py = y < cornerR ? cornerR - y : (y > size - cornerR ? y - (size - cornerR) : 0.0);
      final alpha = (px * px + py * py > cornerR * cornerR) ? 0 : 255;

      pixels[idx] = r.clamp(0, 255);
      pixels[idx + 1] = g.clamp(0, 255);
      pixels[idx + 2] = b.clamp(0, 255);
      pixels[idx + 3] = alpha;
    }
  }

  return _encodePng(size, size, pixels);
}

Uint8List _encodePng(int width, int height, Uint8List rgba) {
  final raw = BytesBuilder(copy: false);
  for (var y = 0; y < height; y++) {
    raw.addByte(0); // filter type None
    raw.add(Uint8List.sublistView(rgba, y * width * 4, (y + 1) * width * 4));
  }
  final compressed = zlib.encode(raw.toBytes());

  final out = BytesBuilder(copy: false);
  out.add([137, 80, 78, 71, 13, 10, 26, 10]); // PNG signature

  final ihdr = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, 6) // RGBA
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  _writeChunk(out, 'IHDR', ihdr.buffer.asUint8List());
  _writeChunk(out, 'IDAT', Uint8List.fromList(compressed));
  _writeChunk(out, 'IEND', Uint8List(0));
  return out.toBytes();
}

void _writeChunk(BytesBuilder out, String type, Uint8List data) {
  final lenBytes = ByteData(4)..setUint32(0, data.length);
  out.add(lenBytes.buffer.asUint8List());
  final typeBytes = type.codeUnits;
  out.add(typeBytes);
  out.add(data);
  final crcData = BytesBuilder(copy: false)
    ..add(typeBytes)
    ..add(data);
  final crcBytes = ByteData(4)..setUint32(0, _crc32(crcData.toBytes()));
  out.add(crcBytes.buffer.asUint8List());
}

int _crc32(Uint8List data) {
  var crc = 0xFFFFFFFF;
  for (final byte in data) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      if ((crc & 1) != 0) {
        crc = (crc >> 1) ^ 0xEDB88320;
      } else {
        crc >>= 1;
      }
    }
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}
