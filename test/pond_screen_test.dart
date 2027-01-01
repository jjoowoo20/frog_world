import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/art/scene.dart';
import 'package:frog_world/game/decor.dart';
import 'package:frog_world/game/friendship.dart';
import 'package:frog_world/game/frog_catalog.dart';
import 'package:frog_world/game/incidents.dart';
import 'package:frog_world/game/pond_controller.dart';
import 'package:frog_world/game/meetings.dart';
import 'package:frog_world/main.dart';
import 'package:frog_world/screens/pixel_panel.dart';
import 'package:frog_world/screens/zone_tabs.dart';

import 'helpers.dart';

void main() {
  for (final size in const [Size(390, 844), Size(1280, 720), Size(320, 568)]) {
    testWidgets('풀숲에서 물방울로 사면 도감에 오른다 $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var now = DateTime(2026, 1, 1, 12);
      final pond = PondController(store: MemoryStore(), clock: () => now);
      await pond.load();
      await tester.pumpWidget(FrogWorldApp(pond: pond, roam: false, fixedHour: 12));
      await tester.pump();

      final scene = Scene(size, 1);
      final bush = scene.toScreen(scene.bushOf(0) - const Offset(0, 20));
      Future<void> run(double seconds) async {
        for (var i = 0; i < seconds * 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      // 물방울이 모자라면 살 수 없다.
      await tester.tapAt(bush);
      await run(.6);
      await tester.tap(find.text('10개 모자라요'));
      await run(.3);
      expect((pond.bought, pond.residents.length), (false, 1));
      await tester.tapAt(const Offset(20, 20));
      await run(.6);

      now = now.add(const Duration(days: 1));
      await run(1.2);
      await tester.tapAt(bush);
      await run(.6);
      // 값과 가진 물방울을 보고, 내고, 기다릴 것 없이 튀어나온다.
      expect(find.text(keepWords('10')), findsOneWidget);
      await tester.tap(find.text('10개 내고 데려오기'));
      await run(.5);
      expect((pond.bought, pond.drops), (true, 0));
      now = now.add(const Duration(seconds: 2));
      await run(4);
      expect(pond.hasMet(FrogId.sleepy), isTrue);
      expect(find.text('졸린 개구리를 데려왔어요'), findsOneWidget);

      await tester.tap(find.text('도감'));
      await run(.8);
      expect(find.text('졸린 개구리'), findsOneWidget);
      expect(find.text('아직 모르는 개구리'), findsWidgets);
      await tester.tap(find.text('졸린 개구리'));
      await run(.6);
      expect(find.textContaining(keepWords('처음 만남')), findsOneWidget);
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
    final pond = PondController(store: MemoryStore(), clock: () => now);
    await pond.load();
    await tester.pumpWidget(FrogWorldApp(pond: pond, roam: false, fixedHour: 12));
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
      bringUntil(pond, count, (d) => now = now.add(d));
      await settle();
    }

    await skipTo(11);
    final bush = scene.toScreen(scene.bushOf(0) - const Offset(0, 20));
    now = now.add(const Duration(days: 9));
    await settle();
    await tester.tapAt(bush);
    await settle();
    await tester.tap(find.textContaining('내고 데려오기'));
    await settle();
    now = now.add(const Duration(seconds: 2));
    await settle();
    await settle();
    await tester.tap(find.text('물방울 개구리를 데려왔어요'));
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
    final pond = PondController(store: MemoryStore());
    await pond.load();
    await tester.pumpWidget(FrogWorldApp(pond: pond, roam: false, fixedHour: 12));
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
    final pond = PondController(store: MemoryStore(), clock: () => now);
    await pond.load();
    // 졸린 개구리와 연잎 개구리까지만: 벌어질 수 있는 사건은 하나뿐이다.
    bringUntil(pond, 3, (d) => now = now.add(d));
    Future<void> run(double seconds) async {
      for (var i = 0; i < seconds * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    final only = incidentOf(IncidentId.leafBlanket);
    expect(incidents.where(pond.canHappen), [only]);
    await tester.pumpWidget(FrogWorldApp(pond: pond, roam: false, fixedHour: 12));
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
    expect(find.text('목격담  1 / 24'), findsOneWidget);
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
    final pond = PondController(store: MemoryStore());
    await pond.load();
    final app = FrogWorldApp(pond: pond, roam: false, fixedHour: 23);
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

  group('꾸미기와 친해지기', () {
    late DateTime now;
    late PondController pond;
    Future<void> open(WidgetTester tester, {int frogs = 5, int tales = 1}) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      now = DateTime(2026, 1, 1, 12);
      pond = PondController(store: MemoryStore(), clock: () => now);
      await pond.load();
      bringUntil(pond, frogs, (d) => now = now.add(d));
      // 선물이 있으면 그 연못부터 보여 주므로 미리 열어 둔다.
      for (final g in pond.gifts) {
        pond.openGift(g);
      }
      for (var i = 0; i < tales; i++) {
        pond.witness(IncidentId.values[i]);
      }
      await tester.pumpWidget(FrogWorldApp(pond: pond, roam: false, fixedHour: 12));
      await tester.pump(const Duration(milliseconds: 100));
    }

    Future<void> run(WidgetTester tester, double seconds) async {
      for (var i = 0; i < seconds * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('해먹을 끌어다 놓으면 졸린 개구리가 이사 온다', (tester) async {
      await open(tester);
      await tester.tap(find.bySemanticsLabel('연못 꾸미기'));
      await run(tester, .6);
      expect(find.text('해먹'), findsOneWidget);
      expect(find.text('미끄럼틀'), findsNothing);
      await tester.tap(find.text('놓기'));
      await run(tester, 3);
      // 마지막에 온 꼬마의 연못(둘째 쪽)을 보고 있었다.
      final scene = Scene(const Size(390, 844), 1);
      // 남의 자리 위로 끌면 놓을 수 없다.
      final kid = scene.seatOf(FrogId.kid) - Offset(scene.w + 0.0, 0);
      await tester.tapAt(scene.toScreen(kid));
      await tester.pump();
      expect(find.textContaining(keepWords('비좁아요')), findsOneWidget);
      final free = scene.freeSpotOn(1)! - Offset(scene.w + 0.0, 0);
      await tester.tapAt(scene.toScreen(free));
      await tester.pump();
      await tester.tap(find.text('여기 놓기'));
      await run(tester, .3);
      expect(pond.decor.keys, [DecorId.hammock]);
      expect(find.text(keepWords('여기 내 자리 할래!')), findsOneWidget);

      // 치우면 돌아간다.
      await tester.tap(find.bySemanticsLabel('연못 꾸미기'));
      await run(tester, .6);
      await tester.tap(find.text('치우기'));
      await run(tester, .3);
      expect(pond.decor, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('날벌레를 주고, 하트 세 개면 별명을 짓는다', (tester) async {
      await open(tester, frogs: 1, tales: 0);
      final scene = Scene(const Size(390, 844), 1);
      final tree =
          scene.toScreen(scene.spotOf(FrogId.tree) - const Offset(0, 6));
      await tester.tapAt(tree);
      await tester.pump();
      expect(find.textContaining('주기'), findsNothing);
      for (var i = 0; i < 7; i++) {
        pond.catchSnack();
      }
      await run(tester, 3);
      await tester.tapAt(tree);
      await tester.pump();
      await tester.tap(find.text('주기 7'));
      await run(tester, .3);
      expect((pond.snacks, pond.heartsOf(FrogId.tree)), (6, 1));
      for (var i = 0; i < 5; i++) {
        pond.feed(FrogId.tree);
      }
      expect(pond.heartsOf(FrogId.tree), nameHearts);

      await tester.tap(find.text('도감'));
      await run(tester, .6);
      await tester.tap(find.text('청개구리'));
      await run(tester, .6);
      await tester.ensureVisible(find.text('별명 짓기'));
      await run(tester, .3);
      await tester.tap(find.text('별명 짓기'));
      await run(tester, .5);
      await tester.enterText(find.byType(TextField), '초록이');
      await tester.tap(find.text('정하기'));
      await run(tester, .6);
      expect(pond.nameOf(FrogId.tree), '초록이');
      expect(find.text(keepWords('초록이')), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('개구리를 집어 짝 옆에 놓으면 사건이, 아니면 대화가 벌어진다', (tester) async {
    const size = Size(390, 844);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var now = DateTime(2026, 1, 1, 12);
    final pond = PondController(store: MemoryStore(), clock: () => now);
    await pond.load();
    // 이끼, 진흙, 조약돌까지 아홉 마리
    bringUntil(pond, 9, (d) => now = now.add(d));
    for (final g in pond.gifts) {
      pond.openGift(g);
    }
    await tester.pumpWidget(FrogWorldApp(pond: pond, roam: false, fixedHour: 12));
    Future<void> run(double seconds) async {
      for (var i = 0; i < seconds * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    final scene = Scene(size, 1);
    // 보고 있는 쪽에서의 화면 좌표
    Offset on(FrogId id, [Offset by = Offset.zero]) =>
        scene.toScreen(scene.spotOf(id) -
            Offset(scene.pageOf(id) * scene.w + 0.0, 9) +
            by);

    await run(.5);
    await tester.tap(find.bySemanticsLabel('이전 연못'));
    await run(2);

    // 1. 짝이 맞는 둘: 진흙을 이끼 옆으로
    var hand = await tester.startGesture(on(FrogId.mud));
    await run(.4);
    await hand.moveTo(on(FrogId.moss, const Offset(18, 6)));
    await run(.3);
    await hand.up();
    await run(3);
    expect(find.text(keepWords('선물이야. 받아!')), findsOneWidget);
    await run(13);
    expect(pond.witnessedAt(IncidentId.mudBall), isNotNull);

    // 2. 짝이 아닌 둘: 짧은 대화만 하고 돌아간다.
    final witnessed = pond.witnessed;
    hand = await tester.startGesture(on(FrogId.kid));
    await run(.4);
    await hand.moveTo(on(FrogId.mud, const Offset(-16, -6)));
    await run(.3);
    await hand.up();
    await run(.8);
    final first = chatOf(FrogId.kid, FrogId.mud).beats.first.text;
    expect(find.text(keepWords(first)), findsOneWidget);
    expect(pond.pairs, 2);
    await run(8);
    expect(pond.witnessed, witnessed);

    // 3. 화면 끝에 머물러 옆 연못으로: 꼬마를 조약돌 위에
    hand = await tester.startGesture(on(FrogId.kid));
    await run(.4);
    await hand.moveTo(const Offset(384, 500));
    await run(1);
    await hand.moveTo(on(FrogId.pebble, const Offset(4, -6)));
    await run(2);
    await hand.up();
    await run(3.2);
    expect(find.text(keepWords('이 돌 되게 폭신하다!')), findsOneWidget);
    await run(13);
    expect(pond.witnessedAt(IncidentId.stoneSeat), isNotNull);

    // 빈 물 위에 놓으면 혼자 있다가 돌아간다.
    await tester.longPressAt(on(FrogId.pebble));
    await run(7);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('다녀오면 선물이 놓여 있고, 열면 보물 상자에 들어간다', (tester) async {
    for (final size in const [Size(390, 844), Size(320, 568)]) {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var now = DateTime(2026, 1, 1, 12);
      final store = MemoryStore();
      final before = PondController(store: store, clock: () => now);
      await before.load();
      await before.save();
      now = now.add(const Duration(hours: 2));
      final pond = PondController(store: store, clock: () => now);
      await pond.load();
      expect(pond.gifts, [FrogId.tree]);
      await tester.pumpWidget(FrogWorldApp(pond: pond, roam: false, fixedHour: 12));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.textContaining(keepWords('놓여 있어요!')), findsOneWidget);

      final scene = Scene(size, 1);
      await tester.tapAt(scene
          .toScreen(scene.spotOf(FrogId.tree) + const Offset(19, 4 - 8)));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('네잎클로버'), findsOneWidget);
      expect(pond.gifts, isEmpty);
      await tester.tap(find.text('네잎클로버'));
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('도감'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('보물'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('보물 상자  1 / 30'), findsOneWidget);
      await tester.tap(find.text('네잎클로버'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining(keepWords('정성이다')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('물방울이 맺히면 눌러서 모으고, 고요해지면 알려 준다', (tester) async {
    const size = Size(390, 844);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var now = DateTime(2026, 1, 1, 12);
    final pond = PondController(store: MemoryStore(), clock: () => now);
    await pond.load();
    await tester.pumpWidget(FrogWorldApp(pond: pond, roam: false, fixedHour: 12));
    // 화면의 시계와 연못의 시계를 함께 돌린다.
    Future<void> watch(int seconds) async {
      for (var i = 0; i < seconds; i++) {
        now = now.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }
    }

    await watch(9);
    expect(find.textContaining(keepWords('맺혔어요!')), findsOneWidget);
    final scene = Scene(size, 1);
    final drop =
        scene.toScreen(scene.spotOf(FrogId.tree) - const Offset(0, 35));
    expect(pond.drops, 0);
    await tester.tapAt(drop);
    await tester.pump();
    expect(pond.drops, 1);
    await tester.tapAt(drop);
    expect(pond.drops, 1, reason: '한 번 모은 물방울은 사라진다');

    await tester.tapAt(scene.toScreen(scene.bushOf(0) - const Offset(0, 20)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('9개 모자라요'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pump(const Duration(milliseconds: 500));

    await watch(9 * 60);
    expect(pond.calm, 0);
    // 다른 알림과 겹칠 수 있으니, 고요해졌다는 표시가 뜰 때까지 본다.
    var waited = 0;
    while (find
            .textContaining(keepWords('잔잔한 연못이 됐어요'))
            .evaluate()
            .isEmpty &&
        find.bySemanticsLabel('고요함 1단계').evaluate().isEmpty) {
      await watch(1);
      expect(++waited, lessThan(80));
    }
    expect(pond.calm, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('화면 크기가 늦게 정해져도 시간이 멈추지 않는다', (tester) async {
    tester.view
      ..physicalSize = Size.zero
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var now = DateTime(2026, 1, 1, 12);
    final pond = PondController(store: MemoryStore(), clock: () => now);
    await pond.load();
    await tester.pumpWidget(FrogWorldApp(pond: pond, roam: false, fixedHour: 12));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pump(const Duration(milliseconds: 100));
    now = now.add(const Duration(days: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(pond.canBuy, isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}
