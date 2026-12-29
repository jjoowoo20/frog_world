import 'dart:math' as math;
import 'dart:ui';

import '../game/frog_catalog.dart';
import 'dots.dart';
import 'frog_actor.dart';
import 'scene.dart';

const _wet = 0x5C9DAE;

/// 물 위에 뜬 연잎. 가운데가 원점.
void paintPad(Canvas c, num x, num y, int rx, int ry) {
  Sprite.of(('pad', rx, ry), rx * 2 + 4, ry * 2 + 5, (d) {
    final cx = rx + 1.0, cy = ry + 1.0;
    d.blob(cx + 1, cy + 2, rx + .0, ry + .0, _wet);
    d.blob(cx, cy, rx + .0, ry + .0, 0x86C76C, 0x5FA65A);
    d.blob(cx - rx * .08, cy - ry * .12, rx * .8, ry * .7, 0x93D178);
    for (final (dx, dy) in const [
      (-1.0, .1), (-.7, .62), (-.1, .8), (.45, .78), (-.75, -.5), (.5, -.65),
    ]) {
      for (var i = 2; i < rx * .72; i++) {
        d.set((cx + dx * i).floor(), (cy + dy * i * ry / rx).floor(), 0x74B862);
      }
    }
    // 연잎의 트인 홈
    for (var i = 0; i < rx; i++) {
      final px = (cx + rx * .3 + i).floor();
      final t = (i * .22).floor();
      for (var k = -t; k <= t; k++) {
        final py = (cy + ry * .25 + i * .1 + k).floor();
        if (d.at(px, py) != -1) d.set(px, py, _wet);
      }
    }
  }, ox: rx + 1, oy: ry + 1).draw(c, x, y);
}

void paintBloom(Canvas c, num x, num y) => Sprite.art('bloom', const [
      '....#....',
      '.#.#f#.#.',
      '#f#fwf#f#',
      '#ff#f#ff#',
      '.#ffyff#.',
      '..#####..',
    ], const {
      'f': 0xFFB7CB,
      'w': 0xFFE3EA,
      'y': 0xF7DD85,
    }).draw(c, x - 4, y - 6);

/// 개구리가 앉는 자리. [x], [y]는 발밑.
void paintSeat(Canvas c, FrogId id, num x, num y) {
  switch (specOf(id).seat) {
    case Seat.pad:
      final r = id == FrogId.chubby || id == FrogId.tree ? 25 : 22;
      paintPad(c, x, y - 2, r, r * 9 ~/ 25);
    case Seat.stone:
      Sprite.of('stone', 48, 24, (d) {
        d.blob(24, 14, 21, 8, _wet);
        d.blob(23, 11, 21, 8, 0xA9B3AC, 0x84918F);
        d.blob(22, 9.5, 19, 6, 0xCDD3C8);
        for (final (x, y, l) in const [
          (4, 9, 6), (6, 11, 4), (35, 12, 6), (37, 10, 4), (8, 6, 3), (30, 15, 5),
        ]) {
          d.box(x, y, l, 1, 0x8FBF70);
        }
        d.box(5, 16, 3, 1, 0x7D8B88);
        d.box(26, 17, 4, 1, 0x8C9995);
      }, ox: 23, oy: 12).draw(c, x, y);
    case Seat.stump:
      Sprite.of('stump', 46, 28, (d) {
        d.blob(24, 17, 21, 7, _wet);
        d.box(5, 10, 36, 7, 0xA9744F);
        d.blob(23, 17, 18, 5, 0xA9744F);
        d.box(35, 10, 6, 7, 0x8C5C42);
        for (final (x, n) in const [(9, 5), (16, 4), (24, 6), (31, 4)]) {
          d.box(x, 15, 1, n, 0x8C5C42);
        }
        d.blob(23, 10, 18, 6, 0xE9C68F, 0xB98455);
        d.blob(23, 10, 11, 3.4, 0xE9C68F, 0xD0A56C);
        d.box(5, 13, 3, 1, 0x8FBF70);
        d.box(4, 14, 5, 2, 0x7FB062);
      }, ox: 23, oy: 13).draw(c, x, y);
    case Seat.mud:
      Sprite.of('mud', 54, 22, (d) {
        d.blob(27, 11, 26, 9, 0x7FA8A4);
        d.blob(27, 10, 24, 8, 0x9A7354, 0x7A543B);
        d.blob(24, 8.5, 17, 4.5, 0xAE8763);
        for (final (x, y, l) in const [(8, 12, 5), (37, 13, 6), (28, 15, 4), (42, 9, 3)]) {
          d.box(x, y, l, 1, 0x7A543B);
        }
      }, ox: 27, oy: 12).draw(c, x, y);
    case Seat.ice:
      Sprite.of('ice', 52, 22, (d) {
        d.blob(27, 13, 24, 7, _wet);
        d.blob(26, 11, 24, 7.5, 0xBFE4F2, 0x8FC3DA);
        d.blob(25, 9.5, 22, 6, 0xEDF9FF);
        for (final (x, y, l) in const [(8, 8, 5), (13, 11, 4), (36, 9, 6), (31, 13, 5)]) {
          d.box(x, y, l, 1, 0xBFE4F2);
        }
      }, ox: 26, oy: 12).draw(c, x, y);
    case Seat.throne:
      Sprite.of('throne', 60, 28, (d) {
        d.blob(31, 19, 28, 8, _wet);
        d.blob(30, 15, 28, 10, 0x9AA6A0, 0x76847F);
        d.blob(29, 12, 25, 7.5, 0xBCC5BC);
        for (var i = 0; i < 34; i++) {
          final x = (hash(i + 10) * 56).floor() + 2;
          final y = 15 + (hash(i + 11) * 9).floor();
          if (d.at(x, y) != -1 && d.at(x + 2, y) != -1) {
            d.box(x, y, 3, 1, i.isEven ? 0x8FBF70 : 0x74A85F);
          }
        }
        // 방석
        d.blob(30, 11.5, 19, 5, 0xC75B66, 0x8C3B49);
        d.blob(29, 10.5, 15, 3, 0xDB7A80);
      }, ox: 30, oy: 13).draw(c, x, y);
    case Seat.cloud:
      Sprite.of('cloudshade', 40, 9, (d) => d.blob(20, 4.5, 18, 3.5, 0x6FB3C0),
          ox: 20, oy: 3).draw(c, x, y, alpha: .7);
    case Seat.cup:
    case Seat.soak:
      break;
  }
}

// ── 풀숲과 팻말 ───────────────────────────────────────

const bushW = 56, bushH = 36;

/// 손님이 찾아오는 풀숲. 밑동 가운데가 원점.
///
/// 물방울이 찰수록 잦게 부스럭거리고, 손님이 닿으면 [guest]가 고개를 내민다.
void paintBush(Canvas c, Offset at, double t,
    {required double approach,
    FrogId? guest,
    Tally? tally,
    double burst = 1e9}) {
  final ready = guest != null;
  final gap = ready ? 2.2 : lerp(9, 3.4, approach);
  final hold = ready ? 1.1 : lerp(.35, .9, approach);
  final shaking = t % gap < hold || burst < .7;
  final shake = shaking ? const [-1, 1, 0][(t * 12).floor() % 3] : 0;

  if (guest != null) {
    final up = t % 2.2 < 1.1 ? 1 : 0;
    c.save();
    c.translate(at.dx, at.dy - bushH - 7 - up);
    paintPeekingHead(c, guest, t);
    c.restore();
  }
  Sprite.of('bush', bushW, bushH, (d) {
    const clumps = [
      (11.0, 23.0, 9.5), (45.0, 23.0, 9.5), (19.0, 13.5, 10.5),
      (37.0, 13.5, 10.5), (28.0, 11.0, 10.0), (28.0, 24.0, 12.0),
    ];
    for (final (x, y, r) in clumps) {
      d.blob(x, y, r, r, 0x5B9C55);
    }
    d.box(8, 24, 40, 11, 0x5B9C55);
    d.blob(12, 29, 9, 6.5, 0x5B9C55);
    d.blob(44, 29, 9, 6.5, 0x5B9C55);
    for (final (x, y, r) in clumps) {
      d.blob(x - .8, y - 1, r - 1.8, r - 2, 0x74B862);
      d.blob(x - 1.8, y - 2.8, r * .56, r * .46, 0x93D178);
    }
    // 잎 결
    for (var i = 0; i < 60; i++) {
      final x = (hash(i + 30) * bushW).floor();
      final y = 3 + (hash(i + 31) * (bushH - 6)).floor();
      if (d.at(x, y) == -1 || d.at(x + 2, y + 1) == -1) continue;
      final k = i % 3 == 0 ? 0xA9DE8A : 0x4F8C4E;
      d.set(x, y, k);
      d.set(x + 1, y + 1, k);
      d.set(x + 2, y, k);
    }
    for (final (x, y) in const [(12, 17), (24, 6), (41, 10), (47, 21), (8, 26), (33, 18)]) {
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        d.set(x + dx, y + dy, 0xFFFDF2);
      }
      d.set(x, y, 0xF7C04A);
    }
    d.outline(ink);
  }, ox: bushW ~/ 2, oy: bushH).draw(c, at.dx + shake, at.dy);

  if (tally != null && !ready) _sign(c, at, t, tally);

  // 밑동을 덮는 풀
  Sprite.of('bushfoot', bushW + 8, 9, (d) {
    for (var i = 0; i < 50; i++) {
      final x = (hash(i + 60) * (bushW + 6)).floor() + 1;
      final n = 3 + (hash(i + 61) * 5).floor();
      d.box(x, 9 - n, 1, n, i.isEven ? 0x8ECB74 : 0x6BAA5C);
    }
  }, ox: bushW ~/ 2 + 4, oy: 5).draw(c, at.dx, at.dy);

  if (burst < 1.2) {
    for (var i = 0; i < 14; i++) {
      final a = -math.pi * (.08 + hash(i + 300) * .84);
      final v = 26 + hash(i + 320) * 34;
      box(c, at.dx + math.cos(a) * v * burst,
          at.dy - 22 + math.sin(a) * v * burst + 42 * burst * burst,
          i.isEven ? 2 : 1, 1, i % 3 == 0 ? 0xA9DE8A : 0x5B9C55);
    }
  }
}

/// 팻말에 적힐 것: 모은 물방울과 드는 물방울, 초대장을 보냈는지.
class Tally {
  const Tally(this.have, this.cost, {this.invited = false});

  final int have, cost;
  final bool invited;
  bool get enough => have >= cost;

  /// 다 찼을 때는 넘치는 만큼을 적지 않는다.
  String get text => '${math.min(have, cost)}/$cost';
}

const _digits = [
  '###|#.#|#.#|#.#|###', '.#.|##.|.#.|.#.|###', '###|..#|###|#..|###',
  '###|..#|.##|..#|###', '#.#|#.#|###|..#|..#', '###|#..|###|..#|###',
  '###|#..|###|#.#|###', '###|..#|.#.|.#.|.#.', '###|#.#|###|#.#|###',
  '###|#.#|###|..#|###',
];

int _widthOf(String text) =>
    text.length * 4 - 1;

/// 도트 숫자. [text]는 숫자와 '/', '+'.
void drawNumber(Canvas c, String text, int x, int y, int color) {
  for (final ch in text.split('')) {
    final art = switch (ch) {
      '/' => const ['..k', '..k', '.k.', 'k..', 'k..'],
      '+' => const ['...', '.k.', 'kkk', '.k.', '...'],
      _ => _digits[int.parse(ch)].replaceAll('#', 'k').split('|'),
    };
    Sprite.art(('digit', ch, color), art, {'k': color}).draw(c, x, y);
    x += 4;
  }
}

/// "+3"이 떠오르며 반짝인다. [k] 0..1.
void paintGain(Canvas c, Offset at, double k, int amount) {
  final text = '+$amount';
  final x = at.dx.round() - _widthOf(text) ~/ 2;
  final y = (at.dy - 6 - k * 13).round();
  for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
    drawNumber(c, text, x + dx, y + dy, ink);
  }
  drawNumber(c, text, x, y, 0xFFFFFF);
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    box(c, at.dx + math.cos(a) * (4 + k * 10), at.dy + math.sin(a) * (4 + k * 8),
        1, 1, 0xDDF6FF, 1 - k);
  }
}

/// 풀숲에 꽂힌 나무 팻말. 모은 물방울이 늘 적혀 있고, 다 차면 초대장이 놓인다.
void _sign(Canvas c, Offset at, double t, Tally tally) {
  final letter = tally.enough || tally.invited;
  final w = letter ? 27 : _widthOf(tally.text) + 17;
  final x0 = at.dx.round() - w ~/ 2;
  final y0 = at.dy.round() - 21;
  Sprite.of(('sign', w), w, 20, (d) {
    d.box(w ~/ 2 - 2, 12, 4, 8, ink);
    d.box(w ~/ 2 - 1, 12, 2, 8, 0x9A6840);
    d.box(1, 0, w - 2, 13, ink);
    d.box(0, 1, w, 11, ink);
    d.box(1, 1, w - 2, 11, 0xD9A66A);
    d.box(1, 1, w - 2, 1, 0xF0C98F);
    d.box(1, 10, w - 2, 2, 0xB98455);
  }).draw(c, x0, y0);
  if (tally.invited) {
    // 손님이 오는 중
    for (var i = 0; i < 3; i++) {
      final up = (t * 4).floor() % 3 == i ? 1 : 0;
      box(c, x0 + 8 + i * 4, y0 + 6 - up, 2, 2, ink);
    }
    return;
  }
  if (letter) {
    final up = t % 1 < .5 ? 1 : 0;
    Sprite.art('letter', const [
      '#############',
      '#ww#######ww#',
      '#wwww###wwww#',
      '#wwwwrrrwwww#',
      '#wwwwrrrwwww#',
      '#wwwwwwwwwww#',
      '#############',
    ], const {'w': 0xFFF9EC, 'r': 0xE0695A})
        .draw(c, x0 + 7, y0 + 3 - up);
    return;
  }
  Sprite.art('tinydrop', const ['..#..', '.#a#.', '#waa#', '#aaa#', '.###.'],
      const {'a': 0x8FD6F2, 'w': 0xFFFFFF}).draw(c, x0 + 4, y0 + 4);
  drawNumber(c, tally.text, x0 + 12, y0 + 4, ink);
}

// ── 그 밖의 풍경 ──────────────────────────────────────

/// 위에서 늘어진 버들가지. 바람 세기마다 한 장씩 구워 돌려 쓴다.
void paintWillow(Canvas c, Scene s, double t) {
  for (final side in const [-1, 1]) {
    final n = side < 0 ? 8 : 5;
    for (var i = 0; i < n; i++) {
      final seed = i * 17 + (side < 0 ? 0 : 500);
      final off = i * 5 + (hash(seed + 9) * 4).floor();
      final x = side < 0 ? 1 + off : s.w - 2 - off;
      final len =
          ((side < 0 ? 74 : 44) * (1 - i / n * .62) * (.75 + hash(seed) * .4))
              .round();
      final wind = (math.sin(t * .8 + i * .55) * 2.4).round();
      Sprite.of(('willow', seed, len, wind), 17, len + 4, (d) {
        for (var y = 0; y < len; y++) {
          final u = 8 + (wind * math.pow(y / len, 1.4)).round();
          d.set(u, y, 0x5C8F4C);
          if (y < 2 || (y + seed * 3) % 5 != 0 && hash(seed + y * 7) < .86) continue;
          final leaf = hash(seed + y) > .45 ? 0x8CC765 : 0x6DAE58;
          for (final q in const [-1, 1]) {
            d.set(u + q, y, leaf);
            d.set(u + q * 2, y + 1, leaf);
            d.set(u + q * 2, y + 2, leaf);
          }
        }
      }, ox: 8).draw(c, x, 0);
    }
  }
}

void paintReeds(Canvas c, num x, num y, double t) {
  final wind = (math.sin(t * .9) * 1.3).round();
  Sprite.of(('reeds', wind), 34, 52, (d) {
    for (var i = 0; i < 8; i++) {
      final x = 7 + i * 3;
      final h = 22 + (hash(i + 40) * 24).round();
      final lean = (hash(i + 44) - .5) * 7 + wind;
      final color = i.isEven ? 0x7DBA62 : 0x5C9E55;
      for (var y = 0; y < h; y++) {
        final u = x + (lean * math.pow(y / h, 2)).round();
        d.box(u, 51 - y, y < h * .5 ? 2 : 1, 1, color);
      }
      if (i % 3 == 1) {
        final u = x + lean.round();
        d.box(u - 1, 50 - h - 5, 3, 8, 0x9A6840);
        d.box(u - 1, 50 - h - 5, 1, 8, 0xB98455);
        d.set(u, 50 - h - 6, 0x7DBA62);
      }
    }
    for (var i = 0; i < 24; i++) {
      final n = 3 + (hash(i + 70) * 6).floor();
      d.box(2 + (hash(i + 71) * 30).floor(), 52 - n, 1, n,
          i.isEven ? 0x8ECB74 : 0x6BAA5C);
    }
  }, ox: 12, oy: 52).draw(c, x, y);
}

void paintKoi(Canvas c, Scene s, double t) {
  const looks = [(0xF79A5E, 0xFFF1E0), (0xFFF1E0, 0xEE7A5C), (0xF8CE6A, 0xFFF1E0)];
  for (var i = 0; i < 3; i++) {
    final a = t * (.1 + i * .016) + i * 2.3;
    final right = math.cos(a) > 0;
    final wag = (t * 3 + i).floor().isEven;
    final (body, patch) = looks[i];
    Sprite.of(('koi', i, right, wag), 17, 9, (d) {
      void put(int x, int y, int c) => d.set(right ? x : 16 - x, y, c);
      for (final (y, from, to) in const [(1, 7, 12), (2, 5, 14), (3, 4, 15), (4, 5, 14), (5, 7, 12)]) {
        for (var x = from; x < to; x++) {
          put(x, y, body);
        }
      }
      for (final (x, y) in const [(8, 1), (9, 1), (8, 2), (9, 2), (10, 2), (6, 3), (6, 4), (7, 4)]) {
        put(x, y, patch);
      }
      final k = wag ? 1 : 0;
      for (final (x, y) in [(3, 2 + k), (2, 1 + k), (1, 1 + k), (3, 3 + k), (2, 4 + k), (1, 4 + k)]) {
        put(x, y, body);
      }
      put(13, 2, ink);
    }).draw(c, s.cx + math.sin(a) * s.w * .4 - 8,
        s.h * (.66 + i * .055) + math.sin(a * 2 + i) * s.h * .07,
        alpha: .62);
  }
}

void paintClouds(Canvas c, Scene s, double t, int color, double alpha) {
  final n = (s.w / 60).ceil() + 1;
  final span = s.w + 60;
  for (var i = 0; i < n; i++) {
    final x = (hash(i + 40) * 40 + i * span / n + t * (.35 + hash(i) * .3)) % span;
    final y = s.shore * (.2 + hash(i + 20) * .36);
    Sprite.of(('cloud', i, color), 44, 18, (d) {
      for (final (x, y, r) in [
        (11.0, 11.0, 5.0), (19.0, 8.5, 7.0 + hash(i) * 1), (28.0, 9.5, 6.0), (35.0, 12.0, 4.0),
      ]) {
        d.blob(x, y, r, r, color);
      }
      d.box(4, 14, 40, 4, -1);
      d.box(7, 13, 31, 1, color);
    }, ox: 44).draw(c, x, y, alpha: alpha);
  }
}

/// 물에 퍼지는 동그라미.
void paintRing(Canvas c, num x, num y, int r, double alpha) =>
    Sprite.of(('ring', r), r * 2 + 1, r + 1, (d) {
      final ry = math.max(1, r * .42);
      for (var a = 0.0; a < math.pi * 2; a += .5 / r) {
        d.set((r + math.cos(a) * r).round(), (ry + math.sin(a) * ry).round(),
            0xF2FFFB);
      }
    }, ox: r, oy: (r * .42).round()).draw(c, x, y, alpha: alpha);
