import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

const ink = 0x1C1B22;

/// 도트를 찍는 종이. 색은 0xRRGGBB, 빈칸은 -1.
class Dots {
  Dots(this.w, this.h) : px = Int32List(w * h)..fillRange(0, w * h, -1);

  final int w, h;
  final Int32List px;

  void set(int x, int y, int c) {
    if (x >= 0 && y >= 0 && x < w && y < h) px[y * w + x] = c;
  }

  int at(int x, int y) =>
      x < 0 || y < 0 || x >= w || y >= h ? -1 : px[y * w + x];

  void box(int x, int y, int bw, int bh, int c) {
    for (var j = y; j < y + bh; j++) {
      for (var i = x; i < x + bw; i++) {
        set(i, j, c);
      }
    }
  }

  void blob(double cx, double cy, double rx, double ry, int c, [int? edge]) {
    bool on(double x, double y) {
      final dx = (x - cx) / rx, dy = (y - cy) / ry;
      return dx * dx + dy * dy <= 1;
    }

    for (var y = (cy - ry).floor(); y <= cy + ry; y++) {
      for (var x = (cx - rx).floor(); x <= cx + rx; x++) {
        final u = x + .5, v = y + .5;
        if (!on(u, v)) continue;
        final rim = edge != null &&
            (!on(u - 1, v) || !on(u + 1, v) || !on(u, v - 1) || !on(u, v + 1));
        set(x, y, rim ? edge : c);
      }
    }
  }

  /// 글자 그림을 찍는다. '.'은 빈칸, '#'과 'k'는 먹색.
  void stamp(List<String> art, int left, int top, Map<String, int> colors) {
    for (var y = 0; y < art.length; y++) {
      for (var x = 0; x < art[y].length; x++) {
        final ch = art[y][x];
        if (ch == '.') continue;
        set(left + x, top + y,
            ch == '#' ? ink : colors[ch] ?? (ch == 'k' ? ink : throw ch));
      }
    }
  }

  /// 찍힌 덩어리 바깥에 테두리를 두른다.
  void outline(int c) {
    final edge = <int>[];
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (at(x, y) != -1) continue;
        if (at(x - 1, y) != -1 ||
            at(x + 1, y) != -1 ||
            at(x, y - 1) != -1 ||
            at(x, y + 1) != -1) {
          edge.add(y * w + x);
        }
      }
    }
    for (final i in edge) {
      px[i] = c;
    }
  }

  /// 도트 한 칸이 1픽셀인 이미지로 굽는다.
  ui.Image bake() {
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder);
    final p = Paint()..isAntiAlias = false;
    for (var y = 0; y < h; y++) {
      var x = 0;
      while (x < w) {
        final color = px[y * w + x];
        final from = x;
        while (x < w && px[y * w + x] == color) {
          x++;
        }
        if (color == -1) continue;
        p.color = Color(0xFF000000 | color);
        c.drawRect(Rect.fromLTWH(from.toDouble(), y.toDouble(),
            (x - from).toDouble(), 1), p);
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w, h);
    picture.dispose();
    return image;
  }
}

/// 한 번 구워 두고 계속 쓰는 도트 그림. 언제나 정수 칸에만 놓인다.
class Sprite {
  Sprite._(this._image, this._ox, this._oy);

  static final Map<Object, Sprite> _baked = {};
  static final _plain = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  final ui.Image _image;
  final int _ox, _oy;

  /// [ox], [oy]는 그림 안에서 원점이 되는 칸.
  static Sprite of(Object key, int w, int h, void Function(Dots d) draw,
          {int ox = 0, int oy = 0}) =>
      _baked.putIfAbsent(key, () {
        final d = Dots(w, h);
        draw(d);
        return Sprite._(d.bake(), ox, oy);
      });

  static Sprite art(Object key, List<String> art, Map<String, int> colors) =>
      _baked.putIfAbsent(key, () {
        final w = art.map((r) => r.length).reduce(math.max);
        return Sprite._(
            (Dots(w, art.length)..stamp(art, 0, 0, colors)).bake(), 0, 0);
      });

  void draw(Canvas c, num x, num y, {double alpha = 1}) {
    final w = _image.width.toDouble(), h = _image.height.toDouble();
    c.drawImageRect(
        _image,
        Rect.fromLTWH(0, 0, w, h),
        Rect.fromLTWH(x.round() - _ox + 0.0, y.round() - _oy + 0.0, w, h),
        alpha >= 1
            ? _plain
            : (Paint()
              ..filterQuality = FilterQuality.none
              ..isAntiAlias = false
              ..color = Color.fromRGBO(0, 0, 0, alpha)));
  }
}

final _fill = Paint()..isAntiAlias = false;

/// 그때그때 바뀌는 작은 점과 선.
void box(Canvas c, num x, num y, num w, num h, int rgb, [double alpha = 1]) {
  _fill.color = Color(0xFF000000 | rgb).withValues(alpha: alpha);
  c.drawRect(
      Rect.fromLTWH(x.round() + 0.0, y.round() + 0.0, w + 0.0, h + 0.0), _fill);
}

List<String> mirror(List<String> half) =>
    [for (final r in half) r + r.split('').reversed.join()];

int blend(int a, int b, double t) =>
    Color.lerp(Color(0xFF000000 | a), Color(0xFF000000 | b), t)!.toARGB32() &
    0xFFFFFF;

int rgbOf(Color c) => c.toARGB32() & 0xFFFFFF;

/// 같은 씨앗이면 언제나 같은 값을 내는 0..1 난수.
double hash(int n) {
  final x = math.sin(n * 127.1 + 311.7) * 43758.5453;
  return x - x.floorToDouble();
}

double lerp(double a, double b, double t) => a + (b - a) * t;

double smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}
