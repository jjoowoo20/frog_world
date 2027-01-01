import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../game/decor.dart';
import '../game/economy.dart';
import '../game/frog_catalog.dart';
import '../game/incidents.dart';
import '../game/weather.dart';
import 'backdrop.dart';
import 'calm_art.dart';
import 'decor_art.dart';
import 'dots.dart';
import 'frog_actor.dart';
import 'incident_painter.dart';
import 'palette.dart';
import 'roaming.dart';
import 'scene.dart';
import 'scenery.dart';
import 'treasure_art.dart';

/// 매 프레임 바뀌는 값들. 화면이 채우고 화가가 읽는다.
class PondMoment {
  double t = 0;
  double approach = 0;
  Tally? tally;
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

  Weather weather = Weather.clear;

  /// 날벌레가 나타난 때와 가는 길. 화면 칸 기준이다.
  double? flyBorn;
  int flySeed = 0;
  static const flyTime = 15.0;

  Offset? flyAt(Scene s) {
    final born = flyBorn;
    if (born == null) return null;
    final k = (t - born) / flyTime;
    if (k < 0 || k > 1) return null;
    final x = -10 + k * (s.w + 20);
    return Offset(
        flySeed.isEven ? x : s.w - x,
        s.h * (.42 + hash(flySeed) * .22) +
            math.sin(t * 1.7) * s.h * .05 +
            math.sin(t * 5) * 3);
  }

  /// 번 물방울이나 잡은 날벌레를 띄우는 곳(화면 칸), 시각, 양.
  final List<(Offset, double, int)> gains = [];

  /// 머리 위에 물방울이 맺힌 개구리와 맺힌 때.
  final Map<FrogId, double> bubbles = {};
  static const bubbleTime = 30.0;

  /// 선물을 두고 간 개구리들. 꾸러미는 그 개구리 옆에 놓인다.
  List<FrogId> gifts = const [];

  Offset giftAt(FrogId from, Scene scene) =>
      scene.spotOf(from) + const Offset(19, 4);

  /// 고요함의 단계와, 그에 따라 서서히 짙어지는 0..1.
  int calm = 0;
  double hush = 0;

  /// 지나가는 손님과 온 때.
  (Passer, double)? passer;

  /// 물방울이 맺히는 곳(물방울의 아래 끝).
  Offset bubbleAt(FrogId id, Scene scene) =>
      standOf(id, scene) - Offset(0, id == FrogId.kid ? 14 : 27);

  /// 소품을 쓰고 있으면 그 위, 아니면 앉은 자리.
  Offset standOf(FrogId id, Scene scene) {
    final at = placeOf(id, scene);
    if (visits.containsKey(id) || !scene.hasMoved(id)) return at;
    final d = decorCatalog.firstWhere((d) => d.regular == id).id;
    return at + perchOn(d, t, stuck: incident?.onTop == true);
  }

  /// 먹이를 받은 개구리, 시각, 하트가 새로 찼는지.
  (FrogId, double, bool)? fed;

  /// 나들이 중인 개구리들과, 풍덩 튄 자리.
  final Map<FrogId, Outing> outings = {};
  final List<(Offset, double)> splashes = [];
  static const splashTime = .55;

  /// 놓을 곳을 고르는 중인 소품.
  ({DecorId id, Offset at, bool ok})? ghost;

  /// 벌어지고 있는 사건과 시작된 뒤 지난 시간.
  Incident? incident;
  double incidentAge = 0;

  /// 제자리를 떠나 놀러 온 개구리가 멈추는 곳.
  Map<FrogId, Offset> visits = const {};

  /// 사건이 벌어지는 페이지와, 손으로 내려놓아 이미 와 있는 개구리.
  int incidentPage = 0;
  FrogId? settled;

  /// 손에 들린 개구리와 그 발밑. 내려놓으면 만날 상대도.
  ({FrogId id, Offset at, FrogId? near})? held;

  /// 사건을 시작한다. 손으로 데려왔다면 [brought]를 [at]에 내려놓은 채로.
  void begin(Incident i, Scene scene, {int? page, FrogId? brought, Offset? at}) {
    final p = page ?? scene.pageOf(i.host);
    final spots = <FrogId, Offset>{};
    if (brought != null) spots[brought] = at!;
    if (!spots.containsKey(i.host) && scene.pageOf(i.host) != p) {
      spots[i.host] = scene.visitNear(at!, p, [...spots.values]);
    }
    final host = spots[i.host] ?? scene.spotOf(i.host);
    for (final id in i.cast.skip(1)) {
      if (i.onTop) {
        spots[id] = host - const Offset(0, 17);
      } else if (!spots.containsKey(id) && scene.pageOf(id) != p) {
        spots[id] = scene.visitNear(host, p, [...spots.values]);
      }
    }
    incident = i;
    incidentAge = 0;
    incidentPage = p;
    settled = brought;
    visits = spots;
  }

  void finish() {
    incident = null;
    settled = null;
    visits = const {};
  }

  /// 지금 서 있는 곳(발밑). 오가는 중이면 그 사이 어디쯤.
  Offset placeOf(FrogId id, Scene scene) {
    if (held case final h? when h.id == id) return h.at;
    final to = visits[id], i = incident;
    if (to == null || i == null) {
      final pose = outings[id]?.poseAt(t);
      return pose == null
          ? scene.spotOf(id)
          : pose.ground - Offset(0, pose.lift);
    }
    final k = math.min(
        id == settled ? 1.0 : smooth(0, Incident.enter, incidentAge),
        smooth(0, Incident.leave, i.length - incidentAge));
    // 같은 연못에 살면 제자리에서, 아니면 화면 밖에서 오간다.
    final left = to.dx - incidentPage * scene.w < scene.w / 2;
    final from = scene.pageOf(id) == incidentPage
        ? scene.spotOf(id)
        : Offset(
            left
                ? incidentPage * scene.w - 32.0
                : (incidentPage + 1) * scene.w + 32.0,
            to.dy + (i.onTop ? 20 : 0));
    final hop = i.onTop && id != i.host ? math.sin(k * math.pi) * 26 : 0.0;
    return Offset.lerp(from, to, k)! - Offset(0, hop);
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
    if (m.passer case (final p, final born)) {
      c.save();
      c.translate(camera, 0);
      paintPasser(c, p, s, t - born, under: true);
      c.restore();
    }
    _ripples(c, t);
    for (var p = first; p <= last; p++) {
      _floaters(c, t, p);
    }
    if (m.passer case (final p, final born)) {
      c.save();
      c.translate(camera, 0);
      paintPasser(c, p, s, t - born, under: false);
      c.restore();
    }
    for (final o in m.outings.values) {
      paintWake(c, o, t);
    }
    _crowd(c, t, camera);
    for (final (at, born) in m.splashes) {
      final k = (t - born) / PondMoment.splashTime;
      if (k >= 0 && k < 1) paintSplash(c, at, k);
    }
    for (final id in m.gifts) {
      paintParcel(c, m.giftAt(id, s), t + id.index);
    }
    for (final MapEntry(key: id, value: born) in m.bubbles.entries) {
      final age = t - born;
      // 사라지기 직전에는 깜빡인다.
      if (age > PondMoment.bubbleTime - 4 && (t * 5).floor().isEven) continue;
      paintBubble(c, m.bubbleAt(id, s), age, t);
    }
    _ghost(c, t);
    for (var p = first; p <= last; p++) {
      paintReeds(c, p * s.w + 2, s.h * .955, t);
      paintBush(c, s.bushOf(p), t,
          approach: m.approach,
          guest: m.guest,
          tally: m.tally,
          burst: p == m.arrivalPage ? m.arrivalAge : 1e9);
    }
    _flyer(c);
    _held(c, t);
    c.restore();
    paintWillow(c, s, t);
    if (tinted) c.restore();
    paintMist(c, s, t, m.hush);
    _motes(c, t, camera);
    _falling(c, t,
        s.pages[((camera + s.w / 2) / s.w).floor().clamp(0, pages - 1)].zone);
    _weather(c, t);
    if (m.flyAt(s) case final at?) paintSnackFly(c, at, t);
    for (final (at, then, n) in m.gains) {
      if (t - then < .9) paintGain(c, at, (t - then) / .9, n);
    }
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
      for (final id in scene.pages[page].frogs) scene.seatOf(id),
      ...scene.decor.values,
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

  /// 자리와 소품과 개구리를 멀리 있는 것부터 그린다.
  void _crowd(Canvas c, double t, double camera) {
    final m = moment, s = scene;
    bool seen(Offset at) => at.dx > camera - 50 && at.dx < camera + s.w + 50;
    final layers = <(double, VoidCallback)>[];
    final top = m.incident?.onTop == true;
    final hidden = m.ghost?.id;

    DecorId? decorUsedBy(FrogId id) {
      if (!s.hasMoved(id)) return null;
      return decorCatalog.firstWhere((d) => d.regular == id).id;
    }

    for (final MapEntry(key: id, value: at) in s.decor.entries) {
      if (!seen(at) || id == hidden) continue;
      layers
        ..add((
          at.dy - 1,
          () => paintDecorBack(c, id, at.dx, at.dy, t, night: palette.night),
        ))
        ..add((at.dy + 1, () => paintDecorFront(c, id, at.dx, at.dy, t)));
    }
    for (final id in FrogId.values) {
      final visiting = m.visits.containsKey(id);
      final decor = decorUsedBy(id);
      final seat = s.seatOf(id);
      final since =
          m.arriving == id ? m.arrivalAge - PondMoment.flight : 1e9;
      final sink = since > 0 && since < .3 ? 1 : 0;
      final still = const {Seat.stone, Seat.throne, Seat.ice}
          .contains(specOf(id).seat);
      final bob = !still && !top && math.sin(t * .8 + id.index * 2) > .8 ? 1 : 0;
      final held = m.held?.id == id;
      final pose =
          visiting || held || since < 0 ? null : m.outings[id]?.poseAt(t);
      final away = visiting || held || decor != null || pose != null;
      if (seen(seat)) {
        layers.add((
          seat.dy - 1,
          () => paintSeat(
              c, id, seat.dx, seat.dy + (away ? 0 : sink + bob)),
        ));
      }
      if (!m.residents.contains(id) || since < 0) continue;
      if (held || decor != null && decor == hidden) continue;
      var at = m.placeOf(id, s);
      if (!seen(at) && !visiting) continue;
      if (pose != null && pose.kind != Roam.sit) {
        // 뛰거나 헤엄치는 중
        final o = m.outings[id]!;
        layers.add((
          pose.ground.dy + (pose.kind == Roam.leap ? 2 : 0),
          () {
            c.save();
            c.translate(at.dx.roundToDouble(), at.dy.roundToDouble());
            if (pose.kind == Roam.leap) {
              paintFlyingFrog(c, id);
            } else {
              final dx = pose.ground.dx - o.poseAt(t - .2).ground.dx;
              paintSwimmingFrog(c, id, t + id.index,
                  look: dx < -.8 ? -1 : dx > .8 ? 1 : 0,
                  croak: t - (m.tappedAt[id] ?? -1e9) < .9,
                  resting: pose.kind == Roam.float);
            }
            c.restore();
            if (m.fed case (final who, final then, final grew)
                when who == id && t - then < 1.8) {
              paintHearts(c, at, (t - then) / 1.8, grew);
            }
          },
        ));
        continue;
      }
      final rider = top && visiting && id != m.incident!.host;
      final depth = at.dy + (rider ? 18 : 0);
      if (decor != null && !visiting) {
        at += perchOn(decor, t, stuck: top);
      } else if (pose == null) {
        at += Offset(0, sink + bob + 0.0);
      }
      layers.add((
        depth,
        () {
          if (visiting && !rider && !isSoaking(id)) {
            paintPad(c, at.dx, at.dy - 2, 21, 7);
          }
          c.save();
          c.translate(at.dx.roundToDouble(), at.dy.roundToDouble());
          final quiet = top && id == m.incident!.host;
          paintFrog(c, id, t + id.index * 3.1,
              tapped: quiet && id == FrogId.pebble
                  ? 1e9
                  : t - (m.tappedAt[id] ?? -1e9),
              night: palette.night,
              playingStone: quiet,
              still: decor != null,
              drowsy: m.calm >= 2 && m.incident == null);
          c.restore();
          if (m.fed case (final who, final then, final grew)
              when who == id && t - then < 1.8) {
            paintHearts(c, at, (t - then) / 1.8, grew);
          }
        },
      ));
    }
    // 같은 높이면 넣은 차례를 지킨다.
    final order = [for (var i = 0; i < layers.length; i++) i]
      ..sort((a, b) {
        final d = layers[a].$1.compareTo(layers[b].$1);
        return d != 0 ? d : a - b;
      });
    for (final i in order) {
      layers[i].$2();
    }
    if (m.incident case final i? when i.isStory) {
      paintIncident(c, i.id, m.incidentAge, (id) {
        final decor = m.visits.containsKey(id) ? null : decorUsedBy(id);
        final at = m.placeOf(id, s);
        return decor == null ? at : at + perchOn(decor, t, stuck: top);
      });
    }
  }

  /// 손에 들려 대롱거리는 개구리와, 내려놓으면 만날 상대의 표시.
  void _held(Canvas c, double t) {
    final h = moment.held;
    if (h == null) return;
    void dots(Offset o, double rx, double ry, int color) {
      for (var i = 0; i < 20; i++) {
        if ((i + (t * 5).floor()) % 3 == 0) continue;
        final a = i * math.pi / 10;
        box(c, o.dx + math.cos(a) * rx, o.dy + math.sin(a) * ry, 2, 1, color);
      }
    }

    if (h.near case final id?) {
      dots(moment.placeOf(id, scene) - const Offset(1, 2), 24, 9, 0xFFF1B8);
    } else {
      dots(h.at + const Offset(-1, 6), 15, 5, 0xFFFFFF);
    }
    final sway = (math.sin(t * 9) * 1.4).round();
    c.save();
    c.translate(h.at.dx.roundToDouble() + sway, h.at.dy.roundToDouble());
    paintFlyingFrog(c, h.id);
    c.restore();
  }

  void _ghost(Canvas c, double t) {
    final g = moment.ghost;
    if (g == null) return;
    final color = g.ok ? 0xFFFFFF : 0xE0695A;
    final x = g.at.dx, y = g.at.dy;
    // 발밑의 점선
    for (var i = 0; i < 24; i++) {
      if ((i + (t * 4).floor()) % 3 == 0) continue;
      final a = i * math.pi / 12;
      box(c, x + math.cos(a) * 34, y + 2 + math.sin(a) * 11, 2, 2, color);
    }
    c.saveLayer(Rect.fromLTWH(x - 45, y - 60, 90, 90),
        Paint()..color = Color.fromRGBO(0, 0, 0, g.ok ? .9 : .5));
    paintDecorBack(c, g.id, x, y, t, night: palette.night);
    paintDecorFront(c, g.id, x, y, t);
    c.restore();
  }

  void _weather(Canvas c, double t) {
    final w = scene.w, h = scene.h;
    switch (moment.weather) {
      case Weather.clear:
        break;
      case Weather.rain:
        box(c, 0, 0, w, h, 0x31466A, .13);
        for (var i = 0; i < w * .55; i++) {
          final k = (t * (1.1 + hash(i) * .5) + hash(i + 200)) % 1;
          final x = (hash(i + 300) * (w + 40) - k * 26) % w;
          box(c, x, k * h, 1, 5, 0xDCEFFA, .55);
        }
        for (var i = 0; i < w * .16; i++) {
          // 물에 떨어진 자리
          final beat = (t * 1.3 + hash(i + 400) * 9);
          final n = beat.floor(), k = beat - n;
          if (k > .45) continue;
          final x = hash(i * 31 + n * 7) * w;
          final y = lerp(scene.shore + 6, h * .9, hash(i * 17 + n * 13));
          final r = 1 + (k * 8).floor();
          box(c, x - r - 1, y, 2, 1, 0xF2FFFB, .8);
          box(c, x + r, y, 2, 1, 0xF2FFFB, .8);
          if (k < .15) box(c, x, y - 2, 1, 2, 0xF2FFFB, .8);
        }
      case Weather.snow:
        for (var i = 0; i < w * .45; i++) {
          final k = (t * (.07 + hash(i) * .06) + hash(i + 200)) % 1;
          final x = (hash(i + 300) * w + math.sin(t * .7 + i) * 5 - k * 14) % w;
          final big = i % 4 == 0 ? 2 : 1;
          box(c, x, k * h * .97, big, big, 0xFFFFFF, .9);
        }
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
      if (palette.night > .5 || moment.calm >= 2) {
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
