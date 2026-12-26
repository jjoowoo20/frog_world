import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/art/scenery.dart';
import 'package:frog_world/game/frog_catalog.dart';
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
