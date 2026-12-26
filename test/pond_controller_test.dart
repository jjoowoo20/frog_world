import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/art/scenery.dart';
import 'package:frog_world/art/scene.dart';
import 'package:frog_world/game/decor.dart';
import 'package:frog_world/game/friendship.dart';
import 'package:frog_world/game/frog_catalog.dart';
import 'package:frog_world/game/incidents.dart';
import 'package:frog_world/game/settings.dart';
import 'package:frog_world/game/weather.dart';
import 'package:frog_world/game/pond_controller.dart';

class MemoryStore implements PondStore {
  String? data;
  @override
  Future<String?> read() async => data;
  @override
  Future<void> write(String d) async => data = d;
}

void main() {
  late DateTime now;
  late MemoryStore store;
  PondController open() => PondController(store: store, clock: () => now);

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

  test('시간이 차기 전엔 못 맞이하고, 차면 정해진 순서로 온다', () async {
    final pond = open();
    await pond.load();
    for (final f in frogCatalog.skip(1)) {
      now = now.add(waitFor(f.id) - const Duration(seconds: 1));
      pond.tick();
      expect(pond.welcome(), isNull);
      now = now.add(const Duration(seconds: 1));
      pond.tick();
      expect(pond.welcome()?.id, f.id);
    }
    expect(pond.next, isNull);
    now = now.add(const Duration(days: 1));
    pond.tick();
    expect(pond.welcome(), isNull);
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

  test('대기 시간은 5분씩 길어진다', () {
    expect(
      [for (final f in frogCatalog) waitFor(f.id).inMinutes],
      [for (var i = 0; i < 30; i++) i * 5],
    );
  });

  test('남은 시간이 줄어들고, 다 오면 0, 모두 만나면 없다', () async {
    final pond = open();
    await pond.load();
    expect(clockText(pond.remaining!), '5:00');
    now = now.add(const Duration(seconds: 53));
    pond.tick();
    expect(clockText(pond.remaining!), '4:07');
    now = now.add(const Duration(hours: 1));
    pond.tick();
    expect(pond.remaining, Duration.zero);
    expect(clockText(const Duration(minutes: 145)), '2:25:00');
    while (pond.next != null) {
      pond.welcome();
      now = now.add(const Duration(hours: 3));
      pond.tick();
    }
    expect(pond.remaining, isNull);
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
      now = now.add(const Duration(hours: 3));
      pond.tick();
      pond.welcome();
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

  test('새 목격담은 다음 손님을 5분 앞당기지만, 넘치지는 않는다', () async {
    final pond = open();
    await pond.load();
    now = now.add(const Duration(minutes: 5));
    pond.tick();
    pond.welcome();
    expect(pond.remaining, const Duration(minutes: 10));
    pond.witness(IncidentId.wish);
    expect(pond.remaining, const Duration(minutes: 5));
    pond.witness(IncidentId.wish);
    expect(pond.remaining, const Duration(minutes: 5));
    pond.witness(IncidentId.leak);
    pond.witness(IncidentId.duet);
    expect(pond.remaining, Duration.zero);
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

  test('안 눌러도 도망가지 않고, 기다린 시간이 다음으로 넘어가지 않는다', () async {
    final pond = open();
    await pond.load();
    now = now.add(const Duration(hours: 5));
    pond.tick();
    expect(pond.welcome()?.id, FrogId.sleepy);
    pond.tick();
    expect(pond.approach, 0);
  });

  test('오래 껐다 켜도 한 마리만 와 있다', () async {
    await open().load();
    now = now.add(const Duration(days: 3));
    final pond = open();
    await pond.load();
    expect(pond.residents.length, 1);
    expect(pond.welcome()?.id, FrogId.sleepy);
    expect(pond.welcome(), isNull);
  });

  test('만난 개구리와 기다린 시간이 저장된다', () async {
    final a = open();
    await a.load();
    now = now.add(const Duration(minutes: 5));
    a.tick();
    a.welcome();
    now = now.add(const Duration(minutes: 5));
    a.tick();
    await a.save();
    final b = open();
    await b.load();
    expect(b.hasMet(FrogId.sleepy), isTrue);
    expect(b.approach, closeTo(.5, .001));
  });

  test('시계를 뒤로 돌려도, 저장이 깨져도 멈추지 않는다', () async {
    final a = open();
    await a.load();
    now = now.subtract(const Duration(days: 1));
    a.tick();
    expect(a.approach, 0);
    now = now.add(const Duration(minutes: 5));
    a.tick();
    expect(a.someoneWaiting, isTrue);
    store.data = '{깨짐';
    final b = open();
    await b.load();
    expect(b.residents.length, 1);
  });
}
