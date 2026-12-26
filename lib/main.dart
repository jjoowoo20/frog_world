import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'game/pond_controller.dart';
import 'game/prefs_store.dart';
import 'game/settings.dart';
import 'game/sound.dart';
import 'game/weather.dart';
import 'screens/pond_screen.dart';

/// 개발용 스위치. 예: flutter run --dart-define=SPEED=60 --dart-define=HOUR=21
/// DEV=true로 만든 웹 빌드에서는 주소 뒤에 ?speed=60&hour=21 로도 바꿀 수 있다.
/// ?event=40 을 붙이면 사건이 40배 자주, ?weather=rain 은 비, snow 는 눈.
const _dev = bool.fromEnvironment('DEV');
const _speed = String.fromEnvironment('SPEED');
const _hour = String.fromEnvironment('HOUR');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = _dev ? Uri.base.queryParameters : const <String, String>{};
  final speed = double.tryParse(query['speed'] ?? _speed) ?? 1;
  final hurry = double.tryParse(query['event'] ?? '') ?? 1;
  final pond = PondController(
    store: PrefsStore(speed == 1 && hurry == 1 ? 'pond_v2' : 'pond_test'),
    speed: speed,
  );
  await pond.load();
  final settings = Settings(PrefsStore('settings'));
  await settings.load();
  void keepAwake() => WakelockPlus.toggle(enable: settings.awake)
      .catchError((Object e) => debugPrint('화면 켜 두기를 바꾸지 못했습니다: $e'));
  settings.addListener(keepAwake);
  keepAwake();
  runApp(
    FrogWorldApp(
      pond: pond,
      settings: settings,
      sound: SpeakerSound(() => settings.sound),
      hurry: hurry,
      weather: Weather.values.asNameMap()[query['weather']],
      fixedHour: double.tryParse(query['hour'] ?? _hour),
    ),
  );
}

class FrogWorldApp extends StatelessWidget {
  FrogWorldApp({
    super.key,
    required this.pond,
    Settings? settings,
    this.sound = const PondSound(),
    this.fixedHour,
    this.weather,
    this.hurry = 1,
  }) : settings = settings ?? Settings();

  final PondController pond;
  final Settings settings;
  final PondSound sound;
  final double hurry;
  final Weather? weather;
  final double? fixedHour;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '프로그 월드',
      debugShowCheckedModeBanner: false,
      // 손가락처럼 마우스로도 끌어서 넘길 수 있게 한다.
      scrollBehavior: const MaterialScrollBehavior()
          .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4FAE8C)),
      ),
      home: PondScreen(
        pond: pond,
        settings: settings,
        sound: sound,
        fixedHour: fixedHour,
        hurry: hurry,
        weather: weather,
      ),
    );
  }
}
