import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../game/frog_catalog.dart';
import 'backdrop.dart';
import 'dots.dart';
import 'frog_actor.dart';
import 'palette.dart';
import 'scene.dart';
import 'scenery.dart';

/// 매 프레임 바뀌는 값들. 화면이 채우고 화가가 읽는다.
class PondMoment {
  double t = 0;
  double approach = 0;
  Duration? remaining;
  FrogId? guest;
  FrogId? arriving;

  /// 튀어나온 뒤 지난 시간과, 튀어나온 풀숲의 페이지.
  double arrivalAge = 1e9;
  int arrivalPage = 0;
  List<FrogId> residents = const [];
  final Map<FrogId, double> tappedAt = {};

  /// 물결이 생긴 칸과 시각.
  final List<(Offset, double)> ripples = [];

  /// 화면 왼쪽 끝이 연못의 몇 번째 칸인지.
  double camera = 0;

  static const flight = 1.2;
  static const crouch = .2;
}

/// 시간대별로 구워 둔 풍경. 페이지는 처음 보일 때 굽는다.
class PondBackdrop {
  PondBackdrop(this.scene, this.palette);

  final Scene scene;
  final PondPalette palette;
  late final ui.Image sky = bakeSky(scene, palette);
  final Map<int, ui.Image> _land = {};

  ui.Image land(int page) =>
      _land.putIfAbsent(page, () => bakeLand(scene, palette, page));

  void dispose() {
    sky.dispose();
    for (final image in _land.values) {
      image.dispose();
    }
  }
}

class PondPainter extends CustomPainter {
  PondPainter({
    required this.moment,
    required this.backdrop,
    required this.ratio,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final PondMoment moment;
  final PondBackdrop backdrop;
  final double ratio;

  Scene get scene => backdrop.scene;
  PondPalette get palette => backdrop.palette;

  static final _plain = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  void _image(Canvas c, ui.Image image, double x) {
    final src =
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    c.drawImageRect(image, src, src.shift(Offset(x, 0)), _plain);
  }

  @override
  void paint(Canvas c, Size size) {
    final s = scene, t = moment.t, m = moment;
    final view = Rect.fromLTWH(0, 0, s.w.toDouble(), s.h.toDouble());
    // 밀 때도 화면 픽셀 단위로만 움직여 도트가 떨리지 않게 한다.
    final camera =
        (m.camera * s.cell * ratio).roundToDouble() / ratio / s.cell;
    final pages = s.openPages(m.residents.length);
    final first = (camera / s.w).floor().clamp(0, pages - 1);
    final last = ((camera + s.w - .01) / s.w).floor().clamp(0, pages - 1);

    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(s.cell);
    _image(c, backdrop.sky, 0);
    paintClouds(
        c,
        s,
        t,
        blend(rgbOf(palette.skyLow), 0xFFFFFF, .55 * (1 - palette.night)),
        lerp(.92, .28, palette.night));
    for (var p = first; p <= last; p++) {
      _image(c, backdrop.land(p), p * s.w - camera);
    }
    _glints(c, t, camera);

    // 시간대의 빛을 한꺼번에 입힌다.
    final tinted = palette.tint != const Color(0xFFFFFFFF);
    if (tinted) {
      c.saveLayer(
          view,
          Paint()
            ..colorFilter = ColorFilter.mode(palette.tint, BlendMode.modulate));
    }
    c.save();
    c.translate(-camera, 0);
    for (var p = first; p <= last; p++) {
      c.save();
      c.translate(p * s.w + 0.0, 0);
      paintKoi(c, s, t + p * 37);
      c.restore();
    }
    _ripples(c, t);
    for (var p = first; p <= last; p++) {
      _floaters(c, t, p);
    }
    _frogs(c, t, camera, pages);
    for (var p = first; p <= last; p++) {
      paintReeds(c, p * s.w + 2, s.h * .955, t);
      paintBush(c, s.bushOf(p), t,
          approach: m.approach,
          guest: m.guest,
          remaining: m.remaining,
          burst: p == m.arrivalPage ? m.arrivalAge : 1e9);
    }
    _flyer(c);
    c.restore();
    paintWillow(c, s, t);
    if (tinted) c.restore();
    _motes(c, t, camera);
    c.restore();
  }

  void _glints(Canvas c, double t, double camera) {
    final glint = rgbOf(palette.glint);
    // 해와 달이 물에 남긴 빛
    final ox = scene.w * .72;
    for (var i = 0; i < 17; i++) {
      final n = 3 + (hash(i + 70) * (4 + i * .7)).round();
      final sway = math.sin(t * .9 + i * 1.7) > .5 ? 1 : 0;
      box(c, ox - n / 2 + (hash(i + 90) - .5) * i * .8 + sway,
          scene.shore + 6 + i * 4, n, 1, glint, .5 - i * .018);
    }
    for (var i = 0; i < scene.w * .28; i++) {
      final k = hash(i + 7000);
      final beat = (t * .7 + hash(i + 7100) * 5) % 5;
      if (beat > 1.4) continue;
      final y = lerp(scene.shore + 6, scene.h * .9, k);
      final x = (hash(i + 7200) * scene.w - camera) % scene.w;
      final n = 2 + (k * 6).floor() + (beat > .4 && beat < 1 ? 2 : 0);
      box(c, x - n / 2, y, n, 1, glint, .55);
    }
  }

  void _ripples(Canvas c, double t) {
    for (final (at, born) in moment.ripples) {
      for (var i = 0; i < 2; i++) {
        final k = (t - born - i * .3) / 1.3;
        if (k <= 0 || k >= 1) continue;
        paintRing(c, at.dx, at.dy, 3 + (k * 18).floor(), k > .7 ? .4 : .85);
      }
    }
  }

  /// 앉을 자리를 가리지 않는 곳에만 떠 있는 장식 연잎.
  void _floaters(Canvas c, double t, int page) {
    const pads = [
      (.22, .4, 6), (.62, .395, 5), (.73, .41, 7), (.93, .432, 6),
      (.05, .44, 6), (.52, .462, 7), (.97, .635, 9), (.04, .59, 9),
      (.08, .7, 7), (.66, .83, 8), (.97, .8, 7), (.5, .72, 7), (.3, .872, 6),
    ];
    final seats = [
      for (final id in FrogId.values)
        if (scene.pageOf(id) == page) scene.spotOf(id),
    ];
    final wide = scene.w / scene.groups;
    for (var g = 0; g < scene.groups; g++) {
      for (var i = 0; i < pads.length; i++) {
        final (u, v, r) = pads[i];
        final x = (page * scene.w + (g + u) * wide).round();
        final y = (scene.h * v).round();
        if (seats.any((s) =>
            (s.dx - x).abs() < 26 + r && (s.dy - 4 - y).abs() < 11 + r * .4)) {
          continue;
        }
        final seed = i + (page * scene.groups + g) * 5;
        final bob = math.sin(t * .8 + seed * 1.7) > .75 ? 1 : 0;
        paintPad(c, x, y + bob, r, math.max(2, (r * .4).round()));
        if (hash(seed + 3) > .6) paintBloom(c, x, y + bob + 1);
      }
    }
  }

  void _frogs(Canvas c, double t, double camera, int pages) {
    final near = [
      for (final id in FrogId.values)
        if (scene.pageOf(id) < pages &&
            scene.spotOf(id).dx > camera - 45 &&
            scene.spotOf(id).dx < camera + scene.w + 45)
          id,
    ]..sort((a, b) => scene.spotOf(a).dy.compareTo(scene.spotOf(b).dy));
    for (final id in near) {
      final at = scene.spotOf(id);
      final here = moment.residents.contains(id);
      final since = moment.arriving == id
          ? moment.arrivalAge - PondMoment.flight
          : 1e9;
      final sink = since > 0 && since < .3 ? 1 : 0;
      final still = const {Seat.stone, Seat.throne, Seat.ice}
          .contains(specOf(id).seat);
      final bob = !still && math.sin(t * .8 + id.index * 2) > .8 ? 1 : 0;
      paintSeat(c, id, at.dx, at.dy + sink + bob);
      if (!here || since < 0) continue;
      c.save();
      c.translate(at.dx, at.dy + sink + bob);
      paintFrog(c, id, t + id.index * 3.1,
          tapped: t - (moment.tappedAt[id] ?? -1e9), night: palette.night);
      c.restore();
    }
  }

  void _flyer(Canvas c) {
    final id = moment.arriving;
    final age = moment.arrivalAge - PondMoment.crouch;
    if (id == null || age < 0 || moment.arrivalAge >= PondMoment.flight) return;
    final k = age / (PondMoment.flight - PondMoment.crouch);
    final from = scene.bushOf(moment.arrivalPage) - const Offset(0, bushH - 6);
    final to = scene.spotOf(id);
    final at = Offset.lerp(from, to, k)! -
        Offset(0, math.sin(k * math.pi) * (34 + (from.dy - to.dy) * .28));
    c.save();
    c.translate(at.dx.roundToDouble(), at.dy.roundToDouble());
    paintFlyingFrog(c, id);
    c.restore();
  }

  /// 낮에는 꽃가루, 밤에는 반딧불.
  void _motes(Canvas c, double t, double camera) {
    final n = (scene.w * .1).round() + 5;
    for (var i = 0; i < n; i++) {
      final x = (hash(i + 900) * scene.w +
              math.sin(t * (.2 + hash(i) * .2) + i * 3) * 12 -
              camera) %
          scene.w;
      final y = scene.h * (.36 + hash(i + 950) * .56) +
          math.sin(t * .37 + i * 5) * 9;
      final beat = .5 + .5 * math.sin(t * 1.1 + i * 1.9);
      if (palette.night > .5) {
        if (beat < .3) continue;
        box(c, x - 2, y - 1, 5, 3, 0xDFFF7E, beat * .22);
        box(c, x - 1, y - 2, 3, 5, 0xDFFF7E, beat * .22);
        box(c, x, y, 1, 1, 0xFFFFD0);
      } else if (beat > .35) {
        box(c, x, y, 1, 1, 0xFFFDE4, .8);
      }
    }
  }

  @override
  bool shouldRepaint(PondPainter old) =>
      old.backdrop != backdrop || old.ratio != ratio;
}
