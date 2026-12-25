import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// 모양이 변하지 않는 그림 조각. 처음 한 번만 그려 이미지로 구워 두고,
/// 매 프레임에는 옮기고 기울이기만 한다. 부드러운 움직임의 핵심.
class Sprite {
  Sprite._(this._image, this._bounds)
    : _src = Rect.fromLTWH(
        0,
        0,
        _image.width.toDouble(),
        _image.height.toDouble(),
      );

  static const _resolution = 2.8;
  static final Map<Object, Sprite> _baked = {};
  static final _plain = Paint()..filterQuality = FilterQuality.medium;

  final ui.Image _image;
  final Rect _bounds;
  final Rect _src;

  /// [key]가 같으면 [draw]는 앱이 켜져 있는 동안 한 번만 불린다.
  static Sprite of(Object key, Rect bounds, void Function(Canvas c) draw) =>
      _baked.putIfAbsent(key, () {
        final w = (bounds.width * _resolution).ceil();
        final h = (bounds.height * _resolution).ceil();
        final recorder = ui.PictureRecorder();
        final c = Canvas(recorder)
          ..scale(w / bounds.width, h / bounds.height)
          ..translate(-bounds.left, -bounds.top);
        draw(c);
        final picture = recorder.endRecording();
        final image = picture.toImageSync(w, h);
        picture.dispose();
        return Sprite._(image, bounds);
      });

  void draw(Canvas c, {double alpha = 1, ColorFilter? filter}) {
    if (alpha <= 0) return;
    c.drawImageRect(
      _image,
      _src,
      _bounds,
      alpha >= 1 && filter == null
          ? _plain
          : (Paint()
              ..filterQuality = FilterQuality.medium
              ..colorFilter = filter
              ..color = Color.fromRGBO(0, 0, 0, alpha.clamp(0, 1))),
    );
  }
}

/// 가운데가 밝고 가장자리로 사라지는 빛 (반지름 1 기준으로 늘려 쓴다).
void paintGlow(
  Canvas c,
  Offset at,
  double rx,
  double ry,
  Color color, {
  double alpha = 1,
  double core = 0,
}) {
  final s = Sprite.of(
    ('glow', color, core),
    const Rect.fromLTRB(-20, -20, 20, 20),
    (c) => c.drawCircle(
      Offset.zero,
      20,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          20,
          [color, color.withValues(alpha: 0)],
          [core, 1],
        ),
    ),
  );
  c.save();
  c.translate(at.dx, at.dy);
  c.scale(rx / 20, ry / 20);
  s.draw(c, alpha: alpha);
  c.restore();
}
