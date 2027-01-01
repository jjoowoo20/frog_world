// 나들이 미리보기: 시간 순서로 늘어놓은 장면들.
//   flutter test tool/preview_roam.dart   →  build/preview/roam.png
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/art/palette.dart';
import 'package:frog_world/art/pond_painter.dart';
import 'package:frog_world/art/roaming.dart';
import 'package:frog_world/art/scene.dart';
import 'package:frog_world/game/frog_catalog.dart';

void main() {
  testWidgets('roam', (tester) async {
    await tester.runAsync(() async {
      const size = Size(390, 844);
      final s = Scene(size, 1);
      final back = PondBackdrop(s, PondPalette.at(12));
      final luck = math.Random(3);
      final here = s.pages[0].frogs;
      Outing find(FrogId id, double born, bool Function(Outing) ok,
          {List<FrogId> friends = const [], List<FrogId> empty = const []}) {
        while (true) {
          final o =
              planOuting(s, id, born, luck, friends: friends, empty: empty);
          if (o != null && ok(o)) return o;
        }
      }

      final m = PondMoment()
        ..openPages = s.pages.length
        ..residents = here.sublist(0, 3);
      m.outings[here[0]] = find(here[0], 0, (o) => o.perches.isNotEmpty,
          empty: [here[3]]);
      m.outings[here[2]] = find(here[2], 0, (o) => o.friend != null,
          friends: [here[1]]);
      m.outings[here[1]] = find(
          here[1], .6, (o) => o.friend == null && o.legs.length == 5);
      final r = ui.PictureRecorder();
      final c = Canvas(r);
      const times = [.25, .75, 1.6, 3.0, 4.5, 6.5, 8.5, 10.5];
      for (var i = 0; i < times.length; i++) {
        m.t = times[i];
        m.splashes.clear();
        for (final o in m.outings.values) {
          final dive = o.legs.first;
          if (dive.intoWater) {
            m.splashes.add((dive.to, o.born + dive.seconds));
          }
        }
        c.save();
        c.translate(i % 4 * 400.0, i ~/ 4 * 620.0);
        c.clipRect(const Rect.fromLTWH(0, 0, 390, 610));
        c.translate(0, -234);
        PondPainter(
                moment: m, backdrop: back, ratio: 1, repaint: ValueNotifier(0))
            .paint(c, size);
        c.restore();
      }
      final img = await r.endRecording().toImage(1600, 1240);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('build/preview/roam.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
