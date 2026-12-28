import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class AudioService {
  AudioPlayer? _sfxPlayer;
  AudioPlayer? _ambiencePlayer;
  bool sfxEnabled = true;
  bool ambienceEnabled = true;
  bool hapticsEnabled = true;

  void configure({
    required bool sfx,
    required bool haptics,
    bool ambience = true,
  }) {
    sfxEnabled = sfx;
    hapticsEnabled = haptics;
    ambienceEnabled = ambience;
    if (!ambienceEnabled) {
      stopAmbience();
    }
  }

  AudioPlayer get _player => _sfxPlayer ??= AudioPlayer();
  AudioPlayer get _ambPlayer => _ambiencePlayer ??= AudioPlayer();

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

  Future<void> startAmbience() async {
    if (!ambienceEnabled || !sfxEnabled) return;
    try {
      final p = _ambPlayer;
      await p.setReleaseMode(ReleaseMode.loop);
      await p.play(AssetSource('audio/crowd_ambience.wav'), volume: 0.16);
    } catch (_) {
      // Ignore on unsupported environments.
    }
  }

  Future<void> stopAmbience() async {
    try {
      await _ambiencePlayer?.stop();
    } catch (_) {
      // Ignore.
    }
  }

  void tap() {
    _play('ui_tap.wav', volume: 0.42);
    if (hapticsEnabled) HapticFeedback.selectionClick();
  }

  void swipe() {
    _play('ui_swipe.wav', volume: 0.35);
  }

  void bounce() {
    _play('pitch_bounce.wav', volume: 0.38);
  }

  void dot() {
    _play('dot.wav', volume: 0.52);
  }

  void batHit({bool perfect = false}) {
    _play(
      perfect ? 'bat_perfect.wav' : 'bat_hit.wav',
      volume: perfect ? 0.94 : 0.76,
    );
    if (hapticsEnabled) {
      perfect ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
    }
  }

  void edge() {
    _play('bat_edge.wav', volume: 0.58);
  }

  void boundary() {
    _play('boundary.wav', volume: 0.88);
    if (hapticsEnabled) HapticFeedback.mediumImpact();
  }

  void six() {
    _play('six.wav', volume: 0.94);
    if (hapticsEnabled) HapticFeedback.heavyImpact();
  }

  void wicket() {
    _play('wicket.wav', volume: 0.90);
    if (hapticsEnabled) HapticFeedback.heavyImpact();
  }

  void victory() {
    _play('victory.wav', volume: 0.88);
  }

  void defeat() {
    _play('defeat.wav', volume: 0.72);
  }

  void dispose() {
    _ambiencePlayer?.dispose();
    _sfxPlayer?.dispose();
  }
}
