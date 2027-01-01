import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/game/economy.dart';
import 'package:frog_world/game/frog_catalog.dart';
import 'package:frog_world/game/incidents.dart';
import 'package:frog_world/game/pond_controller.dart';

class _Memory implements PondStore {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String d) async {}
}

/// 실제 규칙을 5초씩 돌려, 개구리마다 걸린 분을 잰다.
/// [session]분마다 껐다 켜고, [pops]는 1분에 누르는 물방울 수.
/// [eager]면 6분마다 새 사건을 보고, 껐다 켤 때마다 선물도 연다.
Future<List<double>> _play(
    {required int session, double pops = 0, bool eager = false}) async {
  var now = DateTime(2026);
  final pond = PondController(store: _Memory(), clock: () => now);
  await pond.load();
  const step = Duration(seconds: 5);
  final waits = <double>[];
  var steps = 0, since = 0, owed = 0.0;
  while (pond.next != null) {
    now = now.add(step);
    pond.tick();
    steps++;
    since++;
    if (steps * 5 % (session * 60) == 0) {
      // 잠깐 껐다 켠다: 고요함만 처음으로 돌아간다.
      pond.leave();
      now = now.add(const Duration(minutes: 4));
      pond.comeBack();
      if (eager) [...pond.gifts].forEach(pond.openGift);
    }
    for (owed += pops / 12 / bubbleGap(pond.income); owed >= 1; owed--) {
      pond.popBubble();
    }
    if (eager && steps % 72 == 0) {
      for (final i in incidents) {
        if (pond.canHappen(i) && pond.witnessedAt(i.id) == null) {
          pond.witness(i.id);
          break;
        }
      }
    }
    pond.buy();
    if (pond.welcome() != null) {
      waits.add(since * 5 / 60);
      since = 0;
    }
  }
  return waits;
}

void main() {
  test('개구리 값은 뒤로 갈수록 비싸진다', () {
    final costs = [for (final f in frogCatalog.skip(1)) costOf(f.id)];
    for (var i = 1; i < costs.length; i++) {
      expect(costs[i], greaterThan(costs[i - 1]));
    }
    expect(costs.first, 10);
  });

  test('놀아 주고 받는 보너스 하나로는 개구리를 살 수 없다', () {
    var income = 0.0;
    for (final f in frogCatalog) {
      final cost = f.id.index == 0 ? null : costOf(f.id);
      if (cost != null) {
        for (final m in [newGiftMinutes, newTaleMinutes, passerMinutes]) {
          expect(treatWorth(m, income, cost), lessThanOrEqualTo(cost * .15));
        }
        // 물방울도 1분에 벌이의 배 가까이를 넘지 않는다.
        expect(bubbleWorth(income) * 60 / 29 / bubbleGap(income),
            lessThan(income * 1.1), reason: '$income');
      }
      income += dropsPerMinute[f.rarity]!;
    }
  });

  test('켜 두기만 하면 뒤로 갈수록 오래 걸리고, 놀아 주면 빨라진다', () async {
    final idle = await _play(session: 60);
    final playing = await _play(session: 60, pops: 1.3);
    double hours(List<double> w) => w.reduce((a, b) => a + b) / 60;
    String show(List<double> w) => w.map((m) => m.toStringAsFixed(0)).join(' ');
    // ignore: avoid_print
    print('켜 두기만 ${hours(idle).toStringAsFixed(1)}시간: ${show(idle)}\n'
        '물방울도 누름 ${hours(playing).toStringAsFixed(1)}시간: ${show(playing)}');

    // 세 마리씩 묶어 보면 언제나 앞보다 오래 걸린다.
    for (final waits in [idle, playing]) {
      double group(int i) => waits.sublist(i, i + 3).reduce((a, b) => a + b);
      for (var i = 0; i + 6 <= waits.length; i += 3) {
        expect(group(i + 3), greaterThan(group(i)));
      }
    }
    final eager = await _play(session: 60, pops: 2, eager: true);
    double first(List<double> w, int n) => hours(w.sublist(0, n));
    // ignore: avoid_print
    print('열심히 ${hours(eager).toStringAsFixed(1)}시간: ${show(eager)}');
    for (final (name, w) in [('켜 두기만', idle), ('열심히', eager)]) {
      // ignore: avoid_print
      print('$name: 다섯 마리 ${(first(w, 4) * 60).round()}분, '
          '일반 존 ${first(w, 11).toStringAsFixed(1)}시간');
    }
    expect(idle.first, closeTo(10, .5));
    // 열심히 놀아도 초반이 순식간에 끝나지 않는다.
    expect(first(eager, 4) * 60, greaterThan(35));
    expect(first(eager, 11), greaterThan(2.5));
    expect(hours(idle), inInclusiveRange(30, 45));
    expect(hours(playing), lessThan(hours(idle) * .75));
  });
}
