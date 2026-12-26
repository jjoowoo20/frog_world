import 'dart:math' as math;
import 'dart:ui' as ui;

import '../game/frog_catalog.dart';
import 'dots.dart';
import 'palette.dart';
import 'scene.dart';

/// 하늘과 해, 달. 연못을 옆으로 밀어도 따라오지 않는다.
ui.Image bakeSky(Scene scene, PondPalette p) =>
    (_Backdrop(scene, p, 0, Rarity.common).._sky()).d.bake();

/// [page]번째 페이지의 산과 숲, 물, 물가. 옆 페이지와 이어진다.
/// [open]은 열린 페이지 수. 아직 안 열린 존의 색은 비치지 않는다.
ui.Image bakeLand(Scene scene, PondPalette p, int page, int open) {
  final zone = scene.pages[page].zone;
  Dots land(Rarity zone) =>
      (_Backdrop(scene, p.inZone(zone), page, zone)..paint()).d;
  final d = land(zone);
  // 다른 존과 맞닿은 가장자리는 두 풍경의 도트를 흩어 섞는다.
  const seam = 12;
  void melt(int next, int Function(int k) column) {
    if (next < 0 || next >= open) return;
    final other = scene.pages[next].zone;
    if (other == zone) return;
    final o = land(other);
    for (var k = 0; k < seam; k++) {
      final x = column(k);
      for (var y = 0; y < d.h; y++) {
        if (hash(x * 7 + y * 131) < .5 * (1 - k / seam)) d.set(x, y, o.at(x, y));
      }
    }
  }

  melt(page - 1, (k) => k);
  melt(page + 1, (k) => d.w - 1 - k);
  return d.bake();
}

class _Backdrop {
  _Backdrop(this.s, this.p, this.page, this.zone)
      : ox = page * s.w,
        d = Dots(s.w, s.h),
        treeTop = List.filled(s.w, s.shore);

  final Scene s;
  final PondPalette p;
  final int page;
  final Rarity zone;

  /// 이 페이지가 시작하는 칸.
  final int ox;
  final Dots d;

  /// 칸마다 숲의 꼭대기. 물에 비친 모습을 그릴 때 쓴다.
  final List<int> treeTop;

  int get w => s.w;
  int get h => s.h;
  int get shore => s.shore;

  void paint() {
    _hills();
    _trees();
    _water();
    _afloat();
    _farBank();
    _nearBank();
  }

  /// 색 띠. 띠가 바뀌는 자리만 한 줄 격자로 섞는다.
  void _bands(int top, int bottom, int steps, int Function(double k) color) {
    for (var y = top; y < bottom; y++) {
      final v = (y - top) / (bottom - top) * steps;
      final next = (y + 1 - top) / (bottom - top) * steps;
      final last = next.floor() > v.floor();
      for (var x = 0; x < w; x++) {
        final i = v.floor() + (last && x.isEven ? 1 : 0);
        d.set(x, y, color(math.min(i, steps - 1) / (steps - 1)));
      }
    }
  }

  void _sky() {
    final top = rgbOf(p.skyTop), mid = rgbOf(p.skyMid), low = rgbOf(p.skyLow);
    _bands(0, shore, 8,
        (k) => k < .5 ? blend(top, mid, k * 2) : blend(mid, low, k * 2 - 1));
    if (p.night > .4) {
      final a = (p.night - .4) / .6;
      for (var i = 0; i < w * .45; i++) {
        final x = (hash(i * 3) * w).floor();
        final y = (math.pow(hash(i * 3 + 1), 1.4) * shore * .72).floor();
        final c = blend(d.at(x, y), 0xFFF6D8, a * (.35 + hash(i * 7) * .65));
        d.set(x, y, c);
        if (i % 11 == 0) {
          final soft = blend(d.at(x, y - 1), 0xFFF6D8, a * .4);
          for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
            d.set(x + dx, y + dy, soft);
          }
        }
      }
    }
    // 해와 달
    final ox = s.w * .72, oy = shore * .36;
    for (final (r, a) in const [(19.0, .16), (14.5, .3)]) {
      final halo = Dots(w, h)..blob(ox, oy, r, r, 1);
      for (var i = 0; i < halo.px.length; i++) {
        if (halo.px[i] == 1) {
          d.px[i] = blend(d.px[i], 0xFFF6D2, a * (1 - p.night * .45));
        }
      }
    }
    d.blob(ox, oy, 10, 10, 0xFFF3C9);
    d.blob(ox - .7, oy - .7, 8.6, 8.6, 0xFFFBE6);
    if (p.night > .5) {
      const crater = 0xE3DBBC;
      d.blob(ox - 3, oy - 1.5, 2.2, 2, crater);
      d.blob(ox + 3.5, oy + 3.5, 2.6, 2.3, crater);
      d.blob(ox + 3.5, oy - 4, 1.4, 1.4, crater);
    }
  }

  void _hills() {
    void ridge(double base, double amp, double freq, double phase, int color) {
      final light = blend(color, rgbOf(p.skyLow), .35);
      for (var x = 0; x < w; x++) {
        final u = x + ox - s.cx;
        final y = (base -
                amp * (.5 + .5 * math.sin(u * freq + phase)) -
                amp * .3 * math.sin(u * freq * 2.3 + phase * 1.7))
            .round();
        d.box(x, y, 1, 2, light);
        d.box(x, y + 2, 1, shore - y, color);
      }
    }

    final far = rgbOf(p.hillFar), near = rgbOf(p.hillNear);
    ridge(shore * .72, 20, .039, .6, blend(far, rgbOf(p.skyLow), .45));
    ridge(shore * .8, 15, .05, 2.5, far);
    ridge(shore * .87, 9, .064, 4.4, near);
  }

  void _trees() {
    final dark = rgbOf(p.treeDark), light = rgbOf(p.treeLight);
    final back = blend(dark, rgbOf(p.hillNear), .5);
    for (var i = ox ~/ 7 - 2; i < (ox + w) / 7 + 2; i++) {
      final r = 5 + hash(i + 400) * 4;
      d.blob(i * 7 - ox + hash(i + 420) * 4, shore - 13 - hash(i + 440) * 6, r,
          r * 1.3, back);
      d.box(i * 7 - ox - 3, shore - 13, 12, 13, back);
    }
    final base = blend(dark, light, .3);
    final mid = blend(dark, light, .58);
    d.box(0, shore - 7, w, 7, dark);
    for (var i = ox ~/ 10 - 2; i < (ox + w) / 10 + 2; i++) {
      final x = i * 10 - ox + hash(i + 500) * 5;
      // 가운데는 낮게 틔운다
      final edge = math.min(1, ((x - s.cx) / s.cx).abs());
      final r = 6.5 + hash(i + 520) * 2 + edge * 3;
      final y = shore - 5 - r * .8 - edge * edge * 5;
      for (var u = (x - r).round(); u <= x + r; u++) {
        if (u < 0 || u >= w) continue;
        treeTop[u] = math.min(
            treeTop[u],
            (y - r * math.sqrt(math.max(0, 1 - math.pow((u - x) / r, 2))))
                .round());
      }
      d.blob(x, y, r, r, dark);
      d.box((x - r * .8).round(), y.round(), (r * 1.6).round(), 12, dark);
      d.blob(x - .8, y - .8, r - 1.4, r - 1.6, base);
      // 잎 뭉치를 왼쪽 위부터 듬성듬성 얹는다
      for (var k = 0; k < 7; k++) {
        final a = -2.5 + (hash(i * 31 + k) - .5) * 3.4;
        final q = r * (.15 + hash(i * 37 + k) * .5);
        final u = x + math.cos(a) * q, v = y + math.sin(a) * q;
        d.blob(u, v, 2.6, 1.7, mid);
        if (k < 4) d.box(u.round() - 1, v.round() - 1, 2, 1, light);
      }
      for (var k = 0; k < 5; k++) {
        final u = x + (hash(i * 41 + k) - .3) * r * 1.2;
        d.box(u.round(), (y + r * (.1 + hash(i * 43 + k) * .6)).round(), 2, 1,
            dark);
      }
    }
  }

  void _water() {
    final far = rgbOf(p.waterFar), mid = rgbOf(p.waterMid);
    final deep = rgbOf(p.waterDeep);
    _bands(shore, h, 6,
        (k) => k < .4 ? blend(far, mid, k / .4) : blend(mid, deep, (k - .4) / .6));
    // 물에 비친 숲: 아래로 갈수록 줄이 성기게 끊긴다
    final tree = blend(rgbOf(p.treeDark), rgbOf(p.treeLight), .4);
    for (var y = 0; y < 34; y++) {
      if (y > 9 && y % 4 == 3 || y > 19 && y % 2 == 1) continue;
      final shift = (math.sin(y * 1.3) * (y / 11)).round();
      for (var x = 0; x < w; x++) {
        final u = (x + shift).clamp(0, w - 1);
        if (shore - treeTop[u] > y * .95) {
          final at = d.at(x, shore + y);
          d.set(x, shore + y, blend(at, tree, .36 - y * .006));
        }
      }
    }
    // 잔물결
    for (var i = 0; i < w * h / 420; i++) {
      final k = hash(i + 200 + page * 991);
      final y = shore + 8 + (k * (h * .9 - shore)).floor();
      final x = (hash(i + 210 + page * 991) * w).floor();
      final n = 4 + (hash(i + 220) * (4 + k * 9)).floor();
      final c = i % 3 == 0 ? rgbOf(p.waterDeep) : rgbOf(p.waterFar);
      for (var u = x; u < x + n; u++) {
        if (u < w) d.set(u, y, blend(d.at(u, y), c, .55));
      }
    }
  }

  /// 물에 떨어진 단풍과 꽃잎, 물에 잠긴 별.
  void _afloat() {
    final colors = switch (zone) {
      Rarity.common => const <int>[],
      Rarity.rare => const [0xE8743C, 0xF7B154, 0xC9503A],
      Rarity.epic => const [0xFFD6E2, 0xFFB7CB, 0xFFF1F5],
      Rarity.legend => const [0xFFF6C9, 0xD8CCFF, 0xFFFFFF],
    };
    if (colors.isEmpty) return;
    for (var i = 0; i < w * h / 520; i++) {
      final x = (hash(i + 5000 + page * 313) * w).floor();
      final y = shore + 8 + (hash(i + 5100 + page * 313) * (h * .9 - shore)).floor();
      final c = colors[i % 3];
      if (zone == Rarity.legend) {
        d.set(x, y, c);
        if (i % 7 == 0) {
          final soft = blend(d.at(x + 1, y), c, .5);
          for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
            d.set(x + dx, y + dy, soft);
          }
        }
      } else {
        d.box(x, y, 2, 1, lit(c));
        if (i.isEven) d.set(x + 1, y + 1, lit(c));
      }
    }
  }

  void _farBank() {
    final dark = rgbOf(p.grassDark), light = rgbOf(p.grassLight);
    d.box(0, shore - 4, w, 4, light);
    d.box(0, shore, w, 1, dark);
    for (var x = 0; x < w; x++) {
      if (hash(x + ox + 600) > .55) d.box(x, shore - 6, 1, 3, light);
      if (hash(x + ox + 620) > .7) d.box(x, shore - 3, 1, 2, dark);
      if ((x + ox) ~/ 4 % 3 != 0) d.set(x, shore + 1, dark);
      if (hash(x + ox + 640) > .93) d.set(x, shore - 5, _flower(x + ox));
    }
  }

  int _flower(int i) {
    final c = const [0xFFF8E4, 0xFFD66B, 0xFFB7CB][(hash(i + 7) * 3).floor()];
    return lit(c);
  }

  int lit(int c) => rgbOf(ui.Color.from(
      alpha: 1,
      red: (c >> 16) / 255 * p.tint.r,
      green: (c >> 8 & 255) / 255 * p.tint.g,
      blue: (c & 255) / 255 * p.tint.b));

  int _edge(int x) =>
      (h * .925 -
              math.pow((x - s.cx) / s.cx, 2) * h * .028 +
              math.sin((x + ox) * .11) * 1.6)
          .round();

  void _nearBank() {
    final dark = rgbOf(p.grassDark), light = rgbOf(p.grassLight);
    final mid = blend(dark, light, .55);
    final shade = blend(rgbOf(p.waterDeep), dark, .35);
    for (var x = 0; x < w; x++) {
      final y = _edge(x);
      d.box(x, y - 2, 1, 3, shade);
      d.box(x, y, 1, h - y, mid);
    }
    // 물가 돌
    for (var i = 0; i < w / 15; i++) {
      final x = hash(i + 700 + page * 577) * w;
      final y = _edge(x.round()) + 1.0;
      final r = 2.8 + hash(i + 720) * 3;
      d.blob(x, y, r + .6, r * .72, lit(0xB2BCB4), lit(0x7D8D8B));
      d.box((x - r * .5).round(), (y - r * .42).round(), r.round(), 1,
          lit(0xDDE3D8));
    }
    // 풀포기
    for (var i = 0; i < w * .95; i++) {
      final x = (hash(i + 800 + page * 577) * w).floor();
      final top = _edge(x) + 2;
      final y = top + (i / (w * .95) * (h - top)).round();
      final c = hash(i + 820) > .5 ? light : dark;
      final tall = 3 + (hash(i + 840) * 4).floor();
      d.box(x, y - tall, 1, tall, c);
      d.box(x - 1, y - tall + 2, 1, tall - 2, c);
      if (i.isEven) d.box(x + 1, y - tall ~/ 2 - 1, 1, tall ~/ 2 + 1, c);
    }
    for (var i = 0; i < w / 10; i++) {
      final x = (hash(i + 900 + page * 577) * w).floor();
      final y = _edge(x) + 4 + (hash(i + 920) * (h * .05)).floor();
      final c = _flower(i + 60);
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        d.set(x + dx, y + dy, c);
      }
      d.set(x, y, lit(0xF4A83C));
    }
  }
}
