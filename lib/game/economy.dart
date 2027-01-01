import 'dart:math' as math;

import 'frog_catalog.dart';

/// 물방울 살림의 모든 숫자. 밸런스를 고칠 때는 이 파일만 만지면 된다.
/// (`test/economy_test.dart`가 뒤로 갈수록 오래 걸리는지 모의로 돌려 본다)

/// 개구리 한 마리가 1분에 만드는 물방울. 귀할수록 많이 만든다.
const dropsPerMinute = {
  Rarity.common: 1,
  Rarity.rare: 2,
  Rarity.epic: 4,
  Rarity.legend: 8,
};

/// 등급이 오를수록 더 오래 기다리게 하는 배수.
const _patience = {
  Rarity.common: 1.0,
  Rarity.rare: 1.2,
  Rarity.epic: 1.5,
  Rarity.legend: 2.0,
};

/// 하트 하나마다, 그리고 제 소품을 쓰는 동안 더 버는 비율.
const heartBonus = .06, decorBonus = .5;

/// 꺼 둔 동안의 벌이. 다음 개구리 값까지만 쌓인다.
const awayShare = .2;

/// 놀아 줄 때 버는 양. 1분 벌이의 몇 배인지.
const newTaleMinutes = 8.0,
    oldTaleMinutes = 2.0,
    passerMinutes = 5.0,
    feedMinutes = .5,
    newGiftMinutes = 10.0,
    oldGiftMinutes = 4.0,
    newPairMinutes = .5,
    bubbleShare = .4;

/// 보너스 한 번으로 벌 수 있는 최대. 다음 개구리 값의 몇 배인지.
/// 초반에 사건이나 선물 하나로 개구리를 통째로 사 버리지 못하게 막는다.
const treatCap = .12;

/// 놀아 주고 버는 물방울. [minutes]분 벌이지만 값의 [treatCap]을 넘지 않는다.
int treatWorth(double minutes, double income, int? cost) {
  final n = income * minutes;
  return math.max(1, (cost == null ? n : math.min(n, cost * treatCap)).round());
}

/// 일반 개구리마다 걸리는 분. 첫 친구는 금방, 그다음부터 확 길어진다.
const _commonWait = [0, 10, 18, 27, 35, 42, 48, 53, 58, 62, 66, 70];

/// 아무 보너스 없이 켜 두기만 했을 때 이 개구리까지 걸리는 분.
/// 희귀부터는 5분씩 길어지고, 등급이 오르면 더 길어진다.
double patienceFor(FrogId id) => id.index < _commonWait.length
    ? _commonWait[id.index].toDouble()
    : 5 * id.index * _patience[specOf(id).rarity]!;

/// 개구리를 데려오는 값(물방울). 앞 개구리들이 모두 와 있을 때의 벌이로 매긴다.
int costOf(FrogId id) {
  final income = frogCatalog
      .take(id.index)
      .fold(0, (sum, f) => sum + dropsPerMinute[f.rarity]!);
  final raw = patienceFor(id) * income;
  final step = raw < 100
      ? 5
      : raw < 1000
          ? 10
          : raw < 5000
              ? 50
              : 100;
  return (raw / step).round() * step;
}

/// 물방울 하나를 눌렀을 때 버는 양.
int bubbleWorth(double income) => math.max(1, (income * bubbleShare).ceil());

/// 물방울이 맺히는 간격의 배수. 올림해서 더 준 만큼 드물게 맺힌다.
/// 벌이가 작은 초반일수록 차이가 크다.
double bubbleGap(double income) =>
    bubbleWorth(income) / (income * bubbleShare);

/// 켜 두는 동안 깊어지는 고요함.
class Calm {
  const Calm(this.after, this.gain, this.name, this.note);

  /// 이만큼 켜 두면 이 단계가 된다.
  final Duration after;

  /// 저절로 모이는 물방울의 배수.
  final double gain;
  final String name, note;
}

const calms = [
  Calm(Duration.zero, 1, '평소의 연못', '켜 두면 점점 고요해져요'),
  Calm(Duration(minutes: 10), 1.3, '잔잔한 연못', '물안개가 끼고 사건이 잦아져요'),
  Calm(Duration(minutes: 30), 1.6, '고요한 연못', '개구리들이 꾸벅꾸벅 졸아요'),
  Calm(Duration(hours: 1), 2, '아주 고요한 연못', '낯선 손님이 지나가기도 해요'),
];

int calmStage(Duration open) =>
    calms.lastIndexWhere((c) => open >= c.after);

/// 아주 고요할 때만 지나가는 손님.
enum Passer {
  deer('물 마시러 온 사슴', '한참을 마시고, 고개를 한 번 끄덕이고 갔다.'),
  heron('조용한 백로', '개구리들이 일제히 숨을 참았다. 백로는 하늘만 봤다.'),
  dragon('물속의 용', '비늘이 지나가는 데 한참 걸렸다. 다들 못 본 척했다.');

  const Passer(this.title, this.tale);
  final String title, tale;
}
