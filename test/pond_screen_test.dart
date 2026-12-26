import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/art/scene.dart';
import 'package:frog_world/game/frog_catalog.dart';
import 'package:frog_world/game/incidents.dart';
import 'package:frog_world/game/pond_controller.dart';
import 'package:frog_world/main.dart';
import 'package:frog_world/screens/pixel_panel.dart';
import 'package:frog_world/screens/zone_tabs.dart';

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

  testWidgets('연못을 밀거나 탭을 눌러 존을 넘기고, 누르면 말한다', (tester) async {
    const size = Size(390, 844);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var now = DateTime(2026, 1, 1, 12);
    final pond = PondController(store: _Memory(), clock: () => now);
    await pond.load();
    await tester.pumpWidget(FrogWorldApp(pond: pond, fixedHour: 12));
    Future<void> settle() async {
      for (var i = 0; i < 25; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Rarity zone() => tester.widget<ZoneTabs>(find.byType(ZoneTabs)).current;
    await settle();
    expect(zone(), Rarity.common);
    expect(find.bySemanticsLabel('이전 연못'), findsNothing);

    final scene = Scene(size, 1);
    final tree =
        scene.toScreen(scene.spotOf(FrogId.tree) - const Offset(0, 10));
    for (final words in specOf(FrogId.tree).talk) {
      await tester.tapAt(tree);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(keepWords(words)), findsOneWidget);
    }

    // 일반 존을 다 모으기 전에는 밀어도, 눌러도 넘어가지 않는다.
    for (var i = 0; i < 4; i++) {
      await tester.dragFrom(const Offset(320, 420), const Offset(-250, 0));
      await settle();
    }
    expect(zone(), Rarity.common);
    await tester.tap(find.text('희귀'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining(keepWords('일반 개구리를 모두')), findsOneWidget);
    expect(zone(), Rarity.common);
    await tester.tap(find.text('일반'));
    await settle();

    // 열두 번째 손님이 오면 희귀 존이 열린다.
    Future<void> skipTo(int count) async {
      while (pond.residents.length < count) {
        now = now.add(const Duration(hours: 3));
        pond.tick();
        pond.welcome();
      }
      now = now.add(const Duration(hours: 3));
      await settle();
    }

    await skipTo(11);
    await tester
        .tapAt(scene.toScreen(scene.bushOf(0) - const Offset(0, 20)));
    await settle();
    await tester.tap(find.text('물방울 개구리가 놀러 왔어요'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('희귀 존이 열렸어요!'), findsOneWidget);
    await tester.tap(find.text('희귀 존이 열렸어요!'));
    await settle();
    expect(zone(), Rarity.rare);

    // 모두 모으면 끝까지 밀어 네 존을 순서대로 지나갈 수 있다.
    await skipTo(30);
    await tester.tap(find.text('일반'));
    await settle();
    final seen = [zone()];
    for (var i = 1; i < scene.pages.length; i++) {
      await tester.dragFrom(const Offset(320, 420), const Offset(-250, 0));
      await settle();
      expect(zone(), scene.pages[i].zone);
      if (seen.last != zone()) seen.add(zone());
    }
    expect(seen, Rarity.values);
    expect(find.bySemanticsLabel('다음 연못'), findsNothing);

    await tester.tap(find.text('희귀'));
    await settle();
    expect(zone(), Rarity.rare);

    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('도감은 마우스로도 위아래, 옆으로 끌린다', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pond = PondController(store: _Memory());
    await pond.load();
    await tester.pumpWidget(FrogWorldApp(pond: pond, fixedHour: 12));
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> mouseDrag(Offset by) async {
      final g = await tester.startGesture(const Offset(200, 600),
          kind: PointerDeviceKind.mouse);
      for (var i = 0; i < 10; i++) {
        await g.moveBy(by / 10);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await settle();
    }

    await settle();
    await tester.tap(find.text('도감'));
    await settle();
    expect(find.text('일반 개구리  1 / 12'), findsOneWidget);
    final before = tester.getTopLeft(find.text('청개구리')).dy;
    await mouseDrag(const Offset(0, -150));
    expect(tester.getTopLeft(find.text('청개구리')).dy, lessThan(before - 80));
    await mouseDrag(const Offset(-300, 0));
    expect(find.text('희귀 존은 아직 잠겨 있어요'), findsOneWidget);
    await tester.tap(find.text('전설'));
    await settle();
    expect(find.text('전설 존은 아직 잠겨 있어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('사건을 끝까지 보면 목격담에 적히고, 떠나면 놓친다', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var now = DateTime(2026, 1, 1, 12);
    final pond = PondController(store: _Memory(), clock: () => now);
    await pond.load();
    // 졸린 개구리와 연잎 개구리까지만: 벌어질 수 있는 사건은 하나뿐이다.
    while (pond.residents.length < 3) {
      now = now.add(const Duration(hours: 1));
      pond.tick();
      pond.welcome();
    }
    Future<void> run(double seconds) async {
      for (var i = 0; i < seconds * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    final only = incidentOf(IncidentId.leafBlanket);
    expect(incidents.where(pond.canHappen), [only]);
    await tester.pumpWidget(FrogWorldApp(pond: pond, fixedHour: 12));
    // 첫 사건은 25~45초 뒤에 벌어진다.
    var waited = 0.0;
    while (find.text(keepWords(only.beats.first.text)).evaluate().isEmpty) {
      await run(.5);
      expect(waited += .5, lessThan(60));
    }

    // 도중에 옆 연못으로 가 버리면 못 본 것이다.
    await tester.tap(find.bySemanticsLabel('다음 연못'));
    await run(20);
    expect(pond.witnessed, 0);
    await tester.tap(find.bySemanticsLabel('이전 연못'));

    // 다시 벌어질 때는 끝까지 본다.
    waited = 0;
    while (find.textContaining('목격담에').evaluate().isEmpty &&
        find.textContaining(keepWords('목격담에 적었어요:')).evaluate().isEmpty) {
      await run(.5);
      expect(waited += .5, lessThan(300));
    }
    expect(pond.witnessedAt(only.id), isNotNull);

    await tester.tap(find.text('도감'));
    await run(1);
    await tester.tap(find.text('목격담'));
    await run(1);
    expect(find.text('목격담  1 / 16'), findsOneWidget);
    expect(find.text(only.title), findsOneWidget);
    expect(find.text('벌레 쟁탈전'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('설정에서 소리와 화면 켜 두기를 끈다', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pond = PondController(store: _Memory());
    await pond.load();
    final app = FrogWorldApp(pond: pond, fixedHour: 23);
    await tester.pumpWidget(app);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.bySemanticsLabel('설정'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('소리'));
    await tester.tap(find.text('화면 켜 두기'));
    await tester.pump(const Duration(milliseconds: 300));
    expect((app.settings.sound, app.settings.awake), (false, false));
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
