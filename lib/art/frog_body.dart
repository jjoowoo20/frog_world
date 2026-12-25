import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'scene.dart';
import 'sprite.dart';

/// 개구리마다 다른 피부색과 무늬.
class FrogSkin {
  const FrogSkin({
    required this.light,
    required this.base,
    required this.dark,
    required this.line,
    this.belly = const Color(0xFFFFF6DC),
    this.bellyShade = const Color(0xFFE9DDAE),
    this.iris = const Color(0xFFE9A93B),
    this.blush = const Color(0xFFFF8F80),
    this.marks = Marks.none,
  });

  final Color light, base, dark, line;
  final Color belly, bellyShade, iris, blush;
  final Marks marks;
}

enum Marks { none, stripe, spots, freckles }

enum Mouth { smile, flat, open, grin, tiny }

/// 한순간의 자세와 표정. 행동은 이 값을 시간에 따라 바꾸는 것뿐이다.
class FrogPose {
  const FrogPose({
    this.squash = 0,
    this.headDy = 0,
    this.headTilt = 0,
    this.lidLeft = 0,
    this.lidRight = 0,
    this.happy = false,
    this.look = Offset.zero,
    this.mouth = Mouth.smile,
    this.gape = 1,
    this.throat = 0,
    this.blush = .5,
    this.armLift = 0,
    this.wide = 0,
  });

  /// 양수면 납작, 음수면 길쭉.
  final double squash;
  final double headDy, headTilt;

  /// 0 뜬 눈, 1 감은 눈.
  final double lidLeft, lidRight;

  /// 감았을 때 웃는 눈(^^)인지.
  final bool happy;

  /// 눈동자 방향. 길이 1이 최대.
  final Offset look;
  final Mouth mouth;
  final double gape, throat, blush;

  /// 앞발을 머리 쪽으로 드는 정도.
  final double armLift;

  /// 놀라서 커진 눈.
  final double wide;
}

/// 앞을 보고 앉은 개구리. 발밑이 원점이고 폭은 약 110.
class FrogBody {
  const FrogBody(this.skin);

  final FrogSkin skin;

  static const headPivot = Offset(0, -48);
  static const mouthPoint = Offset(0, -61);

  static final Path _torso = Path()
    ..moveTo(-29, -58)
    ..cubicTo(-43, -42, -48, -12, -32, -3)
    ..quadraticBezierTo(0, 5, 32, -3)
    ..cubicTo(48, -12, 43, -42, 29, -58)
    ..close();

  static final Path _skull = Path()
    ..moveTo(-53, -66)
    ..cubicTo(-54, -90, -32, -101, 0, -101)
    ..cubicTo(32, -101, 54, -90, 53, -66)
    ..cubicTo(51, -45, 27, -37, 0, -37)
    ..cubicTo(-27, -37, -51, -45, -53, -66)
    ..close();

  static final _pupil = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(0, -10),
      const Offset(0, 10),
      const [Color(0xFF17201F), Color(0xFF4B3A2C)],
    );

  static const _eyeL = Offset(-28, -99), _eyeR = Offset(28, -99);

  static final Path _head = Path.combine(
    PathOperation.union,
    _skull,
    Path()
      ..addOval(Rect.fromCenter(center: _eyeL, width: 35, height: 34))
      ..addOval(Rect.fromCenter(center: _eyeR, width: 35, height: 34)),
  );

  Paint get _outline => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.1
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..color = skin.line;

  /// [hat]은 머리와 함께 움직인다.
  void paint(Canvas c, FrogPose pose, {void Function(Canvas c)? hat}) {
    c.save();
    c.scale(1 + pose.squash * .55, 1 - pose.squash);
    final lift = pose.armLift;
    if (lift <= 0 || lift >= 1) {
      Sprite.of(
        ('body', skin, lift >= 1),
        const Rect.fromLTRB(-72, -66, 72, 14),
        (c) => _drawBody(c, lift),
      ).draw(c);
    } else {
      _drawBody(c, lift);
    }
    enterHead(c, pose);
    _drawHead(c, pose);
    if (hat != null) hat(c);
    c.restore();
    c.restore();
  }

  void _drawBody(Canvas c, double lift) {
    _hind(c, -1);
    _hind(c, 1);
    _drawTorso(c);
    _arm(c, -1, lift);
    _arm(c, 1, lift);
  }

  /// 머리 좌표계로 들어간다. 부른 쪽에서 restore 한다.
  static void enterHead(Canvas c, FrogPose pose) {
    c.save();
    c.translate(headPivot.dx, headPivot.dy + pose.headDy);
    c.rotate(pose.headTilt);
    c.translate(-headPivot.dx, -headPivot.dy);
  }

  void _limb(Canvas c, Path path, double width, Color color) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    c.drawPath(
      path,
      p
        ..strokeWidth = width + 4.2
        ..color = skin.line,
    );
    c.drawPath(
      path,
      p
        ..strokeWidth = width
        ..color = color,
    );
  }

  void _toes(Canvas c, Offset at, double side, double size) {
    final path = Path();
    final tips = [
      Offset(-7 * size + side * 2, 2.2),
      Offset(side * 2.5, 4.2),
      Offset(7 * size + side * 3, 2),
    ];
    for (final t in tips) {
      path
        ..moveTo(at.dx, at.dy - 1)
        ..lineTo(at.dx + t.dx, at.dy + t.dy);
    }
    _limb(c, path, 4.4 * size, skin.base);
    for (final t in tips) {
      c.drawCircle(at + t, 3 * size, Paint()..color = skin.light);
    }
  }

  void _hind(Canvas c, double side) {
    _toes(c, Offset(side * 43, -4), side, 1.12);
    c.save();
    c.translate(side * 39, -20);
    c.rotate(side * -.32);
    final r = Rect.fromCenter(center: Offset.zero, width: 34, height: 41);
    c.drawOval(
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(-side * 2 - 4, -11),
          34,
          [skin.light, skin.base, skin.dark],
          [0, .5, 1],
        ),
    );
    c.drawOval(r, _outline);
    c.restore();
  }

  void _drawTorso(Canvas c) {
    c.drawPath(
      _torso,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, -58),
          const Offset(0, 3),
          [skin.base, skin.dark],
        ),
    );
    c.save();
    c.clipPath(_torso);
    c.drawOval(
      Rect.fromCenter(center: const Offset(0, -20), width: 56, height: 58),
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(-5, -24),
          38,
          [skin.belly, skin.belly, skin.bellyShade],
          [0, .5, 1],
        ),
    );
    // 턱 아래 그림자
    c.drawOval(
      Rect.fromCenter(center: const Offset(0, -46), width: 84, height: 34),
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(0, -46),
          42,
          [skin.line.withValues(alpha: .42), skin.line.withValues(alpha: 0)],
          [.35, 1],
        ),
    );
    c.restore();
    c.drawPath(_torso, _outline);
  }

  void _arm(Canvas c, double side, double lift) {
    final hand = Offset.lerp(
      Offset(side * 19, -3),
      Offset(side * 31, -52),
      lift,
    )!;
    final elbow = Offset.lerp(
      Offset(side * 30, -19),
      Offset(side * 47, -30),
      lift,
    )!;
    final path = Path()
      ..moveTo(side * 26, -36)
      ..quadraticBezierTo(elbow.dx, elbow.dy, hand.dx, hand.dy);
    if (lift > .5) {
      _limb(c, path, 9, skin.base);
      c.drawCircle(hand, 6.4, Paint()..color = skin.line);
      c.drawCircle(hand, 4.5, Paint()..color = skin.light);
    } else {
      _toes(c, hand, side * .4, .86);
      _limb(c, path, 9, skin.base);
      // 발등과 발가락이 이어지게 덮는다
      c.drawCircle(hand, 4.4, Paint()..color = skin.base);
    }
  }

  static double _curve(Mouth m) => switch (m) {
    Mouth.flat => -4,
    Mouth.grin => 15,
    _ => 9,
  };

  void _drawHead(Canvas c, FrogPose pose) {
    final curve = _curve(pose.mouth);
    Sprite.of(
      ('head', skin, curve),
      const Rect.fromLTRB(-60, -122, 60, -32),
      (c) => _drawSkull(c, curve),
    ).draw(c);
    if (pose.throat > 0) {
      c.save();
      c.clipPath(_head);
      c.drawOval(
        Rect.fromCenter(
          center: const Offset(0, -43),
          width: 46 + pose.throat * 12,
          height: 15 + pose.throat * 11,
        ),
        Paint()
          ..color = const Color(
            0xFFFFFFFF,
          ).withValues(alpha: .3 + pose.throat * .3),
      );
      c.restore();
    }
    for (final s in [-1.0, 1.0]) {
      paintGlow(
        c,
        Offset(s * 38, -63),
        12.5,
        8.5,
        skin.blush,
        alpha: pose.blush,
        core: .2,
      );
    }
    _drawMouth(c, pose, curve);
    _eye(c, _eyeL, pose.lidLeft, pose);
    _eye(c, _eyeR, pose.lidRight, pose);
  }

  void _drawSkull(Canvas c, double curve) {
    c.drawPath(
      _head,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(-15, -101),
          78,
          [skin.light, skin.base, skin.dark],
          [0, .52, 1],
        ),
    );
    c.save();
    c.clipPath(_head);
    _drawMarks(c);
    // 크림색 턱
    final jaw = Path()
      ..moveTo(-60, -69)
      ..cubicTo(-38, -62 + curve * .5, -22, -64 + curve, 0, -64 + curve)
      ..cubicTo(22, -64 + curve, 38, -62 + curve * .5, 60, -69)
      ..lineTo(60, -30)
      ..lineTo(-60, -30)
      ..close();
    c.drawPath(
      jaw,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, -64),
          const Offset(0, -37),
          [skin.belly, skin.bellyShade],
        ),
    );
    // 이마의 촉촉한 윤기
    c.save();
    c.translate(-10, -92);
    c.rotate(-.12);
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 19, height: 6),
      Paint()..color = const Color(0x66FFFFFF),
    );
    c.restore();
    c.drawCircle(
      const Offset(4, -94),
      1.7,
      Paint()..color = const Color(0x66FFFFFF),
    );
    c.restore();
    c.drawPath(_head, _outline);
    for (final s in [-1.0, 1.0]) {
      c.drawOval(
        Rect.fromCenter(center: Offset(s * 5, -76.5), width: 2.6, height: 1.9),
        Paint()..color = skin.line,
      );
    }
  }

  void _drawMarks(Canvas c) {
    final p = Paint()..color = skin.dark.withValues(alpha: .5);
    switch (skin.marks) {
      case Marks.none:
        break;
      case Marks.stripe:
        for (final s in [-1.0, 1.0]) {
          c.drawPath(
            Path()
              ..moveTo(s * 42, -88)
              ..quadraticBezierTo(s * 53, -80, s * 55, -66)
              ..lineTo(s * 47, -68)
              ..quadraticBezierTo(s * 45, -80, s * 42, -88)
              ..close(),
            p,
          );
        }
      case Marks.spots:
        for (final (x, y, r) in [
          (0.0, -98.0, 5.5),
          (12.0, -87.0, 3.6),
          (-11.0, -84.0, 3.0),
          (45.0, -79.0, 4.2),
          (-46.0, -80.0, 4.8),
        ]) {
          c.drawOval(
            Rect.fromCenter(
              center: Offset(x, y),
              width: r * 2.2,
              height: r * 1.7,
            ),
            p,
          );
        }
      case Marks.freckles:
        for (final (x, y) in [
          (-31.0, -73.0),
          (-37.0, -76.0),
          (-42.0, -72.0),
          (31.0, -73.0),
          (37.0, -76.0),
          (42.0, -72.0),
        ]) {
          c.drawCircle(Offset(x, y), 1.5, p);
        }
    }
  }

  void _drawMouth(Canvas c, FrogPose pose, double curve) {
    final p = _outline..strokeWidth = 2.3;
    switch (pose.mouth) {
      case Mouth.smile:
      case Mouth.flat:
        c.drawPath(
          Path()
            ..moveTo(-30, -65 + curve * .22)
            ..cubicTo(-20, -64 + curve, -10, -64 + curve, 0, -64 + curve)
            ..cubicTo(10, -64 + curve, 20, -64 + curve, 30, -65 + curve * .22),
          p,
        );
      case Mouth.tiny:
        c.drawPath(
          Path()
            ..moveTo(-7, -58)
            ..quadraticBezierTo(-3.5, -54, 0, -57.5)
            ..quadraticBezierTo(3.5, -54, 7, -58),
          p,
        );
      case Mouth.open:
      case Mouth.grin:
        final wide = pose.mouth == Mouth.grin ? 23.0 : 11.0;
        final deep = (pose.mouth == Mouth.grin ? 17.0 : 14.0) * pose.gape;
        final top = pose.mouth == Mouth.grin ? -60.0 : -59.0;
        final hole = Path()
          ..moveTo(-wide, top)
          ..quadraticBezierTo(0, top + 4, wide, top)
          ..cubicTo(
            wide * .8,
            top + deep * 1.25,
            -wide * .8,
            top + deep * 1.25,
            -wide,
            top,
          )
          ..close();
        c.drawPath(hole, Paint()..color = const Color(0xFF7A2F3B));
        c.save();
        c.clipPath(hole);
        c.drawOval(
          Rect.fromCenter(
            center: Offset(0, top + deep * 1.05),
            width: wide * 1.35,
            height: deep * .95,
          ),
          Paint()..color = const Color(0xFFF58A8C),
        );
        c.restore();
        c.drawPath(hole, p);
    }
  }

  void _eye(Canvas c, Offset o, double lid, FrogPose pose) {
    final r = 12.6 + pose.wide * 1.4;
    final ball = Rect.fromCircle(center: o, radius: r);
    if (lid < .97) {
      c.save();
      c.clipPath(Path()..addOval(ball));
      c.drawOval(ball, Paint()..color = const Color(0xFFFFFDF4));
      c.drawArc(
        ball,
        3.5,
        2.4,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = const Color(0x55D9C48E),
      );
      final d = pose.look.distance > 1
          ? pose.look / pose.look.distance
          : pose.look;
      final pupil = o + Offset(d.dx * 3.6, d.dy * 2.8 + .6);
      final pr = 9.9 - pose.wide * 3.2;
      c.drawCircle(pupil, pr + 1.2, Paint()..color = skin.iris);
      c.save();
      c.translate(pupil.dx, pupil.dy);
      c.scale(pr / 10);
      c.drawCircle(Offset.zero, 10, _pupil);
      c.restore();
      c.drawCircle(
        pupil + Offset(-pr * .34, -pr * .4),
        pr * .34,
        Paint()..color = const Color(0xFFFFFFFF),
      );
      c.drawCircle(
        pupil + Offset(pr * .36, pr * .42),
        pr * .16,
        Paint()..color = const Color(0xCCFFFFFF),
      );
      if (lid > .01) {
        // 위에서 내려오는 눈꺼풀
        final y = o.dy - r + lid * r * 2;
        final cover = Path()
          ..moveTo(o.dx - r - 2, o.dy - r - 2)
          ..lineTo(o.dx + r + 2, o.dy - r - 2)
          ..lineTo(o.dx + r + 2, y - 2)
          ..quadraticBezierTo(o.dx, y + 4, o.dx - r - 2, y - 2)
          ..close();
        c.drawPath(cover, Paint()..color = mix(skin.base, skin.light, .45));
        c.drawPath(
          Path()
            ..moveTo(o.dx - r - 2, y - 2)
            ..quadraticBezierTo(o.dx, y + 4, o.dx + r + 2, y - 2),
          _outline,
        );
      }
      c.restore();
      c.drawOval(ball, _outline);
    } else {
      final bend = pose.happy ? -8.5 : 7.0;
      final y = o.dy + (pose.happy ? 3.5 : 0);
      c.drawPath(
        Path()
          ..moveTo(o.dx - 10, y)
          ..quadraticBezierTo(o.dx, y + bend * 1.35, o.dx + 10, y),
        _outline..strokeWidth = 3,
      );
    }
  }
}

/// 자연스러운 눈 깜빡임. 이따금 두 번 연달아 감는다.
double blinkAt(double t, int seed) {
  const period = 4.6;
  final n = (t / period + hash(seed)).floor();
  final x = (t / period + hash(seed) - n) * period;
  final at = .6 + hash(n * 7 + seed) * 2.8;
  double lid(double from) => math.max(0, 1 - ((x - from) / .09).abs());
  final twice = hash(n * 5 + seed + 3) > .7 ? lid(at + .28) : 0.0;
  return math.max(lid(at), twice).clamp(0, 1);
}
