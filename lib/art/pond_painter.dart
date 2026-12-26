import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../game/frog_catalog.dart';
import '../game/incidents.dart';
import 'backdrop.dart';
import 'dots.dart';
import 'frog_actor.dart';
import 'incident_painter.dart';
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

  /// 벌어지고 있는 사건과 시작된 뒤 지난 시간.
  Incident? incident;
  double incidentAge = 0;

  /// 제자리를 떠나 놀러 온 개구리가 멈추는 곳.
  Map<FrogId, Offset> visits = const {};

  void begin(Incident i, Scene scene) {
    final page = scene.pageOf(i.host);
    final spots = <FrogId, Offset>{};
    for (final id in i.cast.skip(1)) {
      if (i.onTop) {
        spots[id] = scene.spotOf(i.host) - const Offset(0, 17);
      } else if (scene.pageOf(id) != page) {
        spots[id] = scene.visitSpot(i.host, [...spots.values]);
      }
    }
    incident = i;
    incidentAge = 0;
    visits = spots;
  }

  void finish() {
    incident = null;
    visits = const {};
  }

  /// 지금 서 있는 곳(발밑). 오가는 중이면 그 사이 어디쯤.
  Offset placeOf(FrogId id, Scene scene) {
    final to = visits[id], i = incident;
    if (to == null || i == null) return scene.spotOf(id);
    final k = math.min(smooth(0, Incident.enter, incidentAge),
        smooth(0, Incident.leave, i.length - incidentAge));
    final page = scene.pageOf(i.host);
    if (i.onTop) {
      // 같은 연못이면 제자리에서, 아니면 가장자리에서 폴짝.
      final from = scene.pageOf(id) == page
          ? scene.spotOf(id)
          : Offset(page * scene.w - 24, to.dy + 20);
      return Offset.lerp(from, to, k)! -
          Offset(0, math.sin(k * math.pi) * 26);
    }
    final left = to.dx - page * scene.w < scene.w / 2;
    final edge = Offset(
        left ? page * scene.w - 32.0 : (page + 1) * scene.w + 32.0, to.dy);
    return Offset.lerp(edge, to, k)!;
  }

  /// 열린 존까지의 페이지 수.
  int openPages = 1;

  static const flight = 1.2;
  static const crouch = .2;
}

/// 시간대별로 구워 둔 풍경. 페이지는 처음 보일 때 굽는다.
class PondBackdrop {
  PondBackdrop(this.scene, this.palette);

  final Scene scene;
  final PondPalette palette;
  late final ui.Image sky = bakeSky(scene, palette);
  final Map<(int, bool), ui.Image> _land = {};

  ui.Image land(int page, int open) => _land.putIfAbsent(
      (page, page + 1 < open), () => bakeLand(scene, palette, page, open));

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
    final pages = m.openPages;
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
      _image(c, backdrop.land(p, pages), p * s.w - camera);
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
    _frogs(c, t, camera);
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
    _falling(c, t, s.pages[((camera + s.w / 2) / s.w).floor().clamp(0, pages - 1)].zone);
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
      for (final id in scene.pages[page].frogs) scene.spotOf(id),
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

  void _frogs(Canvas c, double t, double camera) {
    final m = moment;
    bool seen(Offset at) =>
        at.dx > camera - 45 && at.dx < camera + scene.w + 45;
    // 빈자리가 먼저, 그다음 앉은 개구리와 놀러 온 개구리를 멀리서부터.
    final near = [
      for (final id in FrogId.values)
        if (seen(scene.spotOf(id)) || m.visits.containsKey(id)) id,
    ]..sort((a, b) {
        double depth(FrogId id) =>
            m.placeOf(id, scene).dy +
            (m.incident?.onTop == true && m.visits.containsKey(id) ? 18 : 0);
        return depth(a).compareTo(depth(b));
      });
    for (final id in near) {
      if (m.visits.containsKey(id) && seen(scene.spotOf(id))) {
        final home = scene.spotOf(id);
        paintSeat(c, id, home.dx, home.dy);
      }
    }
    for (final id in near) {
      final at = m.placeOf(id, scene);
      final visiting = m.visits.containsKey(id);
      final here = m.residents.contains(id);
      final since =
          m.arriving == id ? m.arrivalAge - PondMoment.flight : 1e9;
      final sink = since > 0 && since < .3 ? 1 : 0;
      final still = const {Seat.stone, Seat.throne, Seat.ice}
          .contains(specOf(id).seat);
      final bob = m.incident?.onTop != true &&
              (visiting || !still) &&
              math.sin(t * .8 + id.index * 2) > .8
          ? 1
          : 0;
      if (!visiting) {
        paintSeat(c, id, at.dx, at.dy + sink + bob);
      } else if (!m.incident!.onTop && !isSoaking(id)) {
        paintPad(c, at.dx, at.dy - 2 + bob, 21, 7);
      }
      if (!here || since < 0) continue;
      c.save();
      c.translate(at.dx.roundToDouble(), at.dy.roundToDouble() + sink + bob);
      paintFrog(c, id, t + id.index * 3.1,
          tapped: m.incident?.onTop == true && id == m.incident!.host
              ? 1e9
              : t - (m.tappedAt[id] ?? -1e9),
          night: palette.night,
          playingStone: m.incident?.onTop == true && id == m.incident!.host);
      c.restore();
    }
    if (m.incident case final i?) {
      paintIncident(c, i.id, m.incidentAge, (id) => m.placeOf(id, scene));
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

  /// 존마다 흩날리는 것: 단풍, 꽃잎, 별가루.
  void _falling(Canvas c, double t, Rarity zone) {
    final colors = switch (zone) {
      Rarity.common => null,
      Rarity.rare => const [0xE8743C, 0xF7B154],
      Rarity.epic => const [0xFFC4D6, 0xFFE6EE],
      Rarity.legend => const [0xFFF6C9, 0xD8CCFF],
    };
    if (colors == null) return;
    for (var i = 0; i < scene.w * .11; i++) {
      final k = (t * (.045 + hash(i + 60) * .03) + hash(i + 61)) % 1;
      final up = zone == Rarity.legend;
      final y = scene.h * (up ? .92 - k * .75 : k * .95);
      final x = (hash(i + 62) * scene.w +
              math.sin(t * .8 + i * 2) * 5 -
              (up ? 0 : k * 40)) %
          scene.w;
      final color = colors[i % 2];
      if (up) {
        if ((t * 1.5 + i).floor() % 3 == 0) continue;
        box(c, x, y, 1, 1, color, 1 - k * .7);
      } else {
        final flat = (t * 2.5 + i).floor().isEven;
        box(c, x, y, flat ? 2 : 1, flat ? 1 : 2, blend(color, 0x3A4470, palette.night * .45));
      }
    }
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
