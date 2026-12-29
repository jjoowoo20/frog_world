import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../game/economy.dart';
import 'dots.dart';
import 'scene.dart';

/// 개구리 머리 위에 맺힌 물방울. 아래 끝이 원점.
void paintBubble(Canvas c, Offset at, double age, double t) {
  final r = age < .25 ? 2 : age < .5 ? 4 : 5;
  final bob = math.sin(t * 2.2 + at.dx) > 0 ? 1 : 0;
  Sprite.of(('dropbubble', r), 15, 17, (d) {
    d.blob(7.5, 10, r + .4, r + .4, 0x8FD6F2);
    for (var i = 0; i < r; i++) {
      final w = (i * .75).round();
      d.box(7 - w, 10 - r * 2 + 1 + i, w * 2 + 1, 1, 0x8FD6F2);
    }
    d.blob(6.5, 9, r * .62, r * .62, 0xC4EEFC);
    d.outline(ink);
    d.box(5, 8, 2, 2, 0xFFFFFF);
  }, ox: 7, oy: 16).draw(c, at.dx, at.dy - bob);
}

/// 물 위에 깔리는 안개. [depth] 0..1.
void paintMist(Canvas c, Scene s, double t, double depth) {
  if (depth <= 0) return;
  final n = (s.w / 26).ceil() + 3;
  for (var i = 0; i < n; i++) {
    final row = hash(i + 700);
    final span = s.w + 90;
    final x = (hash(i + 710) * span + t * (1.2 + hash(i) * 1.6)) % span;
    final y = s.shore + 4 + row * (s.h * .5);
    Sprite.of(('mist', i % 3), 84, 12, (d) {
      for (var k = 0; k < 6; k++) {
        d.blob(12.0 + k * 12, 6 + (hash(k + i % 3 * 9) - .5) * 3,
            11, 2.4 + hash(k * 3 + i % 3) * 2.2, 0xF4FBFA);
      }
    }, ox: 84).draw(c, x, y, alpha: (.13 + .2 * depth) * (1 - row * .5));
  }
}

/// 지나가는 손님이 머무는 시간.
const passerStay = 26.0;

/// 아주 고요할 때만 오는 손님. [k]는 온 뒤의 초, 좌표는 화면 칸.
void paintPasser(Canvas c, Passer p, Scene s, double k, {required bool under}) {
  if ((p == Passer.dragon) != under) return;
  final fade = math.min(smooth(0, 2, k), smooth(0, 2, passerStay - k));
  switch (p) {
    case Passer.deer:
      // 숲에서 걸어 나와 물을 마시고 돌아간다.
      final walk = math.min(smooth(0, 5, k), smooth(0, 5, passerStay - k));
      final moving = k < 5 || k > passerStay - 5;
      final drink = !moving && (k % 7 > 1.2 && k % 7 < 5.6);
      final step = moving && (k * 5).floor().isEven;
      _deer(drink, step).draw(
          c, s.w * .16 + walk * s.w * .17, s.shore + 2, alpha: fade);
      if (drink) {
        final r = 2 + (k * 1.5 % 1 * 5).floor();
        box(c, s.w * .33 + 15 - r, s.shore + 4, r * 2, 1, 0xF2FFFB, .7 * fade);
      }
    case Passer.heron:
      final x = s.w * .72, land = smooth(0, 3.4, k);
      final off = smooth(0, 3.4, k - passerStay + 3.4);
      final flying = land < 1 || off > 0;
      final at = Offset(x + (1 - land) * 50 - off * 70,
          s.shore + 20 - (1 - land) * 64 - off * 74);
      if (flying) {
        _heronFlying((k * 5).floor().isEven).draw(c, at.dx, at.dy, alpha: fade);
      } else {
        box(c, at.dx - 6, at.dy, 13, 1, 0xF2FFFB, .6);
        _heron(k % 8 > 5.4).draw(c, at.dx, at.dy);
      }
    case Passer.dragon:
      // 긴 몸이 물속에서 굽이치며 지나간다.
      final head = -20 + k / passerStay * (s.w + 150);
      Offset body(double i) => Offset(head - i * 3.4,
          s.h * .63 + math.sin(k * 1.2 - i * .16) * 13 + math.sin(i * .05) * 5);
      const glow = 0xCFF6E4, scale = 0x3F9E9A, back = 0x2C7683;
      for (var i = 38; i >= 1; i--) {
        final o = body(i.toDouble());
        final fat = i > 28 ? (39 - i) * .55 : 6.0 - (i < 4 ? (4 - i) * .5 : 0);
        Sprite.of(('scale', fat), 17, 17, (d) {
          d.blob(8.5, 8.5, fat + 1, fat * .8 + 1, back);
          d.blob(8.5, 8, fat, fat * .6, scale);
        }, ox: 8, oy: 8).draw(c, o.dx, o.dy, alpha: .62 * fade);
        if (i % 3 == 0) {
          box(c, o.dx - 1, o.dy - fat * .8 - 2, 3, 2, glow, .6 * fade);
        }
        if (i % 4 == 1) box(c, o.dx, o.dy, 2, 1, glow, .75 * fade);
      }
      final h = body(0);
      Sprite.of('dragonhead', 30, 24, (d) {
        d.blob(13, 13, 9, 6.4, back);
        d.blob(13, 12, 8, 5, scale);
        d.blob(21, 14, 6, 3.6, back);
        d.blob(21, 13.4, 5, 2.6, scale);
        for (var i = 0; i < 6; i++) {
          d.box(9 - i, 7 - i, 2, 2, glow);
          d.box(14 - i, 6 - i, 2, 2, glow);
        }
        d.box(15, 10, 3, 3, 0xFFF6C9);
        d.set(17, 11, ink);
        d.box(25, 12, 1, 1, ink);
        for (var i = 0; i < 6; i++) {
          d.set(24 + i, 17 + i ~/ 2, glow);
        }
      }, ox: 13, oy: 13).draw(c, h.dx, h.dy, alpha: .8 * fade);
  }
}

Sprite _deer(bool drink, bool step) =>
    Sprite.of(('deer', drink, step), 38, 34, (d) {
      const coat = 0xC08A5A, light = 0xDDB083, dark = 0x8C5C42;
      // 다리
      for (final (x, back) in const [(9, true), (13, false), (21, true), (24, false)]) {
        final dx = step == back ? 1 : 0;
        d.box(x + dx, 22, 2, 11, back ? dark : coat);
        d.box(x + dx, 32, 2, 1, ink);
      }
      d.blob(17, 18, 10, 5.4, coat);
      d.blob(16, 20, 7, 2.6, light);
      for (final (x, y) in const [(12, 15), (16, 14), (20, 16), (14, 17)]) {
        d.set(x, y, 0xFFF1DC);
      }
      d.box(6, 14, 2, 4, 0xFFF1DC);
      if (drink) {
        for (var i = 0; i < 8; i++) {
          d.box(24 + i ~/ 2, 16 + i, 5, 2, coat);
        }
        d.blob(30, 26, 4.4, 3, coat);
        d.box(32, 27, 3, 2, light);
        d.set(30, 25, ink);
        d.box(25, 22, 3, 2, dark);
      } else {
        for (var i = 0; i < 9; i++) {
          d.box(23 + i ~/ 3, 16 - i, 5, 2, coat);
        }
        d.blob(28, 7, 4.4, 3.2, coat);
        d.box(31, 7, 4, 3, light);
        d.set(29, 6, ink);
        d.set(34, 7, ink);
        d.box(23, 5, 3, 2, dark);
        for (final (x, y) in const [(26, 3), (26, 2), (25, 1), (28, 3), (29, 2), (29, 1), (30, 0), (24, 0)]) {
          d.set(x, y, 0xE9D2A0);
        }
      }
      d.outline(ink);
    }, ox: 17, oy: 33);

Sprite _heron(bool look) => Sprite.of(('heron', look), 26, 38, (d) {
      const white = 0xF7FAFB, shade = 0xCBD8E2;
      d.box(12, 26, 1, 12, 0xF0B04A);
      d.box(15, 26, 1, 8, 0xF0B04A);
      d.box(13, 33, 2, 1, 0xF0B04A);
      d.blob(13, 22, 6.4, 5, white);
      d.blob(15, 23.5, 5, 3, shade);
      d.box(18, 24, 3, 3, shade);
      for (final (x, y) in const [(9, 18), (8, 16), (8, 14), (9, 12), (10, 10), (10, 8), (9, 6)]) {
        d.box(x, y, 3, 3, white);
      }
      d.blob(10, 5, 3, 2.6, white);
      if (look) {
        d.box(12, 5, 7, 1, 0xF0B04A);
        d.set(10, 4, ink);
        d.box(5, 3, 3, 1, 0x4A5A78);
      } else {
        d.box(1, 5, 7, 1, 0xF0B04A);
        d.set(9, 4, ink);
        d.box(12, 3, 4, 1, 0x4A5A78);
      }
      d.outline(ink);
    }, ox: 12, oy: 37);

Sprite _heronFlying(bool up) => Sprite.of(('heronfly', up), 46, 32, (d) {
      const white = 0xF7FAFB, shade = 0xCBD8E2;
      d.blob(22, 17, 8, 3.4, white);
      d.box(29, 17, 12, 1, 0xF0B04A);
      d.blob(13, 15, 3, 2.2, white);
      d.box(4, 15, 7, 1, 0xF0B04A);
      d.set(12, 14, ink);
      for (var i = 0; i < 13; i++) {
        final y = up ? 15 - i : 17 + i;
        d.box(19 + i ~/ 3, y, 9 - i ~/ 2, 1, i > 8 ? 0x4A5A78 : i.isEven ? white : shade);
      }
      d.outline(ink);
    }, ox: 22, oy: 17);
