import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'frog_catalog.dart';

/// 연못의 소리. 테스트에서는 이 조용한 기본형을 그대로 쓴다.
class PondSound {
  const PondSound();

  void croak(FrogId id) {}
  void plop() {}
  void chime() {}

  /// 밤 풀벌레를 켜고 끈다. 같은 값으로 여러 번 불러도 된다.
  void crickets(bool on) {}

  /// 빗소리.
  void rain(bool on) {}
}

class SpeakerSound extends PondSound {
  SpeakerSound(this._enabled) {
    // 듣던 음악을 끊지 않고, 무음 모드를 따른다.
    AudioPlayer.global
        .setAudioContext(AudioContextConfig(
          focus: AudioContextConfigFocus.mixWithOthers,
          respectSilence: true,
        ).build())
        .catchError(_shrug);
  }

  final bool Function() _enabled;
  final _voices = List.generate(4, (_) => AudioPlayer());
  final _night = AudioPlayer(), _shower = AudioPlayer();
  int _next = 0;
  final _looping = <String>{};

  static const _high = {
    FrogId.kid, FrogId.tree, FrogId.blush, FrogId.drop, FrogId.lotus,
    FrogId.strawberry, FrogId.bee, FrogId.glass, FrogId.firefly, FrogId.blossom,
  };
  static const _low = {
    FrogId.grandpa, FrogId.chubby, FrogId.moss, FrogId.pebble, FrogId.mud,
    FrogId.sleepy, FrogId.yawn, FrogId.galaxy,
  };

  /// 소리가 안 나도 연못은 계속 흘러야 한다.
  static void _shrug(Object e) => debugPrint('소리를 내지 못했습니다: $e');

  void _play(String name) {
    if (!_enabled()) return;
    final voice = _voices[_next++ % _voices.length];
    voice
        .stop()
        .then((_) => voice.play(AssetSource('sounds/$name.wav')))
        .catchError(_shrug);
  }

  @override
  void croak(FrogId id) => _play(_high.contains(id)
      ? 'croak_high'
      : _low.contains(id)
          ? 'croak_low'
          : 'croak_mid');

  @override
  void plop() => _play('plop');

  @override
  void chime() => _play('chime');

  @override
  void crickets(bool on) => _loop('crickets', _night, on);

  @override
  void rain(bool on) => _loop('rain', _shower, on);

  void _loop(String name, AudioPlayer player, bool on) {
    final want = on && _enabled();
    if (want == _looping.contains(name)) return;
    if (!want) {
      _looping.remove(name);
      player.stop().catchError(_shrug);
      return;
    }
    _looping.add(name);
    player
        .setReleaseMode(ReleaseMode.loop)
        .then((_) => player.play(AssetSource('sounds/$name.wav')))
        .catchError((Object e) {
      // 브라우저는 첫 터치 전에 소리를 막는다. 다음에 다시 켠다.
      _looping.remove(name);
      _shrug(e);
    });
  }
}
