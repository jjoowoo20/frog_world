import 'dart:ui';

import 'package:flutter/material.dart';

import 'game/pond_controller.dart';
import 'game/prefs_store.dart';
import 'screens/pond_screen.dart';

/// 개발용 스위치. 예: flutter run --dart-define=SPEED=60 --dart-define=HOUR=21
/// DEV=true로 만든 웹 빌드에서는 주소 뒤에 ?speed=60&hour=21 로도 바꿀 수 있다.
const _dev = bool.fromEnvironment('DEV');
const _speed = String.fromEnvironment('SPEED');
const _hour = String.fromEnvironment('HOUR');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = _dev ? Uri.base.queryParameters : const <String, String>{};
  final speed = double.tryParse(query['speed'] ?? _speed) ?? 1;
  final pond = PondController(
    store: PrefsStore(speed == 1 ? 'pond_v2' : 'pond_test'),
    speed: speed,
  );
  await pond.load();
  runApp(
    FrogWorldApp(
      pond: pond,
      fixedHour: double.tryParse(query['hour'] ?? _hour),
    ),
  );
}

class FrogWorldApp extends StatelessWidget {
  const FrogWorldApp({super.key, required this.pond, this.fixedHour});

  final PondController pond;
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
      home: PondScreen(pond: pond, fixedHour: fixedHour),
    );
  }
}
