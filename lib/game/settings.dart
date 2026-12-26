import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'pond_controller.dart';

/// 사용자가 켜고 끄는 것들.
class Settings extends ChangeNotifier {
  Settings([this._store]);

  final PondStore? _store;
  bool _sound = true, _awake = true;

  bool get sound => _sound;

  /// 연못을 보는 동안 화면이 저절로 꺼지지 않게 한다.
  bool get awake => _awake;

  set sound(bool v) => _change(() => _sound = v);
  set awake(bool v) => _change(() => _awake = v);

  Future<void> load() async {
    try {
      final raw = await _store?.read();
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      _sound = data['sound'] as bool? ?? true;
      _awake = data['awake'] as bool? ?? true;
    } catch (e) {
      debugPrint('설정을 읽지 못해 기본값을 씁니다: $e');
    }
  }

  void _change(VoidCallback set) {
    set();
    notifyListeners();
    _store
        ?.write(jsonEncode({'sound': _sound, 'awake': _awake}))
        .catchError((Object e) => debugPrint('설정 저장 실패: $e'));
  }
}
