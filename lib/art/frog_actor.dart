import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../game/frog_catalog.dart';
import 'frog_body.dart';
import 'scene.dart';
import 'sprite.dart';

const frogSkins = <FrogId, FrogSkin>{
  FrogId.tree: FrogSkin(
    light: Color(0xFFC9EC72),
    base: Color(0xFF86CB4D),
    dark: Color(0xFF4C9A43),
    line: Color(0xFF2C5B36),
    marks: Marks.stripe,
  ),
  FrogId.sleepy: FrogSkin(
    light: Color(0xFFB9D6E2),
    base: Color(0xFF85AFC6),
    dark: Color(0xFF587F9F),
    line: Color(0xFF34506C),
    belly: Color(0xFFF7F3E8),
    bellyShade: Color(0xFFD5D8D8),
    blush: Color(0xFFF2A0B0),
    marks: Marks.spots,
  ),
  FrogId.lotus: FrogSkin(
    light: Color(0xFFF7DDA0),
    base: Color(0xFFE2B566),
    dark: Color(0xFFB57F42),
    line: Color(0xFF6E4A2D),
    blush: Color(0xFFFF7F6E),
    iris: Color(0xFF7FA650),
    marks: Marks.freckles,
  ),
  FrogId.tangerine: FrogSkin(
    light: Color(0xFFE6E58A),
    base: Color(0xFFB9C356),
    dark: Color(0xFF829540),
    line: Color(0xFF525B2B),
    blush: Color(0xFFFF7B62),
  ),
  FrogId.fishing: FrogSkin(
    light: Color(0xFF93D9B6),
    base: Color(0xFF4FAE8C),
    dark: Color(0xFF2E7C6E),
    line: Color(0xFF1D4C4A),
    marks: Marks.spots,
  ),
};

/// 물속에 몸을 담그고 있어 자리(연잎, 돌)가 필요 없는 개구리.
bool isSoaking(FrogId id) => id == FrogId.tangerine;

/// 개구리 한 마리를 제 버릇과 함께 그린다. 발밑이 원점.
///
/// [t]는 흐르는 시간(초), [tapped]는 마지막으로 눌린 뒤 지난 시간.
void paintFrog(Canvas c, FrogId id, double t, {double tapped = 1e9}) {
  final hop = tapped < .55 ? math.sin(tapped / .55 * math.pi) : 0.0;
  final land = pulse(.5, .85, tapped, .1);
  final croak = pulse(0, .9, tapped, .12);
  c.save();
  if (id != FrogId.sleepy && !isSoaking(id)) c.translate(0, -hop * 20);
  final spring = land * .1 - hop * .08;
  switch (id) {
    case FrogId.tree:
      _tree(c, t, spring, croak);
    case FrogId.sleepy:
      _sleepy(c, t, tapped);
    case FrogId.lotus:
      _lotus(c, t, spring, croak, tapped);
    case FrogId.tangerine:
      _tangerine(c, t, croak);
    case FrogId.fishing:
      _fishing(c, t, spring, croak);
  }
  c.restore();
}

/// 풀숲에서 튀어나와 날아가는 동안의 모습. [k] 0..1.
void paintFlyingFrog(Canvas c, FrogId id, double k) {
  final stretch = math.sin(k * math.pi) * .16;
  FrogBody(frogSkins[id]!).paint(
    c,
    FrogPose(
      squash: -stretch,
      armLift: k > .06 && k < .88 ? 1 : 0,
      mouth: Mouth.grin,
      wide: .3,
      look: const Offset(-.4, .3),
    ),
    hat: switch (id) {
      FrogId.lotus => (c) => _leafHat(c, 0, 0),
      FrogId.tangerine => (c) => _fruit(c, 0),
      FrogId.fishing => _strawHat,
      _ => null,
    },
  );
}

double _breath(double t, [double speed = 1.7]) => math.sin(t * speed) * .014;

// ── 청개구리: 날벌레를 좇다가 혀를 쏙 ─────────────────────────

void _tree(Canvas c, double t, double spring, double croak) {
  const cycle = 13.0, snap = 9.2;
  final x = t % cycle;
  final chase = smooth(1.5, 2.5, x) * (1 - smooth(snap + .3, snap + .5, x));
  final a = x * 2.1;
  final calm = 1 - smooth(snap - 1.1, snap - .2, x) * .85;
  final enter = 1 - smooth(1.2, 3.2, x);
  final fly = Offset(
    46 + math.cos(a) * 22 * calm + math.sin(x * 7) * 3 * calm + enter * 90,
    -118 + math.sin(a * 1.4) * 17 * calm - enter * 60,
  );
  final tongue = x > snap && x < snap + .34
      ? math.sin((x - snap) / .34 * math.pi)
      : 0.0;
  final gulp = pulse(snap + .4, snap + 1, x, .2);
  final happy = x > snap + .45 && x < snap + 2.1;
  final target = (fly - const Offset(0, -99)) / 60;
  final lid = blinkAt(t, 1);

  final pose = FrogPose(
    squash: _breath(t) + spring + gulp * .05,
    headTilt: chase * target.dx * .09,
    headDy: -chase * 2 + gulp * 3,
    look: Offset.lerp(Offset(math.sin(t * .4) * .5, 0), target, chase)!,
    lidLeft: happy ? 1 : lid,
    lidRight: happy ? 1 : lid,
    happy: happy,
    mouth: croak > .1 || tongue > 0 ? Mouth.open : Mouth.smile,
    gape: math.max(croak, tongue),
    throat: math.max(croak, gulp),
    wide: smooth(snap - .9, snap - .3, x) * (happy ? 0 : .5),
  );
  FrogBody(frogSkins[FrogId.tree]!).paint(c, pose);

  final from = FrogBody.mouthPoint + const Offset(0, 6);
  if (tongue > 0) {
    final tip = Offset.lerp(from, fly, tongue)!;
    final bend = Offset.lerp(from, tip, .5)! + const Offset(8, 10);
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(bend.dx, bend.dy, tip.dx, tip.dy);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    c.drawPath(
      path,
      p
        ..strokeWidth = 7
        ..color = const Color(0xFFB8505E),
    );
    c.drawPath(
      path,
      p
        ..strokeWidth = 4.4
        ..color = const Color(0xFFF58A8C),
    );
    c.drawCircle(tip, 5, Paint()..color = const Color(0xFFF58A8C));
  }
  if (x > 1.2 && x < snap + .17) _gnat(c, fly, t);
}

void _gnat(Canvas c, Offset at, double t) {
  final flap = .5 + .5 * math.sin(t * 60);
  for (final s in [-1.0, 1.0]) {
    c.save();
    c.translate(at.dx, at.dy - 1);
    c.rotate(s * (.5 + flap * .5));
    c.drawOval(
      Rect.fromCenter(center: Offset(s * 4, -2), width: 7.5, height: 4),
      Paint()..color = const Color(0xCCF4FBFF),
    );
    c.restore();
  }
  c.drawOval(
    Rect.fromCenter(center: at, width: 5.5, height: 4.4),
    Paint()..color = const Color(0xFF3B3A46),
  );
}

// ── 졸린 개구리: 콧방울이 부풀다 터진다 ───────────────────────

void _sleepy(Canvas c, double t, double tapped) {
  const cycle = 11.0, pop = 9.0;
  final x = t % cycle;
  final nod = smooth(0, pop, x) * (1 - smooth(pop, pop + .16, x));
  final jolt = math.max(
    pulse(pop, pop + 1.3, x, .12),
    pulse(0, 1.6, tapped, .2),
  );
  final breath = math.sin(t * 1.15);
  final pose = FrogPose(
    squash: .05 + breath * .024,
    headDy: 7 + nod * 7 - jolt * 8,
    headTilt: -.07 - nod * .13 + jolt * .06,
    lidLeft: 1 - jolt * .42,
    lidRight: 1 - jolt * .1,
    mouth: Mouth.tiny,
    blush: .65,
    look: const Offset(0, .5),
  );
  FrogBody(frogSkins[FrogId.sleepy]!).paint(
    c,
    pose,
    hat: (c) {
      _nightCap(c);
      if (x < pop && tapped > 1.6) {
        final grow = smooth(.8, pop, x);
        final r = grow * 14 * (.86 + .14 * breath);
        if (r > 1) {
          final o = Offset(6 + r * .72, -74 + r * .5);
          c.drawCircle(
            o,
            r,
            Paint()
              ..shader = ui.Gradient.radial(
                o,
                r,
                const [Color(0x22DFF4FF), Color(0x66CBEAFF), Color(0xCCFFFFFF)],
                [0, .78, 1],
              ),
          );
          c.drawCircle(
            o + Offset(-r * .35, -r * .38),
            r * .18,
            Paint()..color = const Color(0xEEFFFFFF),
          );
        }
      } else if (x >= pop && x < pop + .3) {
        final k = (x - pop) / .3;
        for (var i = 0; i < 7; i++) {
          final a = i * math.pi * 2 / 7;
          final d = Offset(math.cos(a), math.sin(a));
          c.drawLine(
            const Offset(16, -67) + d * (13 + k * 7),
            const Offset(16, -67) + d * (16 + k * 9),
            Paint()
              ..strokeWidth = 2
              ..strokeCap = StrokeCap.round
              ..color = Color.fromRGBO(240, 250, 255, 1 - k),
          );
        }
      }
    },
  );
  if (jolt < .3) {
    for (var i = 0; i < 3; i++) {
      final k = (t * .22 + i / 3) % 1;
      final s = 5 + k * 7;
      final at = Offset(46 + k * 24 + math.sin(k * 7) * 5, -108 - k * 48);
      c.drawPath(
        Path()
          ..moveTo(at.dx, at.dy)
          ..relativeLineTo(s, 0)
          ..relativeLineTo(-s, s)
          ..relativeLineTo(s, 0),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Color.fromRGBO(255, 255, 255, pulse(0, 1, k, .25) * .9),
      );
    }
  }
}

void _nightCap(Canvas c) => Sprite.of(
  'nightcap',
  const Rect.fromLTRB(-26, -140, 54, -92),
  _drawNightCap,
).draw(c);

void _drawNightCap(Canvas c) {
  const cloth = Color(0xFF6C6BA8), shade = Color(0xFF4B4A80);
  const line = Color(0xFF34345E);
  c.save();
  c.translate(1, -21);
  c.scale(.82);
  const tip = Offset(46, -106);
  final cap = Path()
    ..moveTo(-19, -100)
    ..cubicTo(-16, -128, 14, -138, 32, -128)
    ..quadraticBezierTo(44, -122, tip.dx, tip.dy)
    ..quadraticBezierTo(34, -116, 24, -116)
    ..quadraticBezierTo(19, -110, 19, -100)
    ..close();
  c.drawPath(
    cap,
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-10, -130),
        const Offset(26, -100),
        const [cloth, shade],
      ),
  );
  c.save();
  c.clipPath(cap);
  for (final (x, y) in [
    (-6.0, -116.0),
    (9.0, -124.0),
    (8.0, -108.0),
    (28.0, -122.0),
  ]) {
    c.drawCircle(Offset(x, y), 2.1, Paint()..color = const Color(0xFFFBE7A1));
  }
  c.restore();
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeJoin = StrokeJoin.round
    ..color = line;
  c.drawPath(cap, stroke);
  final cuff = RRect.fromRectAndRadius(
    const Rect.fromLTRB(-22, -105, 22, -96),
    const Radius.circular(5),
  );
  c.drawRRect(cuff, Paint()..color = const Color(0xFFF6F0E2));
  c.drawRRect(cuff, stroke);
  c.drawCircle(tip, 6, Paint()..color = const Color(0xFFF6F0E2));
  c.drawCircle(tip, 6, stroke);
  c.restore();
}

// ── 연잎 쓴 개구리: 부끄러우면 푹 눌러쓴다 ─────────────────────

void _lotus(Canvas c, double t, double spring, double croak, double tapped) {
  const cycle = 15.0;
  final x = t % cycle;
  final hide = math.max(pulse(8, 11.6, x, .4), pulse(.7, 2.6, tapped, .35));
  final peek = math.max(pulse(9.7, 10.9, x, .25), pulse(1.7, 2.4, tapped, .2));
  final down = hide * (1 - peek * .42);
  final lid = blinkAt(t, 3);
  final pose = FrogPose(
    squash: _breath(t, 1.5) + spring + down * .09,
    headDy: down * 5,
    headTilt: math.sin(t * .6) * .035,
    armLift: hide,
    look: peek > .1
        ? Offset(math.sin(t * 3) * .9, .1)
        : Offset(math.sin(t * .5) * .7, .15),
    lidLeft: lid,
    lidRight: lid,
    mouth: croak > .2 ? Mouth.open : Mouth.smile,
    gape: croak,
    throat: croak,
    blush: .55 + hide * .4,
  );
  FrogBody(frogSkins[FrogId.lotus]!).paint(
    c,
    pose,
    hat: (c) => _leafHat(c, down, math.sin(t * .9) * .05, drop: t),
  );
}

void _leafHat(Canvas c, double down, double sway, {double? drop}) {
  c.save();
  c.translate(0, -124 + down * 28);
  c.rotate(sway);
  c.scale(1, 1 - down * .08);
  Sprite.of(
    'leafhat',
    const Rect.fromLTRB(-70, -52, 70, 24),
    _drawLeafHat,
  ).draw(c);
  if (drop != null) _drop(c, drop);
  c.restore();
}

void _drawLeafHat(Canvas c) {
  const line = Color(0xFF2C5E40);
  final rim = Path()..moveTo(-66, 7);
  // 물결치는 잎 가장자리
  for (var i = 0; i < 6; i++) {
    final x = -66 + i * 22.0;
    rim.quadraticBezierTo(
      x + 11,
      i.isEven ? 18 : 10,
      x + 22,
      7 + (i == 5 ? 0 : 3),
    );
  }
  rim
    ..cubicTo(60, -22, 30, -33, 0, -34)
    ..cubicTo(-30, -33, -60, -22, -66, 7)
    ..close();
  c.drawPath(
    rim,
    Paint()
      ..shader = ui.Gradient.radial(
        const Offset(-16, -26),
        84,
        const [Color(0xFFB5DD7A), Color(0xFF6DB262), Color(0xFF3A8353)],
        [0, .5, 1],
      ),
  );
  c.save();
  c.clipPath(rim);
  final vein = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4
    ..color = const Color(0x88D9F0A6);
  for (var i = 0; i < 9; i++) {
    final a = math.pi * (i + .5) / 9;
    c.drawPath(
      Path()
        ..moveTo(0, -29)
        ..quadraticBezierTo(
          -math.cos(a) * 34,
          -26,
          -math.cos(a) * 74,
          -10 + math.sin(a) * 28,
        ),
      vein,
    );
  }
  c.restore();
  c.drawPath(
    rim,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeJoin = StrokeJoin.round
      ..color = line,
  );
  // 꼭지
  final stem = Path()
    ..moveTo(0, -32)
    ..quadraticBezierTo(1, -42, 8, -45);
  final sp = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  c.drawPath(
    stem,
    sp
      ..strokeWidth = 7.5
      ..color = line,
  );
  c.drawPath(
    stem,
    sp
      ..strokeWidth = 4
      ..color = const Color(0xFF86C26A),
  );
}

void _drop(Canvas c, double t) {
  // 잎 위를 구르다 떨어지는 물방울
  final k = (t * .16) % 1;
  final roll = smooth(.25, .72, k);
  final fall = smooth(.72, .9, k);
  final at = Offset(
    lerp(-8, -58, roll) - fall * 3,
    lerp(-27, 3, roll * roll) + fall * fall * 62,
  );
  final alpha = pulse(0, .92, k, .06);
  c.drawOval(
    Rect.fromCenter(center: at, width: 8.5, height: 7 + fall * 4),
    Paint()..color = Color.fromRGBO(214, 244, 255, .85 * alpha),
  );
  c.drawCircle(
    at + const Offset(-1.6, -1.4),
    1.4,
    Paint()..color = Color.fromRGBO(255, 255, 255, alpha),
  );
}

// ── 귤 얹은 개구리: 반신욕 ────────────────────────────────────

void _tangerine(Canvas c, double t, double croak) {
  const cycle = 12.0, line = -39.0;
  final x = t % cycle;
  final bob = math.sin(t * 1.3) * 1.6;
  final slip = pulse(6, 9.6, x, .8);
  final tilt = math.sin(t * .7) * .03 + slip * math.sin((x - 6) * 2.6) * .13;
  final alarm = pulse(6.4, 9.2, x, .2);
  final pose = FrogPose(
    squash: math.sin(t * 1.1) * .01,
    headTilt: tilt,
    lidLeft: 1 - alarm,
    lidRight: 1 - alarm,
    happy: true,
    look: Offset(tilt * 6, -1),
    mouth: croak > .2 ? Mouth.open : (alarm > .4 ? Mouth.tiny : Mouth.smile),
    gape: croak,
    throat: croak,
    blush: .95,
  );
  final body = FrogBody(frogSkins[FrogId.tangerine]!);
  void frog(Canvas c) => body.paint(
    c,
    pose,
    hat: (c) => _fruit(c, -tilt * 1.6 + slip * math.sin(x * 5) * .05),
  );

  c.save();
  c.translate(0, 32 + bob);
  // 물 밑으로 비쳐 보이는 몸
  c.saveLayer(
    const Rect.fromLTRB(-70, line, 70, 12),
    Paint()..color = const Color(0x50FFFFFF),
  );
  c.clipRect(const Rect.fromLTRB(-70, line, 70, 12));
  frog(c);
  c.restore();
  c.save();
  c.clipRect(const Rect.fromLTRB(-90, -220, 90, line));
  frog(c);
  c.restore();
  c.restore();

  // 몸을 두른 물결
  for (var i = 0; i < 3; i++) {
    final k = (t * .24 + i / 3) % 1;
    c.drawOval(
      Rect.fromCenter(
        center: Offset(0, line + 33),
        width: 88 + k * 62,
        height: 20 + k * 20,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * (1 - k) + .5
        ..color = Color.fromRGBO(255, 255, 255, .55 * (1 - k)),
    );
  }
  // 김
  for (var i = 0; i < 5; i++) {
    final k = (t * .13 + i / 5) % 1;
    final at = Offset((i - 2) * 25 + math.sin(t * .8 + i * 2) * 7, -8 - k * 96);
    final r = 9 + k * 15;
    paintGlow(
      c,
      at,
      r,
      r,
      const Color(0xFFFFFFFF),
      alpha: .3 * pulse(0, 1, k, .35),
    );
  }
}

void _fruit(Canvas c, double roll) {
  Sprite.of(
    'towel',
    const Rect.fromLTRB(-22, -111, 22, -94),
    _drawTowel,
  ).draw(c);
  c.save();
  c.translate(roll * 26, -121);
  c.rotate(roll);
  Sprite.of('fruit', const Rect.fromLTRB(-20, -28, 24, 18), _drawFruit).draw(c);
  c.restore();
}

void _drawTowel(Canvas c) {
  // 이마에 접어 올린 수건
  final towel = RRect.fromRectAndRadius(
    const Rect.fromLTRB(-19, -108, 19, -97),
    const Radius.circular(4),
  );
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = const Color(0xFF8C7A5B);
  c.drawRRect(towel, Paint()..color = const Color(0xFFFFFBF0));
  c.drawLine(
    const Offset(-12, -106),
    const Offset(-12, -99),
    Paint()
      ..strokeWidth = 3
      ..color = const Color(0xFFEFA0A0),
  );
  c.drawRRect(towel, stroke);
}

void _drawFruit(Canvas c) {
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  final r = Rect.fromCenter(center: Offset.zero, width: 34, height: 28);
  c.drawOval(
    r,
    Paint()
      ..shader = ui.Gradient.radial(
        const Offset(-5, -7),
        25,
        const [Color(0xFFFFCB62), Color(0xFFFB9A2F), Color(0xFFDD6E1C)],
        [0, .5, 1],
      ),
  );
  for (var i = 0; i < 11; i++) {
    c.drawCircle(
      Offset((hash(i) - .5) * 25, (hash(i + 40) - .3) * 17),
      .75,
      Paint()..color = const Color(0x66B9520F),
    );
  }
  c.drawOval(r, stroke..color = const Color(0xFF9A4A16));
  c.drawOval(
    Rect.fromCenter(center: const Offset(-7, -7), width: 8, height: 4.5),
    Paint()..color = const Color(0x99FFFFFF),
  );
  final leaf = Path()
    ..moveTo(1, -13)
    ..quadraticBezierTo(7, -25, 19, -20)
    ..quadraticBezierTo(14, -11, 1, -13)
    ..close();
  c.drawPath(leaf, Paint()..color = const Color(0xFF69AC4B));
  c.drawPath(leaf, stroke..color = const Color(0xFF2F5F31));
}

// ── 낚시하는 개구리: 대부분 장화 ───────────────────────────────

enum _Catch { boot, fish }

void _fishing(Canvas c, double t, double spring, double croak) {
  const cycle = 17.0, bite = 8.5, pull = 9.8, show = 10.5, release = 14.6;
  final n = (t / cycle).floor();
  final x = t % cycle;
  final loot = n % 3 == 1 ? _Catch.fish : _Catch.boot;
  final biting = pulse(bite, pull, x, .1);
  final up = smooth(pull, show, x) * (1 - smooth(release, release + .9, x));
  final shown = x > show - .2 && x < release;
  final proud = shown && loot == _Catch.fish;
  final gloom = shown && loot == _Catch.boot;

  const hand = Offset(33, -46);
  final angle = lerp(-.62, -1.12, up) - biting * .06 * math.sin(t * 34);
  final tip = hand + Offset(math.cos(angle), math.sin(angle)) * 92;
  final rest = Offset(118, 6 + math.sin(t * 1.8) * 1.6 + biting * 7);
  final dangle = tip + Offset(math.sin(t * 2.4) * 4, 47);
  final hook = Offset.lerp(rest, dangle, up)!;

  final lid = blinkAt(t, 9);
  final pose = FrogPose(
    squash: _breath(t) + spring - up * .02,
    headTilt: gloom ? -.06 : math.sin(t * .5) * .02,
    armLift: 1,
    look: Offset.lerp(
      const Offset(.8, .6),
      Offset((dangle.dx) / 90, (dangle.dy + 99) / 60),
      up,
    )!,
    lidLeft: proud ? 1 : math.max(lid, gloom ? .5 : .0),
    lidRight: proud ? 1 : math.max(lid, gloom ? .5 : .0),
    happy: proud,
    wide: biting * .9,
    mouth: croak > .2
        ? Mouth.open
        : proud
        ? Mouth.grin
        : gloom
        ? Mouth.flat
        : biting > .3
        ? Mouth.tiny
        : Mouth.smile,
    gape: croak > .2 ? croak : 1,
    throat: croak,
    blush: proud ? .9 : .45,
  );

  FrogBody(frogSkins[FrogId.fishing]!).paint(c, pose, hat: _strawHat);

  // 낚싯대와 줄
  final butt = hand - Offset(math.cos(angle), math.sin(angle)) * 16;
  final bend = Offset.lerp(hand, tip, .6)! + Offset(-up * 7, -4 - up * 5);
  final rod = Path()
    ..moveTo(butt.dx, butt.dy)
    ..quadraticBezierTo(bend.dx, bend.dy, tip.dx, tip.dy);
  final p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  c.drawPath(
    rod,
    p
      ..strokeWidth = 5.6
      ..color = const Color(0xFF5B3A22),
  );
  c.drawPath(
    rod,
    p
      ..strokeWidth = 2.8
      ..color = const Color(0xFFC68B4E),
  );
  final slack = (1 - up) * (1 - biting) * 13;
  c.drawPath(
    Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(
        (tip.dx + hook.dx) / 2 + slack,
        (tip.dy + hook.dy) / 2 + slack,
        hook.dx,
        hook.dy - 7,
      ),
    p
      ..strokeWidth = 1.1
      ..color = const Color(0xCCFFFFFF),
  );
  // 앞발이 낚싯대를 쥔다
  final skin = frogSkins[FrogId.fishing]!;
  c.drawCircle(hand, 7, Paint()..color = skin.line);
  c.drawCircle(hand, 5, Paint()..color = skin.light);

  if (up < .5) {
    for (var i = 0; i < 2; i++) {
      final k = (t * (biting > .2 ? 1.6 : .35) + i / 2) % 1;
      c.drawOval(
        Rect.fromCenter(
          center: const Offset(118, 10),
          width: 10 + k * 34,
          height: 4 + k * 12,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Color.fromRGBO(255, 255, 255, .6 * (1 - k)),
      );
    }
  }
  if (up > .25 && x < release) {
    c.save();
    c.translate(hook.dx, hook.dy);
    c.rotate(math.sin(t * 2.4) * .14);
    loot == _Catch.boot ? _boot(c, t) : _fish(c, t);
    c.restore();
  } else {
    c.drawCircle(hook, 5.6, Paint()..color = const Color(0xFFFFFFFF));
    c.drawArc(
      Rect.fromCircle(center: hook, radius: 5.6),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFE5543F),
    );
    c.drawCircle(
      hook,
      5.6,
      p
        ..strokeWidth = 1.5
        ..color = const Color(0xFF6E2A24),
    );
  }
}

void _strawHat(Canvas c) => Sprite.of(
  'strawhat',
  const Rect.fromLTRB(-50, -146, 50, -104),
  _drawStrawHat,
).draw(c);

void _drawStrawHat(Canvas c) {
  c.save();
  c.translate(0, -11);
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0xFF7A5428);
  final brim = Rect.fromCenter(
    center: const Offset(0, -109),
    width: 92,
    height: 23,
  );
  final straw = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(-30, -140),
      const Offset(30, -98),
      const [Color(0xFFFFE9A6), Color(0xFFD9A850)],
    );
  c.drawOval(brim, straw);
  c.drawOval(brim, stroke);
  final crown = Path()
    ..moveTo(-24, -111)
    ..cubicTo(-23, -139, 23, -139, 24, -111)
    ..quadraticBezierTo(0, -103, -24, -111)
    ..close();
  c.drawPath(crown, straw);
  c.save();
  c.clipPath(crown);
  final weave = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..color = const Color(0x55906224);
  for (var i = 0; i < 4; i++) {
    c.drawPath(
      Path()
        ..moveTo(-26, -120.0 - i * 5)
        ..quadraticBezierTo(0, -113.0 - i * 5, 26, -120.0 - i * 5),
      weave,
    );
  }
  c.drawPath(
    Path()
      ..moveTo(-26, -114)
      ..quadraticBezierTo(0, -106, 26, -114),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = const Color(0xFFD65B4A),
  );
  c.restore();
  c.drawPath(crown, stroke);
  c.restore();
}

void _boot(Canvas c, double t) {
  Sprite.of('boot', const Rect.fromLTRB(-14, -11, 30, 36), _drawBoot).draw(c);
  final k = (t * 1.1) % 1;
  c.drawOval(
    Rect.fromCenter(center: Offset(-6, 37 + k * k * 34), width: 3.4, height: 5),
    Paint()..color = Color.fromRGBO(214, 244, 255, 1 - k),
  );
}

void _drawBoot(Canvas c) {
  const line = Color(0xFF3B2B2B);
  final boot = Path()
    ..moveTo(-9, -5)
    ..lineTo(9, -5)
    ..lineTo(9, 16)
    ..cubicTo(14, 19, 26, 18, 26, 28)
    ..lineTo(26, 32)
    ..lineTo(-10, 32)
    ..close();
  c.drawPath(
    boot,
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-9, 0),
        const Offset(20, 32),
        const [Color(0xFFD9705A), Color(0xFF8E3A3C)],
      ),
  );
  c.drawRect(const Rect.fromLTRB(-11, 29, 27, 33), Paint()..color = line);
  c.drawRect(
    const Rect.fromLTRB(-10.5, -8, 10.5, -1),
    Paint()..color = const Color(0xFFF1D9B4),
  );
  final p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeJoin = StrokeJoin.round
    ..color = line;
  c.drawPath(boot, p);
  c.drawRect(const Rect.fromLTRB(-10.5, -8, 10.5, -1), p);
}

void _fish(Canvas c, double t) {
  final wag = math.sin(t * 13) * 4;
  final fish = Path()
    ..moveTo(0, -7)
    ..cubicTo(13, 2, 11, 18, 2, 27)
    ..lineTo(9 + wag, 38)
    ..lineTo(-9 + wag, 38)
    ..lineTo(-2, 27)
    ..cubicTo(-11, 18, -13, 2, 0, -7)
    ..close();
  c.drawPath(
    fish,
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-10, 0),
        const Offset(10, 0),
        const [Color(0xFFFFF3E3), Color(0xFFF79A5C)],
      ),
  );
  c.drawPath(
    fish,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF7A3E25),
  );
  c.drawCircle(
    const Offset(3.5, 3),
    1.8,
    Paint()..color = const Color(0xFF2B2320),
  );
}
