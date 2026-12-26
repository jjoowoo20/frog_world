import 'package:shared_preferences/shared_preferences.dart';

import 'pond_controller.dart';

class PrefsStore implements PondStore {
  PrefsStore(this.key);

  /// 시간 배속으로 시험한 연못이 진짜 연못과 섞이지 않게 이름을 나눈다.
  final String key;
  final _prefs = SharedPreferencesAsync();

  @override
  Future<String?> read() => _prefs.getString(key);

  @override
  Future<void> write(String data) => _prefs.setString(key, data);
}
