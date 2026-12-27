import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class AudioService {
  AudioPlayer? _sfxPlayer;
  bool sfxEnabled = true;
  bool hapticsEnabled = true;

  void configure({required bool sfx, required bool haptics}) {
    sfxEnabled = sfx;
    hapticsEnabled = haptics;
  }

  AudioPlayer get _player => _sfxPlayer ??= AudioPlayer();

  Future<void> _play(String file, {double volume = 0.75}) async {
    if (!sfxEnabled) return;
    try {
      final p = _player;
      await p.stop();
      await p.play(AssetSource('audio/$file'), volume: volume);
    } catch (_) {
      // Ignore audio errors on headless/unsupported environments.
    }
  }

  void tap() {
    _play('ui_tap.wav', volume: 0.45);
    if (hapticsEnabled) HapticFeedback.selectionClick();
  }

  void dot() {
    _play('dot.wav', volume: 0.55);
  }

  void batHit({bool perfect = false}) {
    _play(
      perfect ? 'bat_perfect.wav' : 'bat_hit.wav',
      volume: perfect ? 0.92 : 0.75,
    );
    if (hapticsEnabled) {
      perfect ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
    }
  }

  void edge() {
    _play('bat_edge.wav', volume: 0.6);
  }

  void boundary() {
    _play('boundary.wav', volume: 0.85);
    if (hapticsEnabled) HapticFeedback.mediumImpact();
  }

  void six() {
    _play('six.wav', volume: 0.92);
    if (hapticsEnabled) HapticFeedback.heavyImpact();
  }

  void wicket() {
    _play('wicket.wav', volume: 0.9);
    if (hapticsEnabled) HapticFeedback.heavyImpact();
  }

  void victory() {
    _play('victory.wav', volume: 0.85);
  }

  void defeat() {
    _play('defeat.wav', volume: 0.75);
  }

  void dispose() {
    _sfxPlayer?.dispose();
  }
}
