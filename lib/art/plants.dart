import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'frog_actor.dart';
import '../game/frog_catalog.dart';
import 'scene.dart';
import 'sprite.dart';

/// 물 위에 뜬 연잎. [r]은 가로 반지름.
void paintPad(
  Canvas c,
  Offset at,
  double r,
  int seed,
  double t, {
  double press = 0,
}) {
  c.save();
  c.translate(at.dx, at.dy + math.sin(t * .9 + seed) * 1.1 + press * 3);
  Sprite.of(
    ('pad', seed, r),
    Rect.fromLTRB(-r * 1.1, -r * .5, r * 1.15, r * .66),
    (c) => _drawPad(c, r, seed),
  ).draw(c);
  c.restore();
}

void _drawPad(Canvas c, double r, int seed) {
  c.save();
  // 물에 지는 그림자
  final shade = Rect.fromCenter(
    center: Offset(r * .06, r * .13),
    width: r * 2.12,
    height: r * .98,
  );
  c.drawOval(
    shade,
    Paint()
      ..shader = ui.Gradient.radial(
        shade.center,
        r * 1.06,
        const [Color(0x660A3440), Color(0x550A3440), Color(0x000A3440)],
        [0, .8, 1],
        TileMode.clamp,
      ),
  );
  c.scale(1, .43);
  c.rotate(hash(seed) * 6.28);
  const gap = .3;
  Path leaf(double r) => Path()
    ..moveTo(r * .06, 0)
    ..lineTo(math.cos(gap) * r, math.sin(gap) * r)
    ..arcTo(
      Rect.fromCircle(center: Offset.zero, radius: r),
      gap,
      math.pi * 2 - gap * 2,
      false,
    )
    ..close();
  final warm = hash(seed + 1);
  final base = mix(const Color(0xFF62AE5B), const Color(0xFF8DBB52), warm);
  c.save();
  c.translate(0, r * .07);
  c.drawPath(leaf(r), Paint()..color = const Color(0xFF2E6B49));
  c.restore();
  c.drawPath(
    leaf(r),
    Paint()
      ..shader = ui.Gradient.radial(
        Offset(-r * .2, -r * .25),
        r * 1.35,
        [
          mix(base, const Color(0xFFE6F39A), .45),
          base,
          mix(base, const Color(0xFF2E7A50), .55),
        ],
        [0, .5, 1],
      ),
  );
  final vein = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = r * .022
    ..color = const Color(0x70E3F5AE);
  for (var i = 1; i < 10; i++) {
    final a = gap + (math.pi * 2 - gap * 2) * i / 10;
    final d = Offset(math.cos(a), math.sin(a));
    c.drawLine(d * r * .08, d * r * .84, vein);
    final side = Offset(math.cos(a + .17), math.sin(a + .17));
    c.drawLine(d * r * .5, side * r * .82, vein);
  }
  c.drawArc(
    Rect.fromCircle(center: Offset.zero, radius: r * .975),
    gap + .05,
    math.pi * 2 - gap * 2 - .1,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .04
      ..color = const Color(0x80E9F7B4),
  );
  c.restore();
  if (hash(seed + 8) > .5) {
    final d = Offset(-r * .42, -r * .07);
    c.drawOval(
      Rect.fromCenter(center: d, width: r * .13, height: r * .08),
      Paint()..color = const Color(0xBBE9FAFF),
    );
  }
}

/// 연꽃 한 송이.
void paintBloom(Canvas c, Offset at, double s, double t) {
  c.save();
  c.translate(at.dx, at.dy + math.sin(t * .9 + at.dx) * 1.1);
  c.scale(s);
  Sprite.of('bloom', const Rect.fromLTRB(-29, -28, 29, 8), _drawBloom).draw(c);
  c.restore();
}

void _drawBloom(Canvas c) {
  void petal(double angle, double len, double wide, Color a, Color b) {
    c.save();
    c.rotate(angle);
    final p = Path()
      ..moveTo(0, 3)
      ..cubicTo(-wide, -len * .3, -wide * .7, -len * .8, 0, -len)
      ..cubicTo(wide * .7, -len * .8, wide, -len * .3, 0, 3)
      ..close();
    c.drawPath(
      p,
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, -len), const Offset(0, 3), [
          a,
          b,
        ]),
    );
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = const Color(0x66B0527A),
    );
    c.restore();
  }

  const deep = Color(0xFFF08FB2), pale = Color(0xFFFFF1F3);
  for (final a in [-1.45, 1.45, -1.05, 1.05, -.62, .62, -.2, .2]) {
    petal(a, 25, 8, deep, pale);
  }
  for (final a in [-.95, .95, -.5, .5, 0.0]) {
    petal(a, 19, 7, const Color(0xFFFFC2D3), const Color(0xFFFFFAF5));
  }
  c.drawOval(
    Rect.fromCenter(center: const Offset(0, -5), width: 11, height: 7),
    Paint()..color = const Color(0xFFF8CF5B),
  );
}

/// 졸린 개구리의 이끼 낀 돌.
void paintMossStone(Canvas c, Offset at, double s) {
  c.save();
  c.translate(at.dx, at.dy);
  c.scale(s);
  Sprite.of(
    'moss',
    const Rect.fromLTRB(-86, -26, 90, 40),
    _drawMossStone,
  ).draw(c);
  c.restore();
}

void _drawMossStone(Canvas c) {
  c.drawOval(
    Rect.fromCenter(center: const Offset(3, 18), width: 164, height: 38),
    Paint()..color = const Color(0x550A3440),
  );
  final rock = Path()
    ..moveTo(-74, 14)
    ..cubicTo(-78, -6, -56, -18, -26, -19)
    ..cubicTo(8, -22, 52, -19, 68, -4)
    ..cubicTo(80, 8, 74, 20, 52, 23)
    ..cubicTo(12, 29, -62, 30, -74, 14)
    ..close();
  c.drawPath(
    rock,
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-20, -20),
        const Offset(12, 28),
        const [Color(0xFFC9CDBE), Color(0xFF93A09A), Color(0xFF576B70)],
        [0, .45, 1],
      ),
  );
  c.save();
  c.clipPath(rock);
  for (var i = 0; i < 130; i++) {
    final x = lerp(-76, 74, hash(i + 500));
    final y = lerp(-23, -3 + math.sin(x * .12) * 6, hash(i + 600));
    c.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: 13, height: 6.5),
      Paint()
        ..color = mix(
          const Color(0xFF4F8A4A),
          const Color(0xFFA9CC63),
          hash(i + 700),
        ),
    );
  }
  c.restore();
  c.drawOval(
    Rect.fromCenter(center: const Offset(-1, 22), width: 152, height: 17),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0x66FFFFFF),
  );
}

/// 낚시하는 개구리의 그루터기.
void paintStump(Canvas c, Offset at, double s) {
  c.save();
  c.translate(at.dx, at.dy);
  c.scale(s);
  Sprite.of('stump', const Rect.fromLTRB(-84, -26, 86, 60), _drawStump).draw(c);
  c.restore();
}

void _drawStump(Canvas c) {
  c.drawOval(
    Rect.fromCenter(center: const Offset(4, 37), width: 150, height: 34),
    Paint()..color = const Color(0x660A3440),
  );
  final side = Path()
    ..moveTo(-59, -3)
    ..cubicTo(-58, 14, -62, 26, -68, 34)
    ..quadraticBezierTo(0, 53, 68, 34)
    ..cubicTo(61, 26, 58, 14, 59, -3)
    ..close();
  c.drawPath(
    side,
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-64, 0),
        const Offset(64, 0),
        const [Color(0xFFA57B54), Color(0xFF80583C), Color(0xFF50372D)],
        [0, .4, 1],
      ),
  );
  final bark = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 2
    ..color = const Color(0x66392420);
  for (var i = 0; i < 9; i++) {
    final x = -50 + i * 12.4 + hash(i) * 4;
    c.drawLine(
      Offset(x, 12 + hash(i + 9) * 6),
      Offset(x * 1.07, 27 + hash(i + 4) * 9),
      bark,
    );
  }
  final top = Rect.fromCenter(
    center: const Offset(0, -3),
    width: 118,
    height: 39,
  );
  c.drawOval(
    top,
    Paint()
      ..shader = ui.Gradient.radial(
        const Offset(-8, -5),
        62,
        const [Color(0xFFF1D5A0), Color(0xFFDDB57B), Color(0xFFB88956)],
        [0, .6, 1],
      ),
  );
  final ring = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.3
    ..color = const Color(0x778A5B35);
  for (final k in [.25, .47, .7, .88]) {
    c.drawOval(
      Rect.fromCenter(
        center: Offset(-3 + k * 3, -3),
        width: 118 * k,
        height: 39 * k,
      ),
      ring,
    );
  }
  c.drawOval(
    top,
    ring
      ..strokeWidth = 2.4
      ..color = const Color(0xFF6B4730),
  );
  // 옆구리의 버섯과 이끼
  for (final (x, y, r) in [(-55.0, 17.0, 9.0), (-47.0, 25.0, 6.5)]) {
    c.drawArc(
      Rect.fromCenter(center: Offset(x, y), width: r * 2.4, height: r * 1.7),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFEFA45E),
    );
    c.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: r * 2.4, height: r * .5),
      Paint()..color = const Color(0xFFFFE9C9),
    );
  }
  for (var i = 0; i < 24; i++) {
    final x = lerp(18, 62, hash(i + 40));
    c.drawOval(
      Rect.fromCenter(
        center: Offset(x, 33 + hash(i + 50) * 7 - x * .06),
        width: 11,
        height: 6,
      ),
      Paint()
        ..color = mix(
          const Color(0xFF4F8A4A),
          const Color(0xFFA4C75E),
          hash(i + 60),
        ),
    );
  }
  c.drawPath(
    Path()
      ..moveTo(-72, 35)
      ..quadraticBezierTo(0, 57, 72, 35),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = const Color(0x77FFFFFF),
  );
}

/// 손님이 찾아오는 풀숲. 남은 시간은 오직 이 흔들림으로만 알 수 있다.
///
/// [approach] 0..1, [guest]는 기다리고 있는 개구리(있다면),
/// [burst]는 튀어나온 뒤 지난 시간.
void paintBush(
  Canvas c,
  Offset at,
  double t, {
  required double approach,
  FrogId? guest,
  double burst = 1e9,
}) {
  final sway =
      _rustle(t, approach, guest != null) +
      (burst < 1.2 ? math.sin(burst * 26) * (1 - burst / 1.2) * 1.5 : 0);
  c.save();
  c.translate(at.dx, at.dy);
  c.drawOval(
    Rect.fromCenter(center: const Offset(0, 4), width: 196, height: 44),
    Paint()..color = const Color(0x55103A2C),
  );

  // 잎 한 장씩이 아니라 열두어 장씩 묶어 흔든다.
  void sprays(int from, int to) {
    for (var g = from; g < to; g++) {
      c.save();
      c.translate(0, 10);
      c.rotate(
        sway * (.07 + hash(g * 5 + 14) * .11) + math.sin(t * 1.1 + g) * .012,
      );
      c.translate(0, -10);
      Sprite.of(
        ('spray', g),
        const Rect.fromLTRB(-160, -140, 160, 40),
        (c) => _drawSpray(c, g * 10, g * 10 + 10),
      ).draw(c);
      c.restore();
    }
  }

  sprays(0, 5);
  if (guest != null) _peekingEyes(c, guest, t);
  sprays(5, 12);
  c.save();
  c.rotate(sway * .07);
  Sprite.of(
    'bushflowers',
    const Rect.fromLTRB(-110, -110, 110, 20),
    _drawBushFlowers,
  ).draw(c);
  c.restore();
  Sprite.of(
    'bushsprigs',
    const Rect.fromLTRB(-125, -30, 125, 40),
    (c) => _drawSprigs(c, const Offset(0, 20), 100, 60, 7700),
  ).draw(c);
  if (burst < 1.5) {
    for (var i = 0; i < 18; i++) {
      final a = -math.pi * (.1 + hash(i + 300) * .8);
      final v = 80 + hash(i + 320) * 130;
      final o = Offset(
        math.cos(a) * v * burst,
        -45 + math.sin(a) * v * burst + 150 * burst * burst,
      );
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(burst * 6 * (hash(i + 340) - .5) + i);
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 14, height: 6),
        Paint()
          ..color = mix(
            const Color(0xFF5DA34E),
            const Color(0xFFCBE27A),
            hash(i + 360),
          ).withValues(alpha: 1 - smooth(.9, 1.5, burst)),
      );
      c.restore();
    }
  }
  c.restore();
}

/// 밑동을 덮는 잔풀. 식물이 땅에서 자란 것처럼 보이게 한다.
void _drawSprigs(Canvas c, Offset at, double half, int n, int seed) {
  for (var i = 0; i < n; i++) {
    final q = seed + i * 7;
    final u = hash(q) * 2 - 1;
    final x = at.dx + u * half;
    final y = at.dy + (1 - u * u) * 4 + hash(q + 1) * 8;
    final h = 17 + hash(q + 2) * 21;
    final lean = (hash(q + 3) - .5) * 17;
    c.drawPath(
      Path()
        ..moveTo(x - 2, y)
        ..quadraticBezierTo(x - 1, y - h * .6, x + lean, y - h)
        ..quadraticBezierTo(x + 2.4, y - h * .5, x + 2, y)
        ..close(),
      Paint()
        ..color = mix(
          const Color(0xFF3B7F4A),
          const Color(0xFFA9D067),
          hash(q + 4),
        ),
    );
  }
}

/// 가끔 스치듯 흔들리다가, 가까워질수록 잦고 세게 부스럭거린다.
double _rustle(double t, double approach, bool ready) {
  final gap = ready ? 2.4 : lerp(9, 3.2, approach);
  final hold = ready ? 1.5 : lerp(.5, 1.2, approach);
  final x = t % gap;
  if (x > hold) return 0;
  return math.sin(x * 24) *
      math.sin(x / hold * math.pi) *
      (ready ? 1.05 : lerp(.12, .8, approach * approach));
}

void _peekingEyes(Canvas c, FrogId id, double t) {
  final skin = frogSkins[id]!;
  final up = smooth(0, 1, .5 + .5 * math.sin(t * .8)) * 6;
  c.save();
  c.translate(-4, -70 - up);
  c.drawOval(
    Rect.fromCenter(center: const Offset(0, 26), width: 98, height: 70),
    Paint()..color = skin.dark,
  );
  final shut = t % 3.4 < .13;
  for (final s in [-1.0, 1.0]) {
    final o = Offset(s * 25, -4);
    c.drawCircle(o, 17, Paint()..color = skin.line);
    c.drawCircle(o, 15, Paint()..color = skin.base);
    if (shut) {
      c.drawLine(
        o - const Offset(9, 0),
        o + const Offset(9, 0),
        Paint()
          ..strokeWidth = 2.6
          ..color = skin.line,
      );
      continue;
    }
    c.drawCircle(o, 11.4, Paint()..color = const Color(0xFFFFFDF4));
    final p = o + Offset(math.sin(t * .9) * 3 - 1.5, 0);
    c.drawCircle(p, 8.6, Paint()..color = const Color(0xFF1C2322));
    c.drawCircle(
      p + const Offset(-3, -3.4),
      2.9,
      Paint()..color = const Color(0xFFFFFFFF),
    );
  }
  c.restore();
}

/// 위쪽 모서리에서 늘어진 버들가지. 화면에 깊이를 준다.
void paintWillow(Canvas c, Scene scene, double t) {
  for (final side in [-1.0, 1.0]) {
    final n = side < 0 ? 8 : 5;
    for (var i = 0; i < n; i++) {
      final s = i * 17 + (side < 0 ? 0 : 500);
      final x = side * (scene.halfW + 6 - i * 17 - hash(s) * 9);
      final len =
          (side < 0 ? 270 : 165) * (1 - i / n * .62) * (.75 + hash(s + 1) * .4);
      final wind = math.sin(t * .62 + i * .5) * 9 + math.sin(t * 1.4 + i) * 2.5;
      c.save();
      c.translate(x, -8);
      c.skew(wind / len, 0);
      Sprite.of(
        ('willow', side, i),
        Rect.fromLTRB(-34, -4, 34, len + 34),
        (c) => _drawStrand(c, side, len, s),
      ).draw(c);
      c.restore();
    }
  }
}

void _drawStrand(Canvas c, double side, double len, int s) {
  const top = Offset.zero;
  final end = Offset(-side * 5, len + 8);
  final ctrl = Offset(side * 3, len * .55 + 8);
  c.drawPath(
    Path()
      ..moveTo(top.dx, top.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = const Color(0xFF4E7442),
  );
  final count = (len / 10).round();
  for (var k = 1; k <= count; k++) {
    final u = k / count;
    final a = Offset.lerp(top, ctrl, u)!, b = Offset.lerp(ctrl, end, u)!;
    final o = Offset.lerp(a, b, u)!;
    for (final d in [-1.0, 1.0]) {
      final leaf = lerp(19, 11, u) * (.8 + hash(s + k * 3) * .4);
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(d * (.52 + hash(s + k) * .3));
      c.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(leaf * .19, leaf * .45, 0, leaf)
          ..quadraticBezierTo(-leaf * .19, leaf * .45, 0, 0)
          ..close(),
        Paint()
          ..color = mix(
            const Color(0xFF477F45),
            const Color(0xFFB4D66A),
            hash(s + k * 7 + d.toInt()) * .8 + (side < 0 ? 0 : .1),
          ),
      );
      c.restore();
    }
  }
}

/// 물가의 부들. 바람에 천천히 기운다.
void paintReeds(Canvas c, Offset at, double s, int n, int seed, double t) {
  for (var i = 0; i < n; i++) {
    final q = seed + i * 13;
    final x = at.dx + (i - n / 2) * 9 * s + hash(q) * 6;
    final h = (92 + hash(q + 1) * 70) * s;
    c.save();
    c.translate(x, at.dy);
    c.skew(-math.sin(t * .8 + x * .03) * 4 * s / h, 0);
    Sprite.of(
      ('reed', q, s),
      Rect.fromLTRB(-32, -h - 22, 32, 4),
      (c) => _drawReed(c, q, h, s, i % 3 == 1),
    ).draw(c);
    c.restore();
  }
  Sprite.of(
    ('reedsprigs', at),
    Rect.fromLTRB(at.dx - 76, at.dy - 45, at.dx + 76, at.dy + 25),
    (c) => _drawSprigs(c, at + const Offset(-2, 2), 56, 38, 8800),
  ).draw(c);
}

void _drawReed(Canvas c, int q, double h, double s, bool cattail) {
  const x = 0.0;
  const at = Offset.zero;
  final lean = (hash(q + 2) - .5) * 26 * s;
  final tip = Offset(x + lean, at.dy - h);
  final base = mix(
    const Color(0xFF3E7C4C),
    const Color(0xFF9EC460),
    hash(q + 3),
  );
  c.drawPath(
    Path()
      ..moveTo(x - 2.4 * s, at.dy)
      ..quadraticBezierTo(x - 2 * s + lean * .1, at.dy - h * .6, tip.dx, tip.dy)
      ..quadraticBezierTo(
        x + 3 * s + lean * .2,
        at.dy - h * .5,
        x + 2.8 * s,
        at.dy,
      )
      ..close(),
    Paint()
      ..shader = ui.Gradient.linear(Offset(x, at.dy), tip, [
        mix(base, const Color(0xFF1D4E43), .6),
        base,
      ]),
  );
  if (cattail) {
    c.save();
    c.translate(tip.dx, tip.dy);
    c.rotate(lean / h * 1.2);
    c.drawLine(
      Offset(0, -10 * s),
      Offset(0, 16 * s),
      Paint()
        ..strokeWidth = 1.6 * s
        ..color = const Color(0xFF7FA456),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 7 * s, height: 24 * s),
        Radius.circular(4 * s),
      ),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(-4 * s, 0),
          Offset(4 * s, 0),
          const [Color(0xFFAF7747), Color(0xFF6A422C)],
        ),
    );
    c.restore();
  }
}

void _drawSpray(Canvas c, int from, int to) {
  for (var i = from; i < to; i++) {
    final k = i / 120;
    final a = lerp(-1.62, 1.62, hash(i * 5 + 11));
    final len = lerp(112, 60, k) * (.8 + hash(i * 5 + 12) * .34);
    final root = Offset(a * lerp(20, 47, hash(i * 5 + 13)), 10 - k * 4);
    c.save();
    c.translate(root.dx, root.dy);
    c.rotate(a * .74);
    final wide = len * (.13 + hash(i * 5 + 15) * .05);
    final leaf = Path()
      ..moveTo(0, 0)
      ..cubicTo(-wide, -len * .3, -wide * .9, -len * .72, 0, -len)
      ..cubicTo(wide * .9, -len * .72, wide, -len * .3, 0, 0)
      ..close();
    final tone = k * .72 + hash(i * 5 + 16) * .28;
    final base = mix(const Color(0xFF23614A), const Color(0xFF8CC653), tone);
    c.drawPath(
      leaf,
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, -len), Offset.zero, [
          mix(base, const Color(0xFFF0F6A0), .34),
          mix(base, const Color(0xFF123F38), .5),
        ]),
    );
    c.drawLine(
      Offset(0, -len * .1),
      Offset(0, -len * .88),
      Paint()
        ..strokeWidth = 1
        ..color = const Color(0x55E8F6B0),
    );
    c.restore();
  }
}

void _drawBushFlowers(Canvas c) {
  // 잔꽃
  for (var i = 0; i < 9; i++) {
    final a = lerp(-1.2, 1.2, i / 8);
    final r = 58 + hash(i + 220) * 36;
    final o = Offset(math.sin(a) * r * 1.06, 6 - math.cos(a) * r);
    for (var k = 0; k < 5; k++) {
      final b = k * math.pi * 2 / 5 + i;
      c.drawCircle(
        o + Offset(math.cos(b), math.sin(b)) * 3,
        2.3,
        Paint()..color = const Color(0xFFFFFBEF),
      );
    }
    c.drawCircle(o, 1.9, Paint()..color = const Color(0xFFF4B73F));
  }
}
