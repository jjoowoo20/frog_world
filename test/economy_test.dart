import 'package:flutter_test/flutter_test.dart';
import 'package:frog_world/game/economy.dart';
import 'package:frog_world/game/frog_catalog.dart';
import 'package:frog_world/game/pond_controller.dart';

class _Memory implements PondStore {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String d) async {}
}

/// 실제 규칙을 5초씩 돌려, 개구리마다 걸린 분을 잰다.
/// [session]분마다 껐다 켜고, [pops]는 1분에 누르는 물방울 수.
Future<List<double>> _play({required int session, double pops = 0}) async {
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
    }
    for (owed += pops / 12; owed >= 1; owed--) {
      pond.popBubble();
    }
    pond.invite();
    if (pond.welcome() != null) {
      waits.add(since * 5 / 60);
      since = 0;
    }
  }
  return waits;
}

void main() {
  test('초대 비용은 뒤로 갈수록 비싸진다', () {
    final costs = [for (final f in frogCatalog.skip(1)) costOf(f.id)];
    for (var i = 1; i < costs.length; i++) {
      expect(costs[i], greaterThan(costs[i - 1]));
    }
    expect(costs.first, 5);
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
    expect(idle.first, closeTo(5, .5));
    expect(hours(idle), inInclusiveRange(30, 45));
    expect(hours(playing), lessThan(hours(idle) * .75));
  });
}
