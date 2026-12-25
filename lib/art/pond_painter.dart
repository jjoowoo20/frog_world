import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../game/frog_catalog.dart';
import 'frog_actor.dart';
import 'palette.dart';
import 'plants.dart';
import 'scene.dart';
import 'sprite.dart';

/// 매 프레임 바뀌는 값들. 화면이 채우고 화가가 읽는다.
class PondMoment {
  double t = 0;
  double approach = 0;
  FrogId? guest;
  FrogId? arriving;

  /// 튀어나온 뒤 지난 시간.
  double arrivalAge = 1e9;
  List<FrogId> residents = const [];
  final Map<FrogId, double> tappedAt = {};
  final List<(Offset, double)> ripples = [];

  static const flight = 1.25;
  static const crouch = .22;
}

class PondPainter extends CustomPainter {
  PondPainter({
    required this.moment,
    required this.backdrop,
    required this.palette,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final PondMoment moment;
  final ui.Image backdrop;
  final PondPalette palette;

  @override
  void paint(Canvas c, Size size) {
    final scene = Scene(size);
    final t = moment.t;
    c.drawImageRect(
      backdrop,
      Rect.fromLTWH(
        0,
        0,
        backdrop.width.toDouble(),
        backdrop.height.toDouble(),
      ),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
    c.save();
    c.clipRect(Offset.zero & size);
    scene.enter(c);
    _clouds(c, scene, t);
    _shimmer(c, scene, t);

    final bounds = Rect.fromLTRB(-scene.halfW, 0, scene.halfW, 1000);
    // 시간대의 빛을 한꺼번에 입힌다.
    final tinted = palette.tint != const Color(0xFFFFFFFF);
    if (tinted) {
      c.saveLayer(
        bounds,
        Paint()
          ..colorFilter = ColorFilter.mode(palette.tint, BlendMode.modulate),
      );
    }
    _koi(c, scene, t);
    _ripples(c, t);
    _floaters(c, scene, t);
    _frogs(c, scene, t);
    paintReeds(c, Offset(-scene.halfW + 16, 938), 1.05, 9, 3100, t);
    paintBush(
      c,
      scene.bush,
      t,
      approach: moment.approach,
      guest: moment.guest,
      burst: moment.arrivalAge,
    );
    _flyer(c, scene);
    paintWillow(c, scene, t);
    if (tinted) c.restore();

    _motes(c, scene, t);
    // 가장자리를 살짝 눌러 시선을 연못에 모은다.
    c.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(0, 470),
          math.max(700, scene.halfW * 1.25),
          [const Color(0x00102A38), const Color(0x38102A38)],
          [.7, 1],
        ),
    );
    c.restore();
  }

  void _clouds(Canvas c, Scene s, double t) {
    final span = s.halfW * 2 + 320;
    final n = (s.halfW / 110).ceil() + 1;
    for (var i = 0; i < n; i++) {
      final x =
          (hash(i + 40) * span + i * span / n + t * (1.3 + hash(i) * 1.2)) %
              span -
          span / 2;
      final y = 62 + hash(i + 20) * 105;
      final k = .55 + hash(i + 60) * .5;
      final color = mix(
        palette.skyLow,
        const Color(0xFFFFFFFF),
        .65 * (1 - palette.night),
      );
      c.save();
      c.translate(x, y);
      Sprite.of(('cloud', i), const Rect.fromLTRB(-150, -70, 150, 45), (c) {
        for (var j = 0; j < 9; j++) {
          final u = j / 8 * 2 - 1;
          final r = (15 + 22 * (1 - u * u) * (.65 + hash(i * 9 + j) * .5)) * k;
          paintGlow(
            c,
            Offset(u * 62 * k, -r * .48),
            r * 1.5,
            r * .85,
            const Color(0xFFFFFFFF),
            alpha: .7,
            core: .3,
          );
        }
      }).draw(
        c,
        alpha: lerp(1, .26, palette.night),
        filter: ColorFilter.mode(color, BlendMode.modulate),
      );
      c.restore();
    }
  }

  void _shimmer(Canvas c, Scene s, double t) {
    final p = Paint();
    for (var i = 0; i < (s.halfW * .3).round(); i++) {
      final k = math.pow(hash(i + 7000), .9).toDouble();
      final y = lerp(364, 905, k);
      final life = .5 + .5 * math.sin(t * (.5 + hash(i + 7100) * .7) + i * 2.4);
      if (life < .35) continue;
      final x = (hash(i + 7200) * 2 - 1) * s.halfW + math.sin(t * .3 + i) * 7;
      p.color = palette.glint.withValues(alpha: (life - .35) * .5);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(x, y),
          width: lerp(8, 34, k) * life,
          height: lerp(1, 2.6, k),
        ),
        p,
      );
    }
  }

  void _koi(Canvas c, Scene s, double t) {
    const looks = [
      (Color(0xFFFF8B4A), Color(0xFFFFF4E6)),
      (Color(0xFFFFF1E2), Color(0xFFE85D45)),
      (Color(0xFFF7C04A), Color(0xFFFFF0C2)),
    ];
    for (var i = 0; i < 3; i++) {
      Offset at(double t) {
        final a = t * (.085 + i * .013) + i * 2.3;
        return Offset(
          math.sin(a) * s.halfW * .72,
          655 + math.sin(a * 2 + i) * 95 + i * 42,
        );
      }

      final o = at(t);
      final v = at(t + .1) - o;
      final k = Scene.depth(o.dy);
      final (body, patch) = looks[i];
      c.save();
      c.translate(o.dx, o.dy);
      c.scale(k, k * .66);
      c.rotate(math.atan2(v.dy / .66, v.dx));
      final wag = math.sin(t * 4.2 + i) * 5;
      final fish = Path()
        ..moveTo(27, 0)
        ..cubicTo(19, -12, -6, -10, -25, wag * .4)
        ..lineTo(-41, -8 + wag)
        ..quadraticBezierTo(-35, wag, -41, 9 + wag)
        ..lineTo(-25, wag * .4)
        ..cubicTo(-6, 10, 19, 12, 27, 0)
        ..close();
      c.save();
      c.translate(4, 16);
      c.drawPath(fish, Paint()..color = const Color(0x33062A38));
      c.restore();
      for (final d in [-1.0, 1.0]) {
        c.drawOval(
          Rect.fromCenter(center: Offset(7, d * 11), width: 13, height: 7),
          Paint()..color = body.withValues(alpha: .35),
        );
      }
      c.drawPath(fish, Paint()..color = body.withValues(alpha: .62));
      c.save();
      c.clipPath(fish);
      c.drawCircle(
        const Offset(9, -3),
        7,
        Paint()..color = patch.withValues(alpha: .6),
      );
      c.drawCircle(
        const Offset(-11, 3),
        6,
        Paint()..color = patch.withValues(alpha: .6),
      );
      c.restore();
      c.restore();
    }
  }

  void _ripples(Canvas c, double t) {
    for (final (at, born) in moment.ripples) {
      for (var i = 0; i < 3; i++) {
        final k = (t - born - i * .22) / 1.7;
        if (k <= 0 || k >= 1) continue;
        final r = 12 + k * 82 * Scene.depth(at.dy);
        c.drawOval(
          Rect.fromCenter(center: at, width: r * 2, height: r * .86),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6 * (1 - k) + .4
            ..color = Color.fromRGBO(255, 255, 255, .6 * (1 - k)),
        );
      }
    }
  }

  /// 앉은 개구리들을 가리지 않는 자리에만 떠 있는 장식 연잎.
  void _floaters(Canvas c, Scene s, double t) {
    const pads = [
      (-.55, 408.0, 21.0),
      (-.4, 416.0, 15.0),
      (.22, 402.0, 17.0),
      (.38, 412.0, 23.0),
      (.82, 428.0, 20.0),
      (-.93, 446.0, 22.0),
      (.02, 466.0, 24.0),
      (.92, 640.0, 34.0),
      (.62, 655.0, 24.0),
      (-.9, 600.0, 32.0),
      (-.84, 698.0, 26.0),
      (.13, 590.0, 25.0),
      (.36, 836.0, 28.0),
      (.95, 812.0, 27.0),
    ];
    for (var i = 0; i < pads.length; i++) {
      final (x, y, r) = pads[i];
      paintPad(c, Offset(x * s.halfW, y), r, i * 3 + 1, t);
    }
    paintBloom(c, Offset(.39 * s.halfW, 407), .62, t);
    paintBloom(c, Offset(-.9 * s.halfW, 594), 1.0, t);
    paintBloom(c, Offset(.93 * s.halfW, 633), 1.12, t);
    paintBloom(c, Offset(.365 * s.halfW, 830), .95, t);
  }

  void _frogs(Canvas c, Scene s, double t) {
    // 자리는 처음부터 비워 둔 채 보여준다: "누가 올까?"
    final order = [...FrogId.values]
      ..sort((a, b) => s.spotOf(a).dy.compareTo(s.spotOf(b).dy));
    for (final id in order) {
      final at = s.spotOf(id);
      final k = s.frogScale(id);
      final flying =
          moment.arriving == id && moment.arrivalAge < PondMoment.flight;
      final here = moment.residents.contains(id) && !flying;
      final sinceLanding = moment.arriving == id
          ? moment.arrivalAge - PondMoment.flight
          : 1e9;
      final press = here ? pulse(0, .7, sinceLanding, .12) : 0.0;
      switch (id) {
        case FrogId.tree:
        case FrogId.lotus:
          paintPad(
            c,
            at + Offset(0, 1 * k),
            80 * k,
            id.index + 71,
            t,
            press: press,
          );
        case FrogId.sleepy:
          paintMossStone(c, at + Offset(0, 9 * k), k * .98);
        case FrogId.fishing:
          paintStump(c, at + Offset(0, 4 * k), k);
        case FrogId.tangerine:
          break;
      }
      if (!here) continue;
      c.save();
      c.translate(at.dx, at.dy);
      c.scale(k);
      if (!isSoaking(id)) {
        paintGlow(
          c,
          const Offset(3, 0),
          64,
          14.7,
          const Color(0xFF0C3328),
          alpha: .53,
          core: .45,
        );
      }
      if (press > 0) c.scale(1 + press * .1, 1 - press * .15);
      paintFrog(
        c,
        id,
        t + id.index * 3.1,
        tapped: t - (moment.tappedAt[id] ?? -1e9),
      );
      c.restore();
    }
  }

  void _flyer(Canvas c, Scene s) {
    final id = moment.arriving;
    final age = moment.arrivalAge - PondMoment.crouch;
    if (id == null || age < 0 || moment.arrivalAge >= PondMoment.flight) return;
    final k = age / (PondMoment.flight - PondMoment.crouch);
    final from = s.bush + const Offset(-6, -28);
    final to = s.spotOf(id);
    final at =
        Offset.lerp(from, to, k)! -
        Offset(0, math.sin(k * math.pi) * (150 + (from.dy - to.dy) * .28));
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(math.sin(k * math.pi * 2) * -.16);
    c.scale(lerp(Scene.depth(from.dy) * .96, s.frogScale(id), k));
    paintFlyingFrog(c, id, k);
    c.restore();
  }

  /// 낮에는 꽃가루, 밤에는 반딧불.
  void _motes(Canvas c, Scene s, double t) {
    final n = (s.halfW * .1).round() + 8;
    for (var i = 0; i < n; i++) {
      final x =
          (hash(i + 900) * 2 - 1) * s.halfW +
          math.sin(t * (.2 + hash(i) * .2) + i * 3) * 46;
      final y = 350 + hash(i + 950) * 560 + math.sin(t * .37 + i * 5) * 34;
      final beat = math
          .pow(.5 + .5 * math.sin(t * 1.1 + i * 1.9), 2)
          .toDouble();
      if (palette.night > .5) {
        final a = (palette.night - .5) * 2 * beat;
        final o = Offset(x, y);
        paintGlow(c, o, 19, 19, const Color(0xFFE2FF82), alpha: a * .55);
        c.drawCircle(o, 2.1, Paint()..color = Color.fromRGBO(255, 255, 210, a));
      } else {
        c.drawCircle(
          Offset(x, y),
          1.1 + hash(i + 33),
          Paint()..color = Color.fromRGBO(255, 253, 225, .25 + beat * .4),
        );
      }
    }
  }

  @override
  bool shouldRepaint(PondPainter old) =>
      old.backdrop != backdrop || old.palette != palette;
}
