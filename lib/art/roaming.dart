import 'dart:math' as math;
import 'dart:ui';

import '../game/frog_catalog.dart';
import 'dots.dart';
import 'scene.dart';

/// 나들이 중인 개구리가 지금 하는 것.
enum Roam { leap, swim, float, sit }

/// 나들이의 한 토막.
class Leg {
  const Leg(this.kind, this.from, this.to, this.seconds,
      {this.bend, this.height = 0, this.intoWater = false});

  final Roam kind;
  final Offset from, to;
  final double seconds;

  /// 헤엄칠 때 휘어 가는 쪽.
  final Offset? bend;

  /// 뛸 때 떠오르는 높이.
  final double height;

  /// 뛰어서 물에 떨어지는지.
  final bool intoWater;

  Offset at(double k) {
    if (kind != Roam.swim) return Offset.lerp(from, to, k)!;
    // 발을 찰 때마다 쑥 나갔다가 느려진다.
    final n = math.max(1, (seconds / .9).round());
    final s = k - math.sin(k * n * math.pi * 2) / (n * math.pi * 2) * .75;
    final b = bend ?? Offset.lerp(from, to, .5)!;
    return Offset.lerp(Offset.lerp(from, b, s), Offset.lerp(b, to, s), s)!;
  }
}

/// 지금 모습. [ground]는 발밑이나 물에 잠긴 자리, [lift]는 떠오른 높이.
typedef RoamPose = ({Roam kind, Offset ground, double lift, int leg});

/// 개구리 한 마리가 제자리를 떠났다 돌아오기까지.
class Outing {
  Outing(this.id, this.born, this.legs, {this.perches = const {}, this.friend});

  final FrogId id;
  final double born;
  final List<Leg> legs;

  /// 잠깐씩 빌려 앉는 빈자리의 주인들.
  final Set<FrogId> perches;

  /// 만나러 간 친구.
  final FrogId? friend;

  /// 물결을 이미 일으킨 토막.
  int seen = -1;

  late final double length = legs.fold(0, (a, l) => a + l.seconds);

  bool isOver(double t) => t - born >= length;

  RoamPose poseAt(double t) {
    var age = math.max(0.0, t - born);
    for (var i = 0; i < legs.length; i++) {
      final l = legs[i];
      if (age < l.seconds || i == legs.length - 1) {
        final k = (age / l.seconds).clamp(0.0, 1.0);
        return (
          kind: l.kind,
          ground: l.at(k),
          lift: math.sin(k * math.pi) * l.height,
          leg: i,
        );
      }
      age -= l.seconds;
    }
    throw StateError('나들이에는 한 토막이라도 있어야 한다');
  }
}

/// 집을 떠나지 않는 개구리: 찻잔이나 얼음, 돌인 척이 곧 자리인 이들.
bool staysHome(FrogId id) =>
    const {Seat.cup, Seat.ice}.contains(specOf(id).seat) || id == FrogId.pebble;

Leg _leap(Offset from, Offset to, {bool intoWater = false}) {
  final d = (to - from).distance;
  return Leg(Roam.leap, from, to, .5 + d / 190,
      height: 13 + d * .2, intoWater: intoWater);
}

Leg _swim(Offset from, Offset bend, Offset to) {
  final d = (bend - from).distance + (to - bend).distance;
  return Leg(Roam.swim, from, to, math.max(1.2, d / 19), bend: bend);
}

/// 어디에 있든 곧장 집으로 폴짝.
Outing hurryHome(FrogId id, double t, Offset from, Offset home) =>
    Outing(id, t, [_leap(from, home)]);

/// 제자리에서 한 번 높이.
Outing bounce(FrogId id, double t, Offset home) =>
    Outing(id, t, [_bounce(home)]);

Leg _bounce(Offset at) => Leg(Roam.leap, at, at, .75, height: 17);

/// 헤엄칠 만한 물인지.
bool _isOpen(Scene s, int page, Offset at) {
  final x = at.dx - page * s.w, bush = s.bushOf(page);
  if (x < 15 || x > s.w - 15) return false;
  if (at.dy < s.h * .44 || at.dy > s.h * .88) return false;
  return (at.dx - bush.dx).abs() > 44 || at.dy < bush.dy - 34;
}

/// 가는 길이 남의 자리에서 얼마나 떨어져 있는지. 1이면 넉넉하다.
double _room(Scene s, int page, List<Leg> legs, Set<FrogId> skip) {
  final seats = [
    for (final id in s.pages[page].frogs) s.seatOf(id),
    ...s.decor.values,
  ];
  final own = [for (final id in skip) s.seatOf(id)];
  var room = 1.0;
  for (final l in legs) {
    if (l.kind != Roam.swim) continue;
    for (var k = 0.0; k <= 1; k += .1) {
      final at = l.at(k);
      if (!_isOpen(s, page, at)) return -1;
      for (final o in seats) {
        final wide = own.contains(o) ? .8 : 1.0;
        room = math.min(
            room,
            math.sqrt(math.pow((at.dx - o.dx) / (30 * wide), 2) +
                math.pow((at.dy - o.dy + 3) / (15 * wide), 2)));
      }
    }
  }
  return room;
}

/// 연잎 가장자리 바로 바깥의 물. [turn]은 어느 쪽인지(라디안).
Offset _edge(Offset home, double turn, [double far = 1]) =>
    home + Offset(math.cos(turn) * 31, math.sin(turn) * 16) * far + const Offset(0, 2);

/// 나들이 하나를 꾸민다. 갈 만한 데가 없으면 null.
///
/// [friends]는 만나러 갈 만한 개구리, [empty]는 지금 비어 있는 자리의 주인들.
Outing? planOuting(Scene s, FrogId id, double t, math.Random luck,
    {List<FrogId> friends = const [], List<FrogId> empty = const []}) {
  final home = s.spotOf(id), page = s.pageOf(id);
  final dice = luck.nextDouble();

  // 가까운 빈 연잎을 폴짝폴짝 돌아다닌다.
  List<FrogId> near(Offset from, Set<FrogId> been) => [
        for (final e in empty)
          if (!been.contains(e) && (s.seatOf(e) - from).distance < 84) e,
      ];
  // 혼자면 물에 더 자주 들어간다.
  if (dice < (friends.isEmpty ? .25 : .45) && near(home, const {}).isNotEmpty) {
    final legs = <Leg>[];
    final been = <FrogId>{};
    var at = home;
    for (var n = 1 + luck.nextInt(3); n > 0; n--) {
      final next = near(at, been);
      if (next.isEmpty) break;
      final e = next[luck.nextInt(next.length)];
      final there = s.seatOf(e);
      Leg rest() =>
          Leg(Roam.sit, there, there, 1.4 + luck.nextDouble() * 1.8);
      legs
        ..add(_leap(at, there))
        ..add(rest());
      if (luck.nextBool()) {
        legs
          ..add(_bounce(there))
          ..add(rest());
      }
      been.add(e);
      at = there;
    }
    legs.add(_leap(at, home));
    return Outing(id, t, legs, perches: been);
  }

  final friend = dice < .68 && friends.isNotEmpty
      ? friends[luck.nextInt(friends.length)]
      : null;
  double turn() => luck.nextDouble() * math.pi * 2;
  List<Leg>? best;
  var bestRoom = .45;
  for (var i = 0; i < 40; i++) {
    final out = _edge(home, turn()), back = _edge(home, turn());
    final stop = friend != null
        ? _edge(s.spotOf(friend), turn(), 1.25)
        : Offset((page + .1 + luck.nextDouble() * .8) * s.w,
            s.h * (.46 + luck.nextDouble() * .4));
    if ((stop - home).distance < 34) continue;
    Offset bend(Offset a, Offset b) =>
        Offset.lerp(a, b, .5)! +
        Offset((luck.nextDouble() - .5) * 50, (luck.nextDouble() - .5) * 44);
    final legs = [
      _leap(home, out, intoWater: true),
      _swim(out, bend(out, stop), stop),
      Leg(Roam.float, stop, stop, friend != null ? 4.5 : 2.5),
      _swim(stop, bend(stop, back), back),
      _leap(back, home),
    ];
    final room = _room(s, page, legs, {id, ?friend});
    if (room > bestRoom) {
      best = legs;
      bestRoom = room;
    }
  }
  return best == null ? null : Outing(id, t, best, friend: friend);
}

/// 헤엄친 자리에 남는 물살. [o]가 헤엄치는 중일 때만.
void paintWake(Canvas c, Outing o, double t) {
  final now = o.poseAt(t);
  if (now.kind != Roam.swim) return;
  for (var i = 1; i <= 5; i++) {
    final then = o.poseAt(t - i * .3);
    if (then.kind != Roam.swim || then.leg != now.leg) break;
    final w = 5 + i * 3, fade = .7 - i * .11;
    final x = then.ground.dx.round(), y = then.ground.dy.round();
    box(c, x - w, y - 1, 4, 1, 0xF2FFFB, fade);
    box(c, x + w - 4, y - 1, 4, 1, 0xF2FFFB, fade);
  }
}

/// 풍덩 튀는 물방울. [k]는 0..1.
void paintSplash(Canvas c, Offset at, double k) {
  for (var i = 0; i < 8; i++) {
    final side = (i - 3.5) / 3.5;
    final x = at.dx + side * (6 + k * 13);
    final y = at.dy -
        2 -
        math.sin(math.min(1.0, k * 1.1) * math.pi) *
            (13 - side.abs() * 6) *
            (.7 + hash(i) * .5);
    final big = i.isEven ? 2 : 1;
    box(c, x, y, big, big + 1, 0xF2FFFB, 1 - k * .6);
  }
}
