import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/art/scene.dart';
import 'package:frog_world/game/decor.dart';
import 'package:frog_world/game/economy.dart';
import 'package:frog_world/game/friendship.dart';
import 'package:frog_world/game/frog_catalog.dart';
import 'package:frog_world/game/incidents.dart';
import 'package:frog_world/game/meetings.dart';
import 'package:frog_world/game/settings.dart';
import 'package:frog_world/game/treasures.dart';
import 'package:frog_world/game/weather.dart';
import 'package:frog_world/game/pond_controller.dart';

import 'helpers.dart';

void main() {
  late DateTime now;
  late MemoryStore store;
  PondController open() => PondController(store: store, clock: () => now);

  void pass(Duration d) => now = now.add(d);

  /// 1초씩 똑딱이며 [d] 동안 켜 둔다.
  void watch(PondController pond, Duration d) {
    for (var i = 0; i < d.inSeconds; i++) {
      pass(const Duration(seconds: 1));
      pond.tick();
    }
  }

  setUp(() {
    now = DateTime(2026, 1, 1, 12);
    store = MemoryStore();
  });

  test('처음엔 청개구리 한 마리가 이미 있다', () async {
    final pond = open();
    await pond.load();
    expect(pond.residents.map((f) => f.id), [FrogId.tree]);
    expect(pond.someoneWaiting, isFalse);
  });

  test('물방울이 모여야 살 수 있고, 정해진 순서로 온다', () async {
    final pond = open();
    await pond.load();
    expect(pond.cost, 10);
    watch(pond, const Duration(minutes: 9, seconds: 58));
    expect(pond.canBuy, isFalse);
    expect(pond.buy(), isFalse);
    watch(pond, const Duration(seconds: 3));
    expect(pond.buy(), isTrue);
    expect(pond.drops, 0);
    expect(pond.buy(), isFalse, reason: '한 번에 한 장만');
    expect(pond.welcome(), isNull, reason: '아직 오는 중');
    watch(pond, const Duration(seconds: 8));
    expect(pond.welcome()?.id, FrogId.sleepy);

    for (final f in frogCatalog.skip(2)) {
      expect(bringOne(pond, pass)?.id, f.id);
    }
    expect(pond.next, isNull);
    expect((pond.cost, pond.untilEnough, pond.approach), (null, null, 0));
    expect(bringOne(pond, pass), isNull);
  });

  test('오래 켜 둘수록 고요해져서 물방울이 빨리 모인다', () async {
    final pond = open();
    await pond.load();
    bringUntil(pond, 12, pass);
    final gained = <int>[];
    for (final at in const [0, 10, 30, 60]) {
      watch(pond, Duration(minutes: at) - pond.open);
      expect(pond.calm, gained.length);
      final before = pond.drops;
      watch(pond, const Duration(minutes: 5));
      gained.add(pond.drops - before);
    }
    expect(gained, [60, 78, 96, 120]);

    // 잠깐 다녀오면 이어지고, 오래 비우면 처음부터.
    pond.leave();
    pass(const Duration(minutes: 2));
    pond.comeBack();
    expect(pond.calm, 3);
    pond.leave();
    pass(const Duration(minutes: 4));
    pond.comeBack();
    expect(pond.calm, 0);
  });

  test('꺼 둔 동안은 조금씩, 다음 개구리 값까지만 모인다', () async {
    final a = open();
    await a.load();
    bringUntil(a, 12, pass);
    a.takeAwayGain();
    final from = a.drops;
    a.leave();
    pass(const Duration(hours: 1));
    a.comeBack();
    // 12마리 × 60분 × 0.2
    expect(a.drops - from, 144);
    expect(a.takeAwayGain(), 144);
    expect(a.takeAwayGain(), 0);
    await a.save();
    pass(const Duration(days: 90));
    final b = open();
    await b.load();
    expect(b.drops, b.cost);
    expect(b.buy(), isTrue);
    expect(b.drops, 0);
  });

  test('비운 시간만큼 선물이 놓이고, 셋을 넘지 않고, 저장된다', () async {
    expect(treasures.keys.toSet(), FrogId.values.toSet());
    expect({for (final t in treasures.values) t.name}.length, 30);
    final a = open();
    await a.load();
    expect(a.gifts, isEmpty, reason: '처음 켰을 때는 없다');
    bringUntil(a, 12, pass);
    for (final g in a.gifts) {
      a.openGift(g);
    }
    for (final (away, count) in const [
      (Duration(minutes: 29), 0),
      (Duration(minutes: 31), 1),
      (Duration(hours: 5), 3),
      (Duration(days: 30), 3),
    ]) {
      a.leave();
      pass(away);
      a.comeBack();
      expect(a.gifts.length, count, reason: '$away');
    }
    await a.save();
    final b = open();
    await b.load();
    expect(b.gifts, a.gifts);
    final from = b.gifts.firstWhere((g) => b.treasureAt(g) == null);
    final before = b.drops;
    final got = b.openGift(from)!;
    // 10분 벌이는 120이지만 다음 개구리 값의 12%까지만.
    final most = (b.cost! * treatCap).round();
    expect(most, lessThan(120));
    expect((got.first, got.drops), (true, most));
    expect(b.drops - before, most);
    expect(b.openGift(from), isNull);
    expect(b.treasureAt(from), isNotNull);
    expect(b.gifts.length, 2);

    // 켜 둔 채 노트북을 덮었다 열어도 돌아온 순간 놓인다.
    for (final g in b.gifts) {
      b.openGift(g);
    }
    pass(const Duration(hours: 1));
    b.tick();
    expect(b.gifts.length, 1);

    // 오래 드나들면 만난 개구리의 보물을 모두 받는다.
    for (var i = 0; i < 120; i++) {
      b.leave();
      pass(const Duration(hours: 13));
      b.comeBack();
      for (final g in b.gifts) {
        b.openGift(g);
      }
    }
    expect(b.treasureCount, 12);
  });

  test('손으로 붙여 놓은 사건은 처음 볼 때만, 짝은 한 번만 번다', () async {
    final pond = open();
    await pond.load();
    bringUntil(pond, 12, pass);
    final from = pond.drops;
    expect(pond.introduce(FrogId.tree, FrogId.kid), 6);
    expect(pond.introduce(FrogId.kid, FrogId.tree), 0);
    expect(pond.witness(IncidentId.stoneSeat, byHand: true), isTrue);
    expect(pond.drops - from, 6 + 96);
    expect(pond.witness(IncidentId.stoneSeat, byHand: true), isFalse);
    expect(pond.drops - from, 6 + 96, reason: '되풀이해서 벌 수 없다');
    await pond.save();
    final again = open();
    await again.load();
    expect(again.pairs, 1);
    expect(again.introduce(FrogId.tree, FrogId.kid), 0);
  });

  test('모든 사건은 두 마리를 붙여 놓아 찾을 수 있고, 자리는 물 위에 있다', () {
    for (final i in incidents) {
      for (final a in i.cast) {
        for (final b in i.cast) {
          if (a != b) expect(storiesOf(a, b), contains(i));
        }
      }
    }
    for (final size in const [Size(390, 844), Size(320, 568), Size(1280, 720)]) {
      final scene = Scene(size, 1);
      for (var p = 0; p < scene.pages.length; p++) {
        for (final other in scene.pages[p].frogs) {
          final to = scene.spotOf(other);
          for (final hand in [to - const Offset(20, 9), to + const Offset(24, 6)]) {
            final at = scene.besideSpot(to, hand, p, FrogId.grandpa);
            expect(at.dx - p * scene.w, inInclusiveRange(10, scene.w - 10));
            expect((at - to).distance, greaterThan(17),
                reason: '$size $other');
          }
        }
      }
    }
  });

  test('놀아 주면 물방울을 더 번다', () async {
    final pond = open();
    await pond.load();
    bringUntil(pond, 12, pass);
    int gain(void Function() act) {
      final before = pond.drops;
      act();
      return pond.drops - before;
    }

    expect(pond.income, 12);
    expect(gain(pond.popBubble), 5);
    expect(gain(() => pond.witness(IncidentId.flyDuel)), 96);
    expect(gain(() => pond.witness(IncidentId.flyDuel)), 24);
    expect(gain(() => expect(pond.greetPasser(Passer.deer), isTrue)), 60);
    expect(pond.greetPasser(Passer.deer), isFalse);
    pond.catchSnack();
    expect(gain(() => pond.feed(FrogId.tree)), 6);
    // 하트 하나, 소품 하나만큼 더 번다.
    expect(pond.rateOf(FrogId.tree), closeTo(1 + heartBonus, 1e-9));
    pond.place(DecorId.hammock, (zone: Rarity.common, x: .4, y: .7));
    expect(pond.rateOf(FrogId.sleepy), closeTo(1 + decorBonus, 1e-9));
  });

  test('물방울이 없던 때의 저장은 기다린 만큼 물방울로 바뀐다', () async {
    // 세 번째 개구리(10분)를 5분 기다린 상태
    final at = now.millisecondsSinceEpoch;
    store.data = '{"met":{"tree":$at,"sleepy":$at},"waited":300000,"seen":$at}';
    final pond = open();
    await pond.load();
    expect(pond.next!.id, FrogId.lotus);
    expect(pond.drops, pond.cost! ~/ 2);
  });

  test('서른 종이 이넘과 같은 순서로 빠짐없이 있다', () {
    expect(frogCatalog.length, 30);
    expect([for (final f in frogCatalog) f.id], FrogId.values);
    expect({for (final f in frogCatalog) f.name}.length, 30);
    expect({for (final f in frogCatalog) ...f.talk}.length, 90);
    expect([for (final zone in Rarity.values) frogsIn(zone).length],
        [12, 9, 6, 3]);
    // 해금 순서는 일반부터 전설까지 존 순서를 따른다.
    final ranks = [for (final f in frogCatalog) f.rarity.index];
    expect(ranks, [...ranks]..sort());
  });

  test('한 존을 다 모아야 다음 존이 열린다', () async {
    final pond = open();
    await pond.load();
    while (pond.next != null) {
      final opened = [for (final z in Rarity.values) if (pond.isOpen(z)) z];
      // 열린 마지막 존에만 다음 손님이 온다.
      expect(pond.next!.rarity, opened.last);
      for (final z in opened.take(opened.length - 1)) {
        expect(pond.metIn(z), frogsIn(z).length);
      }
      bringOne(pond, pass);
    }
    expect(Rarity.values.every(pond.isOpen), isTrue);
  });

  test('사건 목록이 앞뒤가 맞는다', () {
    expect([for (final i in incidents) i.id], IncidentId.values);
    for (final i in incidents) {
      expect(i.cast.toSet().length, i.cast.length);
      expect(i.cast.length, greaterThan(1));
      final times = [for (final b in i.beats) b.at];
      expect(times, [...times]..sort());
      expect(times.first, greaterThanOrEqualTo(Incident.enter));
      expect(times.last, lessThan(i.length - Incident.leave));
      for (final b in i.beats) {
        expect(i.cast, contains(b.who));
      }
    }
  });

  test('놀러 온 개구리는 화면 안에서 남의 자리와 겹치지 않는다', () {
    for (final size in const [Size(390, 844), Size(320, 568), Size(1280, 720), Size(820, 1180)]) {
      final scene = Scene(size, 1);
      for (final i in incidents.where((i) => !i.onTop)) {
        final page = scene.pageOf(i.host);
        final taken = <Offset>[];
        for (final id in i.cast.skip(1)) {
          if (scene.pageOf(id) == page) continue;
          final at = scene.visitSpot(i.host, taken);
          expect(at.dx - page * scene.w, inInclusiveRange(20, scene.w - 20));
          for (final other in scene.pages[page].frogs) {
            final d = at - scene.spotOf(other);
            expect(d.dx.abs() >= 26 || d.dy.abs() >= 15, isTrue,
                reason: '$size ${i.id} $other $d');
          }
          taken.add(at);
        }
      }
    }
  });

  test('목격담은 처음 본 것만 적히고 저장된다', () async {
    final a = open();
    await a.load();
    expect(a.canHappen(incidentOf(IncidentId.flyDuel)), isFalse);
    expect(a.witness(IncidentId.leafBlanket), isTrue);
    expect(a.witness(IncidentId.leafBlanket), isFalse);
    final b = open();
    await b.load();
    expect(b.witnessedAt(IncidentId.leafBlanket), now);
    // 목격담이 없던 시절의 저장도 그대로 읽힌다.
    store.data = '{"met":{"tree":0,"sleepy":0},"waited":1000,"seen":0}';
    final c = open();
    await c.load();
    expect(c.residents.length, 2);
    expect(c.witnessed, 0);
  });

  test('소품, 날벌레, 별명이 저장된다', () async {
    final a = open();
    await a.load();
    const spot = (zone: Rarity.common, x: .4, y: .7);
    a.place(DecorId.hammock, spot);
    expect(a.decor, isEmpty, reason: '아직 얻지 못한 소품');
    a.witness(IncidentId.flyDuel);
    a.place(DecorId.hammock, spot);
    a.rename(FrogId.tree, '초록이');
    expect(a.nameOf(FrogId.tree), '청개구리', reason: '아직 덜 친하다');
    for (var i = 0; i < 40; i++) {
      a.catchSnack();
    }
    expect(a.snacks, PondController.maxSnacks);
    var grown = 0;
    for (var i = 0; i < 15; i++) {
      if (a.feed(FrogId.tree)) grown++;
    }
    expect((grown, a.heartsOf(FrogId.tree)), (5, 5));
    expect(a.talkOf(FrogId.tree).length, 4);
    a.rename(FrogId.tree, '  아주아주아주긴이름이다  ');
    final b = open();
    await b.load();
    expect(b.decor, {DecorId.hammock: spot});
    expect((b.snacks, b.fedTo(FrogId.tree)), (15, 15));
    expect(b.nameOf(FrogId.tree), '아주아주아주긴이');
    b.rename(FrogId.tree, '');
    expect(b.nameOf(FrogId.tree), '청개구리');
  });

  test('소품은 모든 연못에 놓을 데가 있고, 화면이 달라져도 물 위에 있다', () {
    expect([for (final d in decorCatalog) d.id], DecorId.values);
    expect(closeTalk.length, FrogId.values.length);
    const sizes = [Size(390, 844), Size(360, 800), Size(320, 568), Size(1280, 720), Size(820, 1180)];
    for (final size in sizes) {
      final scene = Scene(size, 1);
      for (var p = 0; p < scene.pages.length; p++) {
        final at = scene.freeSpotOn(p);
        expect(at, isNotNull, reason: '$size $p쪽');
        for (final other in sizes) {
          final o = Scene(other, 1)
            ..furnish({DecorId.lamp: scene.toSpot(at!)}, (_) => true);
          expect(o.canPlace(o.decor[DecorId.lamp]!, moving: DecorId.lamp),
              isTrue,
              reason: '$size → $other');
          expect(o.pages[o.pageOf(FrogId.book)].zone, scene.pages[p].zone);
        }
      }
    }
  });

  test('날씨는 세 시간 동안 같고, 눈은 겨울에만 온다', () {
    final seen = <Weather>{};
    for (var d = 0; d < 365; d++) {
      for (var h = 0; h < 24; h += 3) {
        final at = DateTime(2026, 1, 1 + d, h);
        final w = weatherAt(at);
        seen.add(w);
        expect(weatherAt(at.add(const Duration(hours: 2, minutes: 59))), w);
        final winter = at.month == 12 || at.month <= 2;
        expect(w, isNot(winter ? Weather.rain : Weather.snow));
      }
    }
    expect(seen, Weather.values.toSet());
  });

  test('설정이 저장된다', () async {
    final a = Settings(store);
    await a.load();
    expect((a.sound, a.awake), (true, true));
    a.sound = false;
    final b = Settings(store);
    await b.load();
    expect((b.sound, b.awake), (false, true));
  });

  test('산 개구리와 물방울이 저장되고, 온 개구리는 도망가지 않는다', () async {
    final a = open();
    await a.load();
    pass(const Duration(days: 1));
    a.tick();
    a.popBubble();
    expect(a.buy(), isTrue);
    await a.save();
    pass(const Duration(days: 3));
    final b = open();
    await b.load();
    expect(b.residents.length, 1);
    expect(b.someoneWaiting, isTrue);
    expect(b.welcome()?.id, FrogId.sleepy);
    expect(b.welcome(), isNull);
    b.greetPasser(Passer.heron);
    final c = open();
    await c.load();
    expect(c.hasMet(FrogId.sleepy), isTrue);
    expect(c.drops, b.drops);
    expect(c.sawPasser(Passer.heron), isNotNull);
  });

  test('시계를 뒤로 돌려도, 저장이 깨져도 멈추지 않는다', () async {
    final a = open();
    await a.load();
    now = now.subtract(const Duration(days: 1));
    a.tick();
    expect(a.approach, 0);
    watch(a, const Duration(minutes: 10, seconds: 1));
    expect(a.canBuy, isTrue);
    store.data = '{깨짐';
    final b = open();
    await b.load();
    expect(b.residents.length, 1);
  });
}
