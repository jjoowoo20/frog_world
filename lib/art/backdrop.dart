import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'palette.dart';
import 'scene.dart';

/// 움직이지 않는 풍경. 붓질이 수천 번이라 한 번 그려 이미지로 구워 둔다.
ui.Image bakeBackdrop(Size size, double pixelRatio, PondPalette p) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(pixelRatio);
  final scene = Scene(size);
  scene.enter(canvas);
  _Backdrop(canvas, scene, p).paint();
  final picture = recorder.endRecording();
  final image = picture.toImageSync(
    math.max(1, (size.width * pixelRatio).ceil()),
    math.max(1, (size.height * pixelRatio).ceil()),
  );
  picture.dispose();
  return image;
}

class _Backdrop {
  _Backdrop(this.c, this.scene, this.p) : w = scene.halfW + 4;

  final Canvas c;
  final Scene scene;
  final PondPalette p;
  final double w;

  void paint() {
    _sky();
    _hills();
    _water();
    _farBank(c);
    _nearBank();
    _grain();
  }

  Paint _vertical(
    double top,
    double bottom,
    List<Color> colors, [
    List<double>? stops,
  ]) => Paint()
    ..shader = ui.Gradient.linear(
      Offset(0, top),
      Offset(0, bottom),
      colors,
      stops,
    );

  void _sky() {
    c.drawRect(
      Rect.fromLTRB(-w, 0, w, Scene.shore),
      _vertical(0, Scene.shore, [p.skyTop, p.skyMid, p.skyLow], [0, .5, .88]),
    );
    if (p.night > .4) {
      final a = (p.night - .4) / .6;
      final n = (w * .5).round();
      for (var i = 0; i < n; i++) {
        final y = math.pow(hash(i * 3 + 1), 1.5) * 235;
        c.drawCircle(
          Offset((hash(i * 3) * 2 - 1) * w, y.toDouble()),
          .35 + math.pow(hash(i * 3 + 2), 4) * 1.4,
          Paint()
            ..color = const Color(
              0xFFFFF8E2,
            ).withValues(alpha: a * (.3 + hash(i * 7) * .7)),
        );
      }
    }
    // 해와 달
    final orb = Offset(w * .4, lerp(112, 96, p.night));
    final glow = mix(p.skyLow, const Color(0xFFFFFBE8), .6);
    c.drawCircle(
      orb,
      150,
      Paint()
        ..shader = ui.Gradient.radial(
          orb,
          150,
          [
            glow.withValues(alpha: lerp(.75, .4, p.night)),
            glow.withValues(alpha: .12),
            glow.withValues(alpha: 0),
          ],
          [0, .45, 1],
        ),
    );
    c.drawCircle(orb, 25, Paint()..color = const Color(0xFFFFFAE6));
    if (p.night > .5) {
      final crater = Paint()
        ..color = const Color(
          0xFFDCD8C8,
        ).withValues(alpha: (p.night - .5) * 1.2);
      c.drawCircle(orb + const Offset(-8, -5), 5, crater);
      c.drawCircle(orb + const Offset(7, 7), 6.5, crater);
      c.drawCircle(orb + const Offset(9, -9), 3, crater);
    }
  }

  void _hills() {
    void ridge(
      double base,
      double amp,
      double freq,
      double phase,
      Color top,
      Color bottom,
    ) {
      final path = Path()..moveTo(-w, Scene.shore);
      for (var x = -w; x <= w + 6; x += 6) {
        final y =
            base -
            amp * (.5 + .5 * math.sin(x * freq + phase)) -
            amp * .35 * math.sin(x * freq * 2.3 + phase * 1.7);
        path.lineTo(x, y);
      }
      path
        ..lineTo(w + 6, Scene.shore)
        ..close();
      c.drawPath(path, _vertical(base - amp * 1.3, Scene.shore, [top, bottom]));
    }

    ridge(
      238,
      62,
      .0105,
      .6,
      mix(p.hillFar, p.skyMid, .45),
      mix(p.hillFar, p.skyLow, .75),
    );
    ridge(262, 48, .0135, 2.5, p.hillFar, mix(p.hillFar, p.skyLow, .6));
    ridge(284, 34, .017, 4.4, p.hillNear, mix(p.hillNear, p.skyLow, .45));
  }

  /// 잎 덩어리: 어두운 붓질부터 밝은 붓질까지 왼쪽 위로 겹쳐 쌓는다.
  void _foliage(
    Canvas c,
    Offset o,
    double rx,
    double ry,
    int seed, {
    double light = 1,
  }) {
    const layers = 5;
    for (var l = 0; l < layers; l++) {
      final k = l / (layers - 1);
      final color = mix(p.treeDark, p.treeLight, k * k * light * .8);
      final n = (26 + rx * .7).round();
      for (var i = 0; i < n; i++) {
        final s = seed + l * 997 + i * 13;
        final ang = hash(s) * math.pi * 2;
        final rad = math.sqrt(hash(s + 1)) * (1 - k * .32);
        final at =
            o +
            Offset(
              math.cos(ang) * rad * rx - k * rx * .16,
              math.sin(ang) * rad * ry - k * ry * .3,
            );
        final r = lerp(7.5, 2.6, k) * (.7 + hash(s + 2) * .7);
        c.save();
        c.translate(at.dx, at.dy);
        c.rotate(hash(s + 3) * 3);
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: r * 2.1, height: r * 1.3),
          Paint()
            ..color = mix(
              color,
              p.skyLow,
              hash(s + 4) * .1,
            ).withValues(alpha: lerp(1, .8, k)),
        );
        c.restore();
      }
    }
  }

  void _treeline(Canvas c) {
    final n = (w / 26).ceil();
    // 뒤쪽 줄은 안개에 묻힌 듯 옅게
    for (var i = -n; i <= n; i++) {
      final s = 4000 + i * 31;
      final r = 24 + hash(s) * 16;
      c.drawOval(
        Rect.fromCenter(
          center: Offset(i * 27 + hash(s + 1) * 12, 300 - hash(s + 2) * 16),
          width: r * 1.8,
          height: r * 2.4,
        ),
        Paint()..color = mix(p.treeDark, p.hillNear, .62),
      );
    }
    for (var i = -n; i <= n; i++) {
      final s = i * 53 + 900;
      // 가운데는 낮게 틔워 하늘과 물이 이어져 보이게 한다.
      final edge = (i / n).abs();
      final tall = lerp(20, 52, edge * edge) + hash(s) * 14;
      _foliage(
        c,
        Offset(i * 26 + hash(s + 1) * 14, 342 - tall * .8),
        24 + hash(s + 2) * 10,
        tall,
        s * 17,
      );
    }
  }

  void _farBank(Canvas c) {
    _treeline(c);
    final path = Path()..moveTo(-w, 334);
    for (var x = -w; x <= w + 8; x += 8) {
      path.lineTo(x, 338 + math.sin(x * .021) * 4);
    }
    for (var x = w + 8; x >= -w - 8; x -= 8) {
      path.lineTo(x, 353 + math.sin(x * .035) * 3 + math.sin(x * .09) * 1.6);
    }
    path.close();
    c.drawPath(
      path,
      _vertical(332, 358, [
        mix(p.grassDark, p.grassLight, .75),
        mix(p.grassDark, p.grassLight, .2),
      ]),
    );
    _tufts(c, -w, w, 339, 351, (w * 1.6).round(), 9, 60000);
    _flowers(-w, w, 340, 349, (w * .16).round(), 1.5, 61000);
  }

  void _tufts(
    Canvas c,
    double x0,
    double x1,
    double y0,
    double y1,
    int n,
    double len,
    int seed,
  ) {
    for (var i = 0; i < n; i++) {
      final s = seed + i * 11;
      final at = Offset(lerp(x0, x1, hash(s)), lerp(y0, y1, i / n));
      final h = len * (.55 + hash(s + 1) * .9);
      final lean = (hash(s + 2) - .5) * h * .9;
      final base = h * .075;
      c.drawPath(
        Path()
          ..moveTo(at.dx - base, at.dy)
          ..quadraticBezierTo(
            at.dx - base * .4 + lean * .25,
            at.dy - h * .6,
            at.dx + lean,
            at.dy - h,
          )
          ..quadraticBezierTo(
            at.dx + base * .8 + lean * .3,
            at.dy - h * .5,
            at.dx + base,
            at.dy,
          )
          ..close(),
        Paint()
          ..color = mix(p.grassDark, p.grassLight, .12 + hash(s + 3) * .85),
      );
    }
  }

  void _flowers(
    double x0,
    double x1,
    double y0,
    double y1,
    int n,
    double r,
    int seed,
  ) {
    const hues = [Color(0xFFFFFDF2), Color(0xFFFFD66B), Color(0xFFF6A6B8)];
    for (var i = 0; i < n; i++) {
      final s = seed + i * 9;
      final at = Offset(lerp(x0, x1, hash(s)), lerp(y0, y1, hash(s + 1)));
      final color = _lit(hues[(hash(s + 2) * 3).floor()]);
      final size = r * (.75 + hash(s + 3) * .5);
      for (var k = 0; k < 5; k++) {
        final a = k * math.pi * 2 / 5 + hash(s + 4);
        c.drawCircle(
          at + Offset(math.cos(a), math.sin(a) * .8) * size,
          size * .68,
          Paint()..color = color,
        );
      }
      c.drawCircle(
        at,
        size * .5,
        Paint()..color = _lit(const Color(0xFFEFA83A)),
      );
    }
  }

  Color _lit(Color c) => Color.from(
    alpha: 1,
    red: c.r * p.tint.r,
    green: c.g * p.tint.g,
    blue: c.b * p.tint.b,
  );

  void _water() {
    final area = Rect.fromLTRB(-w, Scene.shore - 6, w, 1000);
    c.drawRect(
      area,
      _vertical(
        Scene.shore,
        940,
        [p.waterFar, p.waterMid, p.waterDeep],
        [0, .38, 1],
      ),
    );
    // 건너편 숲이 물에 비친 모습
    c.save();
    c.clipRect(area);
    c.saveLayer(
      area,
      Paint()
        ..imageFilter = ui.ImageFilter.blur(sigmaX: 2.5, sigmaY: 9)
        ..color = const Color(0x80FFFFFF),
    );
    c.translate(0, Scene.shore * 2);
    c.scale(1, -1.15);
    c.translate(0, -Scene.shore * .15 / 1.15);
    _treeline(c);
    c.restore();
    // 달빛, 햇빛 기둥
    final x = w * .4;
    for (var i = 0; i < 46; i++) {
      final k = i / 46;
      final y = Scene.shore + 14 + k * 330;
      final wide = lerp(9, 46, k) * (.4 + hash(i + 70) * .9);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(x + (hash(i + 90) - .5) * lerp(6, 46, k), y),
          width: wide * 2,
          height: 2 + k * 2.4,
        ),
        Paint()..color = p.glint.withValues(alpha: .34 * (1 - k)),
      );
    }
    // 붓결
    for (var i = 0; i < (w * .75).round(); i++) {
      final s = 20000 + i * 7;
      final k = math.pow(hash(s), .8).toDouble();
      final y = lerp(Scene.shore + 8, 930, k);
      final len = lerp(16, 90, k) * (.5 + hash(s + 1));
      final bright = hash(s + 3) > .5;
      c.drawOval(
        Rect.fromCenter(
          center: Offset((hash(s + 2) * 2 - 1) * w, y),
          width: len,
          height: lerp(1, 4.5, k),
        ),
        Paint()
          ..color = (bright ? mix(p.waterFar, p.waterMid, k * .6) : p.waterDeep)
              .withValues(alpha: bright ? .2 : .13),
      );
    }
    // 물속 조약돌과 물풀이 앞쪽에서만 어렴풋이
    for (var i = 0; i < (w * .22).round(); i++) {
      final s = 30000 + i * 7;
      final y = lerp(800, 925, math.sqrt(hash(s)));
      final r = 6 + hash(s + 1) * 13;
      c.drawOval(
        Rect.fromCenter(
          center: Offset((hash(s + 2) * 2 - 1) * w, y),
          width: r * 2,
          height: r * 1.1,
        ),
        Paint()
          ..color = mix(
            p.waterDeep,
            hash(s + 3) > .5 ? p.grassLight : p.skyTop,
            .28,
          ).withValues(alpha: .4 * smooth(790, 900, y))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
      );
    }
    c.restore();
  }

  double _nearEdge(double x) =>
      924 - 34 * math.pow((x / w).abs(), 2.2) + math.sin(x * .03) * 5;

  void _nearBank() {
    final path = Path()..moveTo(-w, 1002);
    final rim = Path();
    for (var x = -w; x <= w + 6; x += 6) {
      path.lineTo(x, _nearEdge(x));
      x == -w ? rim.moveTo(x, _nearEdge(x)) : rim.lineTo(x, _nearEdge(x));
    }
    path
      ..lineTo(w + 6, 1002)
      ..close();
    c.drawPath(
      rim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 26
        ..color = p.waterDeep.withValues(alpha: .55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    c.drawPath(
      path,
      _vertical(895, 1000, [
        mix(p.grassDark, p.grassLight, .42),
        mix(p.grassDark, p.waterDeep, .25),
      ]),
    );
    // 물가 돌
    for (var i = 0; i < (w / 13).round(); i++) {
      final s = 40000 + i * 13;
      final x = (hash(s) * 2 - 1) * w;
      _stone(Offset(x, _nearEdge(x) + 3), 7 + hash(s + 1) * 12, s);
    }
    for (var row = 0; row < 6; row++) {
      final n = (w * .62).round();
      for (var i = 0; i < n; i++) {
        final s = 50000 + row * 5000 + i;
        final x = (hash(s) * 2 - 1) * w;
        final y = _nearEdge(x) + 9 + row * 17;
        _tufts(c, x, x, y, y, 1, 17 + row * 4, s * 3);
      }
      if (row == 1 || row == 3) {
        _flowers(
          -w,
          w,
          942 + row * 9,
          962 + row * 9,
          (w * .07).round(),
          3.1,
          70000 + row * 500,
        );
      }
    }
  }

  void _stone(Offset o, double r, int seed) {
    final base = _lit(
      mix(const Color(0xFF8E9C95), const Color(0xFFB8B29F), hash(seed + 5)),
    );
    final rect = Rect.fromCenter(center: o, width: r * 2.2, height: r * 1.4);
    c.drawOval(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          rect.bottomRight,
          [
            mix(base, const Color(0xFFFFFFFF), .32 * (1 - p.night * .7)),
            base,
            mix(base, p.waterDeep, .6),
          ],
          [0, .45, 1],
        ),
    );
  }

  /// 종이 질감. 매끈한 그라데이션의 플라스틱 느낌을 죽인다.
  void _grain() {
    for (var i = 0; i < (w * 11).round(); i++) {
      final dark = hash(i + 80000) > .5;
      c.drawCircle(
        Offset((hash(i + 81000) * 2 - 1) * w, hash(i * 3 + 82000) * 1000),
        .5 + hash(i + 83000) * .8,
        Paint()
          ..color = (dark ? const Color(0xFF0B2230) : const Color(0xFFFFFFFF))
              .withValues(alpha: .028),
      );
    }
  }
}
