// 그림 미리보기. 브라우저 없이 장면을 PNG로 뽑는다.
//   flutter test tool/preview.dart   →  build/preview/*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/art/backdrop.dart';
import 'package:frog_world/art/frog_actor.dart';
import 'package:frog_world/art/palette.dart';
import 'package:frog_world/art/pond_painter.dart';
import 'package:frog_world/game/frog_catalog.dart';

Future<void> _save(String name, Size size, void Function(Canvas) draw) async {
  final r = ui.PictureRecorder();
  draw(Canvas(r));
  final img = await r.endRecording().toImage(
    size.width.ceil(),
    size.height.ceil(),
  );
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('build/preview/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

Future<void> _pond(String name, Size size, double hour, PondMoment m) {
  final p = PondPalette.at(hour);
  final back = bakeBackdrop(size, 1, p);
  return _save(
    name,
    size,
    (c) => PondPainter(
      moment: m,
      backdrop: back,
      palette: p,
      repaint: ValueNotifier(0),
    ).paint(c, size),
  );
}

void main() {
  const phone = Size(780, 1688);
  PondMoment all(double t) => PondMoment()
    ..t = t
    ..residents = FrogId.values;

  testWidgets('preview', (tester) async {
    await tester.runAsync(() async {
      await _pond('day', phone, 12, all(21));
      await _pond('sunset', phone, 18.4, all(8));
      await _pond('night', phone, 23, all(14));
      await _pond('wide', const Size(1600, 900), 12, all(5));
      await _pond(
        'guest',
        phone,
        7,
        PondMoment()
          ..t = 3
          ..approach = 1
          ..residents = [FrogId.tree]
          ..guest = FrogId.sleepy,
      );
      // 개구리별 버릇을 시간순으로 늘어놓은 표
      const times = [0.5, 3.0, 9.35, 9.9, 11.0, 28.5];
      await _save('acts', const Size(1500, 1300), (c) {
        c.drawColor(const Color(0xFF5FA9A5), BlendMode.src);
        for (final id in FrogId.values) {
          for (var i = 0; i < times.length; i++) {
            c.save();
            c.translate(105 + i * 245, 215 + id.index * 255);
            c.scale(1.25);
            paintFrog(c, id, times[i]);
            c.restore();
          }
        }
      });
    });
  });
}
