import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../game/frog_catalog.dart';
import '../game/incidents.dart';
import 'dots.dart';
import 'frog_sprites.dart';

/// 사건의 소품과 효과. 개구리는 이미 그려져 있고 그 위에 얹는다.
///
/// [s]는 사건이 시작된 뒤의 초, [at]은 그 개구리의 발밑.
void paintIncident(
        Canvas c, IncidentId id, double s, Offset Function(FrogId) at) =>
    _Stage(c, s, at).play(id);

class _Stage {
  _Stage(this.c, this.s, this.at);

  final Canvas c;
  final double s;
  final Offset Function(FrogId) at;

  bool _in(double from, double to) => s >= from && s < to;

  Offset _head(FrogId id) => at(id) - const Offset(0, 13);

  /// [from]에서 [to]로 던진 물건이 지금 있는 곳. 날아가는 중이 아니면 null.
  Offset? _throw(Offset from, Offset to, double start, double time,
      [double height = 22]) {
    final k = (s - start) / time;
    if (k < 0 || k >= 1) return null;
    return Offset.lerp(from, to, k)! -
        Offset(0, math.sin(k * math.pi) * height);
  }

  void _burst(Offset o, double start, List<int> colors) {
    final k = (s - start) / .6;
    if (k < 0 || k >= 1) return;
    for (var i = 0; i < 9; i++) {
      final a = i * math.pi * 2 / 9;
      box(c, o.dx + math.cos(a) * k * 12, o.dy + math.sin(a) * k * 8 + k * k * 5,
          2, 1, colors[i % colors.length], 1 - k);
    }
  }

  void _rise(String name, List<String> art, Offset o, double phase,
      [double reach = 20]) {
    final k = (s * .55 + phase) % 1;
    if (k > .85) return;
    prop(name, art).draw(
        c, o.dx + math.sin(k * 7 + phase * 9) * 3, o.dy - k * reach);
  }

  void play(IncidentId id) {
    switch (id) {
      case IncidentId.flyDuel:
        _flyDuel();
      case IncidentId.leafBlanket:
        _leafBlanket();
      case IncidentId.jumpClass:
        if (_in(10.6, 13)) {
          final o = _head(FrogId.blush);
          _rise('heart', heart, o + const Offset(-10, -8), 0);
          _rise('heart', heart, o + const Offset(8, -8), .5);
        }
      case IncidentId.mudBall:
        _mudBall();
      case IncidentId.yawnChain:
        _yawnChain();
      case IncidentId.stoneSeat:
        // 참느라 흘리는 땀
        if (_in(5, 12)) {
          final o = at(FrogId.pebble);
          final k = (s * .9) % 1;
          box(c, o.dx + 14, o.dy - 13 + k * 9, 1, 2, 0xD9F1F8);
        }
      case IncidentId.rainShare:
        _rainShare();
      case IncidentId.honeyMilk:
        _honeyMilk();
      case IncidentId.spoiler:
        if (_in(7.6, 9.6)) {
          Sprite.art('shock', const ['##', '##', '##', '##', '..', '##'],
              const {}).draw(c, _head(FrogId.book).dx - 1,
              _head(FrogId.book).dy - 17 - (s < 7.8 ? 0 : 2));
        }
      case IncidentId.hotSpring:
        _hotSpring();
      case IncidentId.petalVsSnow:
        _petalVsSnow();
      case IncidentId.duet:
        if (_in(3.4, 12)) {
          for (final (who, dx, p) in const [
            (FrogId.guitar, -18, 0.0), (FrogId.guitar, 16, .5),
            (FrogId.pond, -16, .25), (FrogId.pond, 14, .75),
          ]) {
            _rise('note', note, _head(who) + Offset(dx + 0.0, -4), p, 26);
          }
        }
      case IncidentId.mirror:
        _mirror();
      case IncidentId.leak:
        _leak();
      case IncidentId.bootOwner:
        _bootOwner();
      case IncidentId.wish:
        _wish();
      case IncidentId.hammockFull:
        if (_in(2.4, 4.4)) {
          final o = at(FrogId.yawn);
          prop('bigmouth', bigMouth).draw(c, o.dx - 4, o.dy - 13);
        }
        if (_in(8.6, 13)) {
          for (var i = 0; i < 2; i++) {
            final k = (s * .4 + i / 2) % 1;
            Sprite.art('tinyz', const ['wwww', '..w.', '.w..', 'wwww'],
                const {'w': 0x5E6FB0}).draw(
                c, _head(FrogId.yawn).dx + 13 + k * 7,
                _head(FrogId.yawn).dy - 6 - k * 16);
          }
        }
      case IncidentId.concert:
        _concert();
      case IncidentId.slideStuck:
        if (_in(5, 12)) {
          final o = at(FrogId.chubby);
          for (final (dx, p) in const [(-20, 0.0), (18, .5)]) {
            final k = (s * .9 + p) % 1;
            box(c, o.dx + dx, o.dy - 16 + k * 10, 1, 2, 0xD9F1F8);
          }
        }
      case IncidentId.giantBug:
        _giantBug();
      case IncidentId.fireplace:
        _fireplace();
      case IncidentId.shower:
        _shower();
      case IncidentId.lampRival:
        _lampRival();
      case IncidentId.dizzy:
        _dizzy();
    }
  }

  void _flyDuel() {
    if (!_in(1, 11)) return;
    final a = _head(FrogId.tree), b = _head(FrogId.pond);
    final away = smooth(9, 10.6, s);
    // 말하는 쪽으로 약 올리듯 왔다 갔다
    final k = .5 + .32 * math.sin(s * 1.5);
    final o = Offset.lerp(a, b, k)! +
        Offset(math.sin(s * 6) * 4 + away * 40,
            -16 + math.cos(s * 5) * 3 - away * 90);
    final up = (s * 14).floor().isEven;
    box(c, o.dx - 3, o.dy - (up ? 3 : 1), 2, 2, 0xFFFFFF);
    box(c, o.dx + 2, o.dy - (up ? 3 : 1), 2, 2, 0xFFFFFF);
    box(c, o.dx - 1, o.dy - 1, 3, 2, ink);
  }

  void _leafBlanket() {
    final from = _head(FrogId.lotus) - const Offset(0, 14);
    final to = at(FrogId.sleepy) - const Offset(0, 9);
    final leaf = Sprite.of('blanket', 36, 13, (d) {
      d.blob(18, 7, 16.5, 5.5, 0x7FBF62);
      d.blob(16, 5.5, 12, 3, 0x93D178);
      for (final x in const [8, 14, 21, 27]) {
        d.box(x, 4, 1, 6, 0x5C9E50);
      }
      d.outline(ink);
    }, ox: 18, oy: 4);
    final fly = _throw(from, to, 3.6, 1.1);
    if (fly != null) {
      leaf.draw(c, fly.dx, fly.dy);
    } else if (_in(4.7, 14)) {
      leaf.draw(c, to.dx, to.dy + (s % 2.6 < 1.3 ? 1 : 0));
    }
  }

  void _mudBall() {
    final to = _head(FrogId.moss);
    final o = _throw(_head(FrogId.mud), to, 3.4, .9, 26);
    if (o != null) {
      Sprite.of('mudball', 7, 7,
              (d) => d.blob(3.5, 3.5, 3, 3, 0x9A7354, 0x5E412F))
          .draw(c, o.dx - 3, o.dy - 3);
    }
    _burst(to, 4.3, const [0x9A7354, 0x7A543B]);
    if (_in(4.3, 13)) {
      Sprite.of('splat', 15, 7, (d) {
        d.blob(7, 3.5, 6, 2.6, 0x7A543B);
        d.blob(6, 3, 3.6, 1.4, 0x9A7354);
        d.box(2, 5, 1, 2, 0x7A543B);
        d.box(11, 5, 1, 2, 0x7A543B);
      }).draw(c, to.dx - 7, to.dy - 2);
    }
    // 진흙 자리에서 꽃이 차례로 핀다
    for (final (i, (dx, dy)) in const [(-9, 1), (1, -2), (8, 2)].indexed) {
      if (!_in(8.2 + i * .5, 13.6)) continue;
      Sprite.art('mudflower', const ['.f.', 'fyf', '.f.', '.m.'], propPaints)
          .draw(c, to.dx + dx, to.dy + dy - 5);
    }
  }

  void _yawnChain() {
    for (final (i, who) in const [
      FrogId.yawn, FrogId.chubby, FrogId.drop, FrogId.pebble,
    ].indexed) {
      final from = 2.2 + i * 2.6;
      if (!_in(from, from + 2)) continue;
      final o = at(who);
      prop('bigmouth', bigMouth).draw(c, o.dx - 4, o.dy - 13);
      box(c, o.dx - 12, o.dy - 14, 1, 2, 0xD9F1F8);
      box(c, o.dx + 11, o.dy - 14, 1, 2, 0xD9F1F8);
    }
  }

  void _rainShare() {
    final o = at(FrogId.drop);
    if (_in(3.4, 12)) {
      for (var i = 0; i < 9; i++) {
        final k = (s * 1.3 + hash(i)) % 1;
        box(c, o.dx - 16 + i * 4, o.dy - 48 + k * 44, 1, 3, 0x5FB2E0);
      }
    }
    for (final (i, dx) in const [-22, 17].indexed) {
      final from = 6.6 + i * 1.2;
      if (!_in(from, 13.6)) continue;
      final k = ((s - from) * 1.2) % 1;
      prop('droplet', droplet).draw(
          c, o.dx + dx, o.dy - 5 - math.sin(k * math.pi) * 5);
    }
  }

  void _honeyMilk() {
    final to = at(FrogId.strawberry) + const Offset(10, -9);
    final o = _throw(_head(FrogId.bee), to, 3.8, 1.2, 18);
    if (o != null) {
      Sprite.art('honey', const ['.##.', '#hy#', '#yy#', '#yy#', '.##.'],
          propPaints).draw(c, o.dx - 2, o.dy - 2);
    }
    _burst(to, 5, const [0xF7DD85, 0xFFF1B8]);
    if (_in(8.6, 12.4)) {
      for (var i = 0; i < 4; i++) {
        _rise('spark', spark,
            _head(FrogId.strawberry) + Offset(-16.0 + i * 10, -4), i * .25);
      }
    }
  }

  void _hotSpring() {
    final o = at(FrogId.snowman);
    if (!_in(3, 12.6)) return;
    final heat = smooth(3, 9, s);
    for (var i = 0; i < 6; i++) {
      final k = (s * .5 + i / 6) % 1;
      box(c, o.dx - 14 + i * 5 + (k * 5).floor() % 2, o.dy - 14 - k * 24, 2, 3,
          0xFFFFFF, (.85 - k * .8) * heat);
    }
    for (var i = 0; i < 3; i++) {
      final k = (s * .8 + i * .33) % 1;
      if (heat > i * .3) {
        box(c, o.dx - 13 + i * 12, o.dy - 12 + k * k * 13, 1, 2, 0x7FC4E8);
      }
    }
    // 발밑에 고이는 물
    paintPuddle(c, o + const Offset(0, 1), (heat * 17).round());
  }

  void _petalVsSnow() {
    final snow = _head(FrogId.snowman), flower = _head(FrogId.blossom);
    for (final from in const [3.0, 3.7, 4.4]) {
      final o = _throw(snow, flower, from, .8, 20);
      if (o != null) {
        Sprite.of('snowball', 7, 7,
                (d) => d.blob(3.5, 3.5, 3, 3, 0xFFFFFF, 0x9DB6CC))
            .draw(c, o.dx - 3, o.dy - 3);
      }
      _burst(flower, from + .8, const [0xFFFFFF, 0xDCEAF5]);
    }
    for (final from in const [5.8, 6.4, 7.0]) {
      for (var i = 0; i < 6; i++) {
        final o = _throw(flower, snow, from + i * .05, .9, 14 + i * 4);
        if (o != null) {
          box(c, o.dx + i * 2 - 5, o.dy + i % 3 * 3 - 3, 2, 2,
              i.isEven ? 0xF9A8C0 : 0xFFD9E3);
        }
      }
      _burst(snow, from + .9, const [0xF9A8C0, 0xFFD9E3]);
    }
    if (_in(8, 14)) {
      // 눈사람이 꽃투성이가 된다
      for (final (dx, dy) in const [(-11, 2), (-4, -6), (5, 3), (10, -3), (0, 9), (-8, 10)]) {
        box(c, snow.dx + dx, snow.dy + dy, 2, 2, 0xF9A8C0);
      }
    }
  }

  void _mirror() {
    final o = _head(FrogId.blush);
    if (_in(3, 13)) {
      final hot = smooth(3, 10, s);
      for (final dx in const [-14, 9]) {
        box(c, o.dx + dx, o.dy, 5, 3, 0xF25C68, .35 + hot * .5);
      }
    }
    if (_in(8.6, 13)) {
      for (var i = 0; i < 4; i++) {
        final k = (s * .9 + i / 4) % 1;
        box(c, o.dx - 11 + i * 7, o.dy - 8 - k * 14, 2, 3, 0xFFFFFF, .9 - k * .8);
      }
    }
    if (_in(3, 8)) {
      final g = _head(FrogId.glass);
      _rise('spark', spark, g + const Offset(-10, -2), 0);
      _rise('spark', spark, g + const Offset(9, 2), .5);
    }
  }

  void _leak() {
    final o = at(FrogId.firefly);
    if (_in(3.2, 6.4)) {
      // 머리 위까지 떠밀려 온 비구름
      final cloud = o - const Offset(0, 44);
      for (var i = 0; i < 8; i++) {
        final k = (s * 1.7 + hash(i + 4)) % 1;
        box(c, cloud.dx - 13 + i * 3.6, cloud.dy + 6 + k * 32, 1, 3, 0x5FB2E0);
      }
      Sprite.of('raincloud', 34, 15, (d) {
        d.blob(9, 9, 6, 4.5, 0xC9D6E2);
        d.blob(17, 7, 7, 5.5, 0xDDE7F0);
        d.blob(26, 9, 5.5, 4, 0xC9D6E2);
        d.outline(ink);
      }, ox: 17, oy: 8).draw(c, cloud.dx, cloud.dy);
    }
    if (_in(4.4, 9.4)) {
      // 꺼진 꼬리와 연기
      Sprite.of('deadtail', 9, 9,
              (d) => d.blob(4.5, 4.5, 3.6, 3.6, 0x8A8D7A, ink))
          .draw(c, o.dx + 10, o.dy - 10);
      for (var i = 0; i < 3; i++) {
        final k = (s * .7 + i / 3) % 1;
        box(c, o.dx + 15 + (k * 5).floor() % 2, o.dy - 11 - k * 18, 2, 2,
            0xE8ECEF, .85 - k * .8);
      }
    }
    if (_in(9.6, 13)) {
      _rise('spark', spark, o + const Offset(14, -10), 0);
      _rise('spark', spark, o + const Offset(17, -4), .5);
    }
  }

  void _bootOwner() {
    final from = at(FrogId.fishing) + const Offset(16, -14);
    final to = at(FrogId.grandpa) + const Offset(13, -7);
    final o = _throw(from, to, 4.4, 1.3, 30);
    if (o != null) {
      prop('boot', boot).draw(c, o.dx, o.dy);
    } else if (_in(5.7, 12.4)) {
      prop('boot', boot).draw(c, to.dx, to.dy);
      if (s > 9.6) prop('boot', boot).draw(c, to.dx - 34, to.dy);
      if (s > 10) prop('boot', boot).draw(c, to.dx + 7, to.dy + 2);
    }
  }

  void _wish() {
    if (!_in(2, 14.4)) return;
    final home = at(FrogId.galaxy);
    for (var i = 0; i < 9; i++) {
      final k = ((s - 2) * .55 + hash(i + 2)) % 1 * 1.6;
      if (k > 1) continue;
      final x = home.dx - 30 + hash(i + 12) * 120 - k * 60;
      final y = home.dy - 125 + hash(i + 22) * 45 + k * 46;
      for (var j = 0; j < 8; j++) {
        box(c, x + j * 2, y - j * 1.5, 2, 1, j == 0 ? 0xFFFFFF : 0xFFF1B8,
            (1 - j / 8) * (1 - k * .5));
      }
    }
    for (final (i, who) in const [
      FrogId.galaxy, FrogId.moon, FrogId.grandpa,
    ].indexed) {
      _rise('spark', spark, _head(who) + Offset(-12.0 + i * 3, -6), i * .3, 26);
      _rise('spark', spark, _head(who) + Offset(12.0 - i * 3, -4), i * .3 + .5, 26);
    }
  }

  void _concert() {
    final o = _head(FrogId.pond);
    if (_in(3, 13)) {
      _rise('note', note, o + const Offset(-20, 0), 0, 26);
      _rise('note', note, o + const Offset(18, -2), .5, 26);
      _rise('heart', heart, _head(FrogId.blush) + const Offset(-4, -10), .2);
    }
    if (_in(9.4, 13.4)) {
      const colors = [0xE0695A, 0xF7DD85, 0x7FBF62, 0x6E9BD1, 0xF9A8C0];
      for (var i = 0; i < 26; i++) {
        final k = ((s - 9.4) * .5 + hash(i)) % 1;
        box(c, o.dx - 34 + hash(i + 40) * 68 + math.sin(s * 4 + i) * 2,
            o.dy - 34 + k * 48, i.isEven ? 2 : 1, i.isEven ? 1 : 2, colors[i % 5]);
      }
    }
  }

  void _giantBug() {
    if (!_in(2.2, 12.6)) return;
    // 렌즈에 붙은 벌레가 하늘만 하게 보인다
    final o = at(FrogId.lotus) + const Offset(34, -58);
    final wiggle = (s * 6).floor().isEven ? 1 : 0;
    Sprite.of(('giantbug', wiggle), 40, 34, (d) {
      d.blob(20, 17, 18, 15, 0x2B3560, ink);
      for (final (x, y) in const [(7, 12), (31, 9), (28, 27), (11, 25), (20, 5)]) {
        d.set(x, y, 0xFFF1B8);
      }
      d.blob(12, 13.0 - wiggle, 6, 4, 0xEFFAFF);
      d.blob(28, 13.0 - wiggle, 6, 4, 0xEFFAFF);
      d.blob(20, 19, 7, 6, 0x5C5870, ink);
      d.box(16, 16, 3, 3, 0xFFFFFF);
      d.box(22, 16, 3, 3, 0xFFFFFF);
      d.set(17, 17, ink);
      d.set(23, 17, ink);
      for (final x in const [13, 26]) {
        d.box(x, 23 + wiggle, 2, 4, ink);
      }
    }, ox: 20, oy: 17).draw(c, o.dx, o.dy);
    for (var i = 0; i < 3; i++) {
      box(c, o.dx - 14 - i * 3, o.dy + 15 + i * 4, 3 - i, 3 - i, 0xFFFFFF, .9);
    }
  }

  void _fireplace() {
    final to = _head(FrogId.snowman) + const Offset(0, 4);
    final o = _throw(_head(FrogId.chubby), to, 6.2, 1.1, 24);
    if (o != null) {
      Sprite.of('potato', 10, 7, (d) {
        d.blob(5, 3.5, 4, 2.4, 0xB0587A);
        d.outline(ink);
        d.set(4, 2, 0xE59BB8);
      }).draw(c, o.dx - 5, o.dy - 3);
    }
    if (_in(7.3, 12)) {
      _rise('heart', heart, to + const Offset(-8, -14), 0);
      final k = (s * .9) % 1;
      box(c, to.dx + 12, to.dy - 8 + k * 11, 1, 2, 0x7FC4E8);
    }
  }

  void _shower() {
    final o = at(FrogId.mud);
    if (_in(3.4, 8)) {
      for (var i = 0; i < 12; i++) {
        final k = (s * 1.6 + hash(i)) % 1;
        box(c, o.dx - 16 + i * 3, o.dy - 34 + k * 34, 1, 3,
            i % 3 == 0 ? 0xB98F6A : 0xA9DDF0);
      }
    }
    if (_in(6, 13.6)) {
      // 무늬가 씻겨 나간 낯선 얼굴
      c.save();
      c.translate(o.dx - 15, o.dy - 19);
      bodySprite(FrogId.teacup).draw(c, 0, headH);
      headSprite(FrogId.teacup, s % 2 < 1 ? Eyes.wide : Eyes.dots).draw(c, 0, 0);
      c.restore();
      _rise('spark', spark, o + const Offset(-17, -14), 0);
      _rise('spark', spark, o + const Offset(16, -10), .5);
    }
  }

  void _lampRival() {
    if (!_in(2.6, 12.4)) return;
    final lamp = (s * 1.4).floor().isEven;
    final o = lamp
        ? at(FrogId.book) + const Offset(-18, -30)
        : at(FrogId.firefly) + const Offset(14, -6);
    for (final (r, a) in const [(20, .3), (12, .45)]) {
      Sprite.of(('flash', r), 41, 41,
              (d) => d.blob(20.5, 20.5, r + .4, r + .4, 0xFFF6B0),
              ox: 20, oy: 20)
          .draw(c, o.dx, o.dy, alpha: s > 10 ? a * .5 : a);
    }
  }

  void _dizzy() {
    final o = _head(FrogId.bee);
    if (!_in(5, 13)) return;
    for (var i = 0; i < 3; i++) {
      final a = s * 4.4 + i * math.pi * 2 / 3;
      prop('spark', spark)
          .draw(c, o.dx - 1 + math.cos(a) * 14, o.dy - 11 + math.sin(a) * 4);
    }
  }
}

void paintPuddle(Canvas c, Offset o, int r) {
  if (r < 3) return;
  Sprite.of(('puddle', r), r * 2 + 2, 9,
          (d) => d.blob(r + 1, 4.5, r + 0.0, 3.4, 0xA6DAEF, 0x7FC4E8),
          ox: r + 1, oy: 4)
      .draw(c, o.dx, o.dy, alpha: .8);
}
