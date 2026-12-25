import 'dart:math' as math;
import 'dart:ui';

import '../game/frog_catalog.dart';

/// 화면 높이를 1000으로 본 장면 좌표. x=0이 화면 가운데다.
/// 세로 폰이든 넓은 창이든 같은 그림이 옆으로 더 펼쳐질 뿐이다.
class Scene {
  Scene(this.size)
      : scale = size.height / 1000,
        halfW = size.width / size.height * 500;

  static const horizon = 268.0;
  static const shore = 352.0;

  final Size size;
  final double scale;
  final double halfW;

  double get spread => (halfW / 230).clamp(.8, 2.1);

  void enter(Canvas canvas) {
    canvas.translate(size.width / 2, 0);
    canvas.scale(scale);
  }

  Offset toWorld(Offset screen) =>
      Offset((screen.dx - size.width / 2) / scale, screen.dy / scale);

  Offset toScreen(Offset world) =>
      Offset(world.dx * scale + size.width / 2, world.dy * scale);

  /// 멀수록 작게.
  static double depth(double y) =>
      .72 + (y - 380) / 500 * .55;

  static const _spots = {
    FrogId.tree: Offset(-38, 652),
    FrogId.sleepy: Offset(118, 548),
    FrogId.lotus: Offset(-128, 500),
    FrogId.tangerine: Offset(116, 742),
    FrogId.fishing: Offset(-134, 836),
  };

  Offset spotOf(FrogId id) {
    final s = _spots[id]!;
    return Offset(s.dx * spread, s.dy);
  }

  double frogScale(FrogId id) => depth(_spots[id]!.dy) * .96;

  Offset get bush => Offset(math.min(halfW - 84, 150 * spread), 976);
}

/// 같은 씨앗이면 언제나 같은 값을 내는 0..1 난수. 매 프레임 써도 흔들리지 않는다.
double hash(int n) {
  final x = math.sin(n * 127.1 + 311.7) * 43758.5453;
  return x - x.floorToDouble();
}

double lerp(double a, double b, double t) => a + (b - a) * t;

double smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// a에서 켜지고 b에서 꺼지는 봉우리. 연기의 "잠깐 동안"에 쓴다.
double pulse(double a, double b, double x, [double edge = .15]) =>
    smooth(a, a + edge, x) * (1 - smooth(b - edge, b, x));

Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
