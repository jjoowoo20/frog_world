import 'package:shared_preferences/shared_preferences.dart';

import 'pond_controller.dart';

class PrefsStore implements PondStore {
  static const _key = 'pond_v1';
  final _prefs = SharedPreferencesAsync();

  @override
  Future<String?> read() => _prefs.getString(_key);

  @override
  Future<void> write(String data) => _prefs.setString(_key, data);
}
