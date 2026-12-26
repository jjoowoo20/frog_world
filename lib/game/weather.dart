import 'dart:math' as math;

enum Weather { clear, rain, snow }

/// 세 시간마다 바뀌는 날씨. 같은 때에는 언제 켜도 같은 날씨다.
Weather weatherAt(DateTime at) {
  final block = DateTime.utc(at.year, at.month, at.day)
              .difference(DateTime.utc(2020))
              .inDays *
          8 +
      at.hour ~/ 3;
  final x = math.sin(block * 12.9898) * 43758.5453;
  final luck = x - x.floorToDouble();
  if (luck > .22) return Weather.clear;
  return at.month == 12 || at.month <= 2 ? Weather.snow : Weather.rain;
}
