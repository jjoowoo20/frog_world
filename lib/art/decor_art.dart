import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../game/decor.dart';
import 'dots.dart';
import 'frog_sprites.dart';

/// 소품 위에서 단골이 있는 곳. 놓인 자리에서 몇 칸 옮겨 그릴지.
///
/// [stuck]은 미끄럼틀이 막혀 꼭대기에서 기다리는 중.
Offset perchOn(DecorId id, double t, {bool stuck = false}) {
  switch (id) {
    case DecorId.hammock:
      return Offset(0, t % 3.2 < 1.6 ? -6 : -7);
    case DecorId.stage:
      return const Offset(0, -5);
    case DecorId.fountain:
      return const Offset(0, -2);
    case DecorId.telescope:
      return const Offset(-9, 0);
    case DecorId.campfire:
      return const Offset(-7, 0);
    case DecorId.lamp:
      return const Offset(6, 0);
    case DecorId.pinwheel:
      return const Offset(-5, 0);
    case DecorId.slide:
      if (stuck) return const Offset(-15, -25);
      // 오르고, 한숨 돌리고, 내려오고, 총총 돌아간다.
      final x = t % 6;
      if (x < 1.6) return Offset(-15, -(x / 1.6 * 5).floor() * 5);
      if (x < 2.2) return const Offset(-15, -25);
      if (x < 3.1) {
        final k = (x - 2.2) / .9;
        return Offset(-12 + k * 34, -24 + k * k * 23);
      }
      if (x < 3.8) return const Offset(22, -1);
      final k = (x - 3.8) / 2.2;
      return Offset(
          22 - k * 37, -(math.sin(k * 4 * math.pi).abs() * 4).roundToDouble());
  }
}

const _w = 72, _h = 64, _ox = 36, _oy = 50;

void _sprite(Canvas c, Object key, num x, num y, void Function(Dots d) draw,
        {double alpha = 1}) =>
    Sprite.of(key, _w, _h, draw, ox: _ox, oy: _oy).draw(c, x, y, alpha: alpha);

/// 통나무 뗏목.
void _raft(Dots d) {
  d.blob(_ox + 1, _oy + 3, 32, 8, 0x5C9DAE);
  d.box(_ox - 29, _oy - 4, 58, 11, 0xC68F5C);
  for (var i = 0; i < 4; i++) {
    d.box(_ox - 29, _oy - 2 + i * 3, 58, 1, 0xA9744F);
  }
  d.box(_ox - 29, _oy + 6, 58, 2, 0x8C5C42);
  for (final x in const [-22, 20]) {
    d.box(_ox + x, _oy - 4, 2, 11, 0xE9D2A0);
  }
  d.box(_ox - 30, _oy - 3, 1, 9, 0x8C5C42);
  d.box(_ox + 29, _oy - 3, 1, 9, 0x8C5C42);
}

void _frame(Dots d, int x, int y, int w, int h, int color) {
  d.box(x - 1, y - 1, w + 2, h + 2, ink);
  d.box(x, y, w, h, color);
}

/// 개구리 뒤에 오는 부분.
void paintDecorBack(Canvas c, DecorId id, num x, num y, double t,
    {double night = 0}) {
  if (id != DecorId.fountain) _sprite(c, 'raft', x, y, _raft);
  switch (id) {
    case DecorId.hammock:
      _sprite(c, 'hammockback', x, y, (d) {
        for (final px in const [-26, 23]) {
          _frame(d, _ox + px, _oy - 27, 3, 30, 0xB07A4E);
        }
        for (var i = -23; i <= 23; i++) {
          final sag = ((1 - (i / 23) * (i / 23)) * 13).round();
          d.box(_ox + i, _oy - 22 + sag, 1, 8, 0xC75B66);
          d.set(_ox + i, _oy - 23 + sag, ink);
        }
      });
    case DecorId.stage:
      _sprite(c, 'stageback', x, y, (d) {
        d.box(_ox - 28, _oy - 40, 56, 40, ink);
        for (var i = 0; i < 54; i++) {
          final fold = const [0xC9505C, 0xD9646E, 0xD9646E, 0xB8434F][i % 4];
          final part = 9 - (i - 27).abs() ~/ 3;
          d.box(_ox - 27 + i, _oy - 39, 1, 39, fold);
          if (part > 0) d.box(_ox - 27 + i, _oy - 30, 1, 30, 0x5B4A78);
        }
        for (var i = 0; i < 9; i++) {
          d.blob(_ox - 24 + i * 6, _oy - 38, 3.4, 4, 0xF7DD85, ink);
        }
        for (final (sx, sy) in const [(-6, -24), (5, -27), (0, -20)]) {
          d.set(_ox + sx, _oy + sy, 0xFFF1B8);
        }
        _frame(d, _ox - 29, _oy - 5, 58, 9, 0xD9A66A);
        d.box(_ox - 29, _oy - 5, 58, 1, 0xF0C98F);
      });
    case DecorId.slide:
      _sprite(c, 'slide', x, y, (d) {
        // 사다리와 꼭대기
        _frame(d, _ox - 23, _oy - 25, 2, 28, 0x6E9BD1);
        _frame(d, _ox - 11, _oy - 25, 2, 28, 0x6E9BD1);
        for (var i = 0; i < 5; i++) {
          d.box(_ox - 21, _oy - 20 + i * 5, 10, 1, ink);
        }
        _frame(d, _ox - 23, _oy - 25, 15, 3, 0xF7DD85);
        // 휘어진 미끄럼판
        for (var i = 0; i <= 36; i++) {
          final k = i / 36;
          final sy = _oy - 24 + (k * k * 24).round();
          d.box(_ox - 9 + i, sy - 1, 1, 8, ink);
        }
        for (var i = 0; i <= 36; i++) {
          final k = i / 36;
          final sy = _oy - 24 + (k * k * 24).round();
          d.box(_ox - 9 + i, sy, 1, 2, 0xFFB3A6);
          d.box(_ox - 9 + i, sy + 2, 1, 4, 0xE0695A);
        }
      });
    case DecorId.lamp:
      if (night > .2 || t % 9 > .3) {
        for (final (r, a) in const [(20, .16), (13, .24)]) {
          Sprite.of(('lampglow', r), 41, 41,
                  (d) => d.blob(20.5, 20.5, r + .4, r + .4, 0xFFF1A8),
                  ox: 20, oy: 20)
              .draw(c, x - 18, y - 30, alpha: a + night * .22);
        }
      }
      _sprite(c, 'lamp', x, y, (d) {
        _frame(d, _ox - 25, _oy - 34, 2, 36, 0x6B6480);
        _frame(d, _ox - 29, _oy, 10, 3, 0x6B6480);
        for (var i = 0; i < 9; i++) {
          d.box(_ox - 21 - i, _oy - 42 + i, 9 + i, 1, ink);
          if (i > 0) d.box(_ox - 20 - i, _oy - 42 + i, 7 + i, 1, 0xF9C74F);
        }
        d.box(_ox - 30, _oy - 33, 19, 1, ink);
        d.box(_ox - 24, _oy - 32, 7, 2, 0xFFF6C9);
      });
    case DecorId.pinwheel:
      _sprite(c, 'pinpole', x, y,
          (d) => _frame(d, _ox + 21, _oy - 32, 2, 34, 0xF4EBDD));
      final turn = (t * 9).floor() % 4;
      Sprite.of(('pinwheel', turn), 27, 27, (d) {
        const colors = [0xE0695A, 0xF7DD85, 0x6E9BD1, 0x7FBF62];
        for (var y = 0; y < 27; y++) {
          for (var x = 0; x < 27; x++) {
            final dx = x - 13, dy = y - 13;
            final r = math.sqrt(dx * dx + dy * dy);
            if (r > 11) continue;
            final a = (math.atan2(dy, dx) + math.pi * 2 - turn * math.pi / 8) %
                (math.pi / 2) /
                (math.pi / 2);
            final blade = ((math.atan2(dy, dx) + math.pi * 2 - turn * math.pi / 8) %
                        (math.pi * 2) ~/
                    (math.pi / 2)) %
                4;
            if (a < .62 && r < 11 * (1 - a * .55)) d.set(x, y, colors[blade]);
          }
        }
        d.outline(ink);
        d.blob(13.5, 13.5, 1.8, 1.8, 0xFFFFFF, ink);
      }, ox: 13, oy: 13).draw(c, x + 22, y - 33);
    case DecorId.fountain:
      _sprite(c, 'basin', x, y, (d) {
        d.blob(_ox + 1, _oy + 3, 32, 9, 0x5C9DAE);
        d.blob(_ox + 0, _oy + 1, 31, 9, 0xD5DBD6, ink);
        d.blob(_ox + 0, _oy - 1, 27, 6.4, 0x8FD3EC, 0x9DAAA6);
        d.box(_ox - 20, _oy + 7, 40, 1, 0xB4BEB8);
      });
    case DecorId.telescope:
    case DecorId.campfire:
      break;
  }
}

/// 개구리 앞에 오는 부분.
void paintDecorFront(Canvas c, DecorId id, num x, num y, double t) {
  switch (id) {
    case DecorId.hammock:
      _sprite(c, 'hammockfront', x, y, (d) {
        for (var i = -23; i <= 23; i++) {
          final sag = ((1 - (i / 23) * (i / 23)) * 13).round();
          final deep = 3 + ((1 - (i / 23) * (i / 23)) * 6).round();
          final top = _oy - 18 + sag;
          d.set(_ox + i, top - 1, ink);
          d.box(_ox + i, top, 1, deep, i ~/ 4 % 2 == 0 ? 0xF7DD85 : 0xE0808A);
          d.set(_ox + i, top + deep, ink);
        }
      });
    case DecorId.stage:
      _sprite(c, 'mic', x, y, (d) {
        d.box(_ox + 17, _oy - 15, 1, 12, ink);
        d.box(_ox + 14, _oy - 3, 7, 1, ink);
        d.blob(_ox + 16.5, _oy - 16.5, 2.4, 2.6, 0xB9C0C4, ink);
      });
    case DecorId.telescope:
      _sprite(c, 'telescope', x, y, (d) {
        for (final (dx, step) in const [(-1, -1), (1, 1), (0, 0)]) {
          for (var i = 0; i < 16; i++) {
            d.box(_ox + 17 + dx + step * i ~/ 3, _oy - 14 + i, 2, 1, ink);
          }
        }
        // 비스듬한 경통
        for (var i = 0; i < 24; i++) {
          final ty = _oy - 12 - i * 2 ~/ 3;
          final fat = i > 15 ? 7 : 5;
          d.box(_ox + 7 + i, ty - fat ~/ 2 - 1, 1, fat + 2, ink);
        }
        for (var i = 1; i < 23; i++) {
          final ty = _oy - 12 - i * 2 ~/ 3;
          final fat = i > 15 ? 7 : 5;
          final band = i == 6 || i == 15 || i == 16;
          d.box(_ox + 7 + i, ty - fat ~/ 2, 1, fat, band ? 0xF7DD85 : 0x6E7FC4);
          d.set(_ox + 7 + i, ty - fat ~/ 2, band ? 0xFFF1B8 : 0xA6B3E6);
        }
      });
      if (t % 4 < .5) box(c, x + 31, y - 31, 1, 1, 0xFFFFFF);
    case DecorId.campfire:
      final f = (t * 7).floor() % 3;
      Sprite.of('fireglow', 41, 31,
              (d) => d.blob(20.5, 15.5, 19, 14, 0xFFD27A),
              ox: 20, oy: 15)
          .draw(c, x + 20, y - 8, alpha: f == 1 ? .26 : .2);
      Sprite.of(('fire', f), 23, 27, (d) {
        final tall = const [15.0, 17.0, 14.0][f];
        for (var i = 0; i < tall; i++) {
          final k = i / tall;
          final wide = (6.5 * math.sin((1 - k) * math.pi * .62)).round();
          final sway = (math.sin(i * .5 + f * 2) * k * 2.4).round();
          d.box(11 + sway - wide, 20 - i, wide * 2 + 1, 1, 0xF07A3C);
          if (wide > 2 && i < tall * .7) {
            d.box(11 + sway - wide + 2, 20 - i, wide * 2 - 3, 1, 0xF9B54C);
          }
          if (wide > 4 && i < tall * .4) {
            d.box(11 + sway - 1, 20 - i, 3, 1, 0xFFF1B8);
          }
        }
        d.outline(ink);
        d.box(2, 20, 19, 5, ink);
        d.box(3, 21, 17, 3, 0x9A6840);
        d.box(3, 21, 17, 1, 0xC68B4E);
        d.box(8, 21, 1, 3, 0x6B4229);
        d.box(15, 21, 1, 3, 0x6B4229);
      }, ox: 11, oy: 23).draw(c, x + 20, y + 1);
      for (var i = 0; i < 3; i++) {
        final k = (t * .6 + i / 3) % 1;
        box(c, x + 18 + i * 3 + math.sin(t * 2 + i) * 2, y - 18 - k * 16, 1, 1,
            0xFFC15A, 1 - k);
      }
    case DecorId.fountain:
      for (final side in const [-1, 1]) {
        for (var i = 0; i < 11; i++) {
          final k = (t * .8 + i / 11) % 1;
          box(c, x + side * (25 - k * 15), y - math.sin(k * math.pi) * 25, 2, 2,
              i.isEven ? 0xE4F8FF : 0xA9DDF0);
        }
        Sprite.of('nozzle', 7, 7, (d) {
          d.box(1, 1, 5, 5, ink);
          d.box(2, 2, 3, 3, 0xB4BEB8);
        }, ox: 3, oy: 3).draw(c, x + side * 26, y);
      }
    case DecorId.slide:
    case DecorId.lamp:
    case DecorId.pinwheel:
      break;
  }
}

/// 화면을 가로지르는 날벌레. 눌러서 잡는다.
void paintSnackFly(Canvas c, Offset at, double t) {
  final up = (t * 14).floor().isEven;
  Sprite.of(('snackfly', up), 15, 12, (d) {
    for (final x in const [4.0, 11.0]) {
      d.blob(x, up ? 3.5 : 5.5, 3.2, up ? 2.8 : 1.8, 0xF4FBFF);
    }
    d.blob(7.5, 7.5, 3.4, 2.8, 0x5C5870);
    d.outline(ink);
    d.set(6, 6, 0xFFFFFF);
    d.set(9, 6, 0xFFFFFF);
  }, ox: 7, oy: 6).draw(c, at.dx, at.dy);
}

/// "+1"과 반짝임. [k] 0..1.
void paintCatch(Canvas c, Offset at, double k) {
  Sprite.art('plusone', const [
    '......ww',
    '.w...www',
    'www...ww',
    '.w....ww',
    '......ww',
  ], const {'w': 0xFFFFFF}).draw(c, at.dx - 4, at.dy - 4 - k * 14,
      alpha: k > .7 ? .5 : 1);
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    box(c, at.dx + math.cos(a) * (4 + k * 10), at.dy + math.sin(a) * (4 + k * 8),
        1, 1, 0xFFF1B8, 1 - k);
  }
}

/// 먹이를 받은 개구리의 하트. [k] 0..1, [grew]는 하트가 새로 찬 때.
void paintHearts(Canvas c, Offset at, double k, bool grew) {
  for (var i = 0; i < (grew ? 5 : 2); i++) {
    final from = i * .09;
    if (k < from) continue;
    prop('heart', heart).draw(
        c,
        at.dx - 12 + (grew ? i * 5 : i * 16) + math.sin(k * 9 + i) * 2,
        at.dy - 24 - (k - from) * 22,
        alpha: k > .8 ? .5 : 1);
  }
}
