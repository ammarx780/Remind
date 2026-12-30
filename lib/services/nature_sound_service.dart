import 'package:audioplayers/audioplayers.dart';
import 'package:ionicons/ionicons.dart';
import 'package:flutter/material.dart';

/// Each sound file is its own enum value.
enum NatureSound {
  off,

  nature1,
  nature2,
  nature3,
  nature4,

  ocean1,
  ocean2,
  ocean3,

  rain1,
  rain2,
  rain3,
}

extension NatureSoundX on NatureSound {
  String get label {
    switch (this) {
      case NatureSound.off:     return 'Off';

      case NatureSound.nature1: return 'Nature 1';
      case NatureSound.nature2: return 'Nature 2';
      case NatureSound.nature3: return 'Nature 3';
      case NatureSound.nature4: return 'Nature 4';

      case NatureSound.ocean1:  return 'Ocean Waves 1';
      case NatureSound.ocean2:  return 'Ocean Waves 2';
      case NatureSound.ocean3:  return 'Ocean Waves 3';

      case NatureSound.rain1:   return 'Rain 1';
      case NatureSound.rain2:   return 'Rain 2';
      case NatureSound.rain3:   return 'Rain 3';
    }
  }

  IconData get iconData {
    switch (this) {
      case NatureSound.off:
        return Ionicons.volume_mute_outline;

      case NatureSound.nature1:
      case NatureSound.nature2:
      case NatureSound.nature3:
      case NatureSound.nature4:
        return Ionicons.leaf_outline;

      case NatureSound.ocean1:
      case NatureSound.ocean2:
      case NatureSound.ocean3:
        return Ionicons.water_outline;

      case NatureSound.rain1:
      case NatureSound.rain2:
      case NatureSound.rain3:
        return Ionicons.rainy_outline;
    }
  }

  /// Path relative to assets/
  String? get assetPath {
    switch (this) {
      case NatureSound.off:
        return null;

      case NatureSound.nature1:
        return 'audio/Nature 1.mp3';
      case NatureSound.nature2:
        return 'audio/Nature 2.mp3';
      case NatureSound.nature3:
        return 'audio/Nature 3.mp3';
      case NatureSound.nature4:
        return 'audio/Nature 4.mp3';

      case NatureSound.ocean1:
        return 'audio/Ocean waves 1.mp3';
      case NatureSound.ocean2:
        return 'audio/Ocean waves 2.mp3';
      case NatureSound.ocean3:
        return 'audio/Ocean waves 3.mp3';

      case NatureSound.rain1:
        return 'audio/rain 1.mp3'; // watch lowercase
      case NatureSound.rain2:
        return 'audio/rain 2.mp3';
      case NatureSound.rain3:
        return 'audio/Rain 3.mp3'; // matches your file exactly
    }
  }
}

/// Audio service (unchanged logic, just cleaner safety)
class NatureSoundService {
  final AudioPlayer _player = AudioPlayer();

  NatureSound _current = NatureSound.off;
  bool _playing = false;

  NatureSound get current => _current;
  bool get isPlaying => _playing;

  Future<void> play(NatureSound sound) async {
    _current = sound;

    if (sound == NatureSound.off) {
      _playing = false;
      await _player.stop();
      return;
    }

    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.play(AssetSource(sound.assetPath!));
    _playing = true;
  }

  Future<void> pause() async {
    if (_current == NatureSound.off) return;
    await _player.pause();
    _playing = false;
  }

  Future<void> resume() async {
    if (_current == NatureSound.off) return;
    await _player.resume();
    _playing = true;
  }

  Future<void> stop() async {
    await _player.stop();
    _playing = false;
  }

  Future<void> dispose() async {
    await _player.dispose();
  }
}