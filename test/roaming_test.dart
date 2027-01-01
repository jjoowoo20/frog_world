import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/art/pond_painter.dart';
import 'package:frog_world/art/roaming.dart';
import 'package:frog_world/art/scene.dart';
import 'package:frog_world/game/frog_catalog.dart';
import 'package:frog_world/game/pond_controller.dart';
import 'package:frog_world/main.dart';

import 'helpers.dart';

void main() {
  test('나들이는 집에서 시작해 물 위로만 다니다 집에서 끝난다', () {
    for (final size in const [Size(390, 844), Size(320, 568), Size(1280, 720)]) {
      final s = Scene(size, 1);
      final luck = math.Random(7);
      var planned = 0, tried = 0;
      for (final f in frogCatalog) {
        if (staysHome(f.id)) continue;
        final page = s.pageOf(f.id);
        for (var n = 0; n < 12; n++) {
          final others = [
            for (final id in s.pages[page].frogs)
              if (id != f.id) id,
          ];
          tried++;
          final o = planOuting(s, f.id, 0, luck,
              friends: n.isEven ? others : const [],
              empty: n.isEven ? const [] : others);
          if (o == null) continue;
          planned++;
          expect(o.legs.first.from, s.spotOf(f.id));
          expect(o.legs.last.to, s.spotOf(f.id));
          for (var i = 1; i < o.legs.length; i++) {
            expect(o.legs[i].from, o.legs[i - 1].to);
          }
          // 순간 이동하지 않고, 화면 밖이나 뭍으로 나가지 않는다.
          var last = o.poseAt(0).ground;
          for (var t = 0.0; t < o.length; t += .05) {
            final at = o.poseAt(t).ground;
            expect((at - last).distance, lessThan(14), reason: '${f.id} $t');
            expect(at.dx, inInclusiveRange(page * s.w + 0.0, (page + 1) * s.w));
            expect(at.dy, greaterThan(s.shore));
            last = at;
          }
        }
      }
      expect(planned / tried, greaterThan(.8), reason: '$size');
    }
  });

  for (final (count, seed) in const [(1, 1), (1, 2), (1, 3), (5, 1), (5, 2)]) {
    testWidgets('개구리가 $count마리여도 화면이 오래 멈춰 있지 않는다 ($seed)',
        (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var now = DateTime(2026, 1, 1, 12);
      final pond = PondController(store: MemoryStore(), clock: () => now);
      await pond.load();
      bringUntil(pond, count, (d) => now = now.add(d));
      await tester.pumpWidget(FrogWorldApp(
          pond: pond, fixedHour: 12, luck: math.Random(seed)));
      await tester.pump();
      final m = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<PondPainter>()
          .single
          .moment;
      var busy = 0, idle = 0, longest = 0;
      final kinds = <Roam>{};
      for (var i = 0; i < 1200; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        final kindsNow = [for (final o in m.outings.values) o.poseAt(m.t).kind];
        // 자리를 비우고 앉아만 있는 건 움직인 게 아니다.
        if (m.incident == null &&
            !kindsNow.contains(Roam.leap) &&
            !kindsNow.contains(Roam.swim)) {
          longest = math.max(longest, ++idle);
        } else {
          idle = 0;
          busy++;
          kinds.addAll(kindsNow);
        }
      }
      debugPrint('$count마리: 움직인 시간 ${busy ~/ 12}%, 가장 길게 멈춘 ${longest / 10}초');
      expect(longest / 10, lessThan(8));
      expect(busy / 1200, greaterThan(.4));
      expect(kinds, containsAll([Roam.leap, Roam.swim]));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
