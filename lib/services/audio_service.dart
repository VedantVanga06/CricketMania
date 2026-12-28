import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class AudioService {
  AudioPlayer? _sfxPlayer;
  AudioPlayer? _ambiencePlayer;
  Future<void> _ambienceWork = Future.value();
  bool _wantAmbience = false;
  Object? _ambienceOwner;
  bool _disposed = false;
  int _sfxRequest = 0;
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
    if (!ambienceEnabled || !sfxEnabled) {
      stopAmbience();
    }
    if (!sfxEnabled) _sfxPlayer?.stop();
  }

  AudioPlayer get _player => _sfxPlayer ??= AudioPlayer();
  AudioPlayer get _ambPlayer => _ambiencePlayer ??= AudioPlayer();

  Future<void> _play(String file, {double volume = 0.75}) async {
    if (_disposed || !sfxEnabled) return;
    final request = ++_sfxRequest;
    try {
      final p = _player;
      await p.stop();
      if (_disposed || !sfxEnabled || request != _sfxRequest) return;
      await p.play(AssetSource('audio/$file'), volume: volume);
    } catch (_) {
      // Ignore audio errors on headless/unsupported environments.
    }
  }

  Future<void> startAmbience({Object? owner}) {
    if (_disposed || !ambienceEnabled || !sfxEnabled) {
      return _ambienceWork;
    }
    _ambienceOwner = owner;
    if (_wantAmbience) return _ambienceWork;
    _wantAmbience = true;
    return _ambienceWork = _ambienceWork.then((_) async {
      if (!_wantAmbience || _disposed) return;
      try {
        final p = _ambPlayer;
        await p.setReleaseMode(ReleaseMode.loop);
        if (!_wantAmbience || _disposed) return;
        await p.play(AssetSource('audio/crowd_ambience.wav'), volume: 0.16);
      } catch (_) {
        // Audio is optional on headless platforms.
      }
    });
  }

  Future<void> stopAmbience({Object? owner}) {
    if (owner != null && _ambienceOwner != owner) return _ambienceWork;
    _ambienceOwner = null;
    _wantAmbience = false;
    return _ambienceWork = _ambienceWork.then((_) async {
      try {
        await _ambiencePlayer?.stop();
      } catch (_) {
        // Audio is optional on headless platforms.
      }
    });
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

  void stumps() {
    _play('stumps.wav', volume: 0.92);
    if (hapticsEnabled) HapticFeedback.heavyImpact();
  }

  void victory() {
    _play('victory.wav', volume: 0.88);
  }

  void defeat() {
    _play('defeat.wav', volume: 0.72);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    stopAmbience().then((_) => _ambiencePlayer?.dispose());
    _sfxPlayer?.dispose();
  }
}
