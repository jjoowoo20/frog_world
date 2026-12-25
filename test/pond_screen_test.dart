import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/art/scene.dart';
import 'package:frog_world/game/frog_catalog.dart';
import 'package:frog_world/game/pond_controller.dart';
import 'package:frog_world/main.dart';

class _Memory implements PondStore {
  String? data;
  @override
  Future<String?> read() async => data;
  @override
  Future<void> write(String d) async => data = d;
}

void main() {
  for (final size in const [Size(390, 844), Size(1280, 720), Size(320, 568)]) {
    testWidgets('풀숲을 누르면 손님이 오고 도감에 오른다 $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var now = DateTime(2026, 1, 1, 12);
      final pond = PondController(store: _Memory(), clock: () => now);
      await pond.load();
      await tester.pumpWidget(FrogWorldApp(pond: pond, fixedHour: 12));
      await tester.pump();

      final scene = Scene(size);
      final bush = scene.toScreen(scene.bush - const Offset(0, 48));
      Future<void> run(double seconds) async {
        for (var i = 0; i < seconds * 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      // 아직은 눌러도 아무도 없다.
      await tester.tapAt(bush);
      await run(.3);
      expect(pond.residents.length, 1);

      now = now.add(const Duration(minutes: 5));
      await run(1.2);
      await tester.tapAt(bush);
      expect(pond.hasMet(FrogId.sleepy), isTrue);
      expect(find.text('졸린 개구리가 놀러 왔어요'), findsNothing);
      await run(2);
      expect(find.text('졸린 개구리가 놀러 왔어요'), findsOneWidget);

      await tester.tap(find.text('도감'));
      await run(.8);
      expect(find.text('졸린 개구리'), findsOneWidget);
      expect(find.text('아직 모르는 개구리'), findsWidgets);
      await tester.tap(find.text('졸린 개구리'));
      await run(.6);
      expect(find.textContaining('처음 만남'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
