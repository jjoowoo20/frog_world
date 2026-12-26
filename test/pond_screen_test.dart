import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/art/scene.dart';
import 'package:frog_world/game/frog_catalog.dart';
import 'package:frog_world/game/pond_controller.dart';
import 'package:frog_world/main.dart';
import 'package:frog_world/screens/pixel_panel.dart';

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

      final scene = Scene(size, 1);
      final bush = scene.toScreen(scene.bushOf(0) - const Offset(0, 20));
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

  testWidgets('다섯 마리마다 연못이 넓어지고, 밀어서 넘기고, 누르면 말한다', (tester) async {
    const size = Size(390, 844);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var now = DateTime(2026, 1, 1, 12);
    final pond = PondController(store: _Memory(), clock: () => now);
    await pond.load();
    Future<void> meet(int count) async {
      while (pond.residents.length < count) {
        now = now.add(const Duration(hours: 3));
        pond.tick();
        pond.welcome();
      }
    }

    Future<void> settle() async {
      for (var i = 0; i < 25; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await meet(4);
    await tester.pumpWidget(FrogWorldApp(pond: pond, fixedHour: 12));
    await settle();
    expect(find.bySemanticsLabel('다음 연못'), findsNothing);

    // 다섯 번째가 오면 여섯 번째 자리가 있는 새 연못이 열린다.
    await meet(5);
    await settle();
    expect(find.bySemanticsLabel('다음 연못'), findsOneWidget);
    await tester.drag(
        find.bySemanticsLabel('다음 연못'), const Offset(-250, 0),
        warnIfMissed: false);
    await tester.dragFrom(const Offset(300, 420), const Offset(-250, 0));
    await settle();
    expect(find.bySemanticsLabel('이전 연못'), findsOneWidget);
    expect(find.bySemanticsLabel('다음 연못'), findsNothing);

    await tester.tap(find.bySemanticsLabel('이전 연못'));
    await settle();
    final scene = Scene(size, 1);
    final tree =
        scene.toScreen(scene.spotOf(FrogId.tree) - const Offset(0, 10));
    for (final words in specOf(FrogId.tree).talk) {
      await tester.tapAt(tree);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(keepWords(words)), findsOneWidget);
    }
    await meet(30);
    await settle();
    expect(pond.next, isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('화면 크기가 늦게 정해져도 시간이 멈추지 않는다', (tester) async {
    tester.view
      ..physicalSize = Size.zero
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var now = DateTime(2026, 1, 1, 12);
    final pond = PondController(store: _Memory(), clock: () => now);
    await pond.load();
    await tester.pumpWidget(FrogWorldApp(pond: pond, fixedHour: 12));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pump(const Duration(milliseconds: 100));
    now = now.add(const Duration(minutes: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(pond.someoneWaiting, isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}
