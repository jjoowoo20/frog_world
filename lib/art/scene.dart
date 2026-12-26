import 'dart:math' as math;
import 'dart:ui';

import '../game/frog_catalog.dart';

/// 연못 한 페이지: 어느 존이고 누가 앉는지.
typedef PondPage = ({Rarity zone, List<FrogId> frogs});

/// 화면을 도트 칸으로 나눈 장면.
///
/// 한 칸은 언제나 실제 화면 픽셀의 정수 배라 도트가 뭉개지지 않는다.
/// 연못은 화면 하나 폭의 페이지가 옆으로 이어진 모양이고, 희귀도별 존 순서로
/// 놓인다. 넓은 창은 한 페이지에 개구리 무리가 여럿 든다.
class Scene {
  factory Scene(Size size, double pixelRatio) {
    final byHeight = (size.height * pixelRatio / 270).round();
    final byWidth = (size.width * pixelRatio / 122).floor();
    final cell = math.max(1, math.min(byHeight, byWidth)) / pixelRatio;
    return Scene._(
        cell, (size.width / cell).ceil(), (size.height / cell).ceil());
  }

  Scene._(this.cell, this.w, this.h) : groups = math.max(1, w ~/ 150) {
    for (final zone in Rarity.values) {
      final all = [for (final f in frogsIn(zone)) f.id];
      final count = (all.length / (5 * groups)).ceil();
      for (var i = 0; i < count; i++) {
        final frogs = all.sublist(
            _share(all.length, count, i), _share(all.length, count, i + 1));
        _seat(pages.length, frogs);
        pages.add((zone: zone, frogs: frogs));
      }
    }
  }

  /// 한 칸의 논리 픽셀 크기.
  final double cell;

  /// 한 페이지의 폭과 높이.
  final int w, h;

  /// 한 페이지에 드는 무리 수.
  final int groups;

  final List<PondPage> pages = [];
  final Map<FrogId, Offset> _spots = {};
  final Map<FrogId, int> _pageOf = {};

  int get cx => w ~/ 2;
  int get shore => (h * .345).round();

  double get _groupW => w / groups;
  double get _spread => (_groupW / 125).clamp(1, 1.9);

  /// [total]을 [parts]로 고르게 나눌 때 [i]번째 몫이 시작하는 곳. 앞쪽이 더 많다.
  static int _share(int total, int parts, int i) =>
      (total * i / parts).ceil();

  /// 무리의 머릿수마다 돌려 쓰는 자리 배치. (가운데에서 옆으로, 높이 비율)
  static const _layouts = {
    1: [
      [(-2, .63)],
      [(4, .58)],
    ],
    2: [
      [(-28, .55), (24, .69)],
    ],
    3: [
      [(-30, .54), (31, .6), (-14, .755)],
      [(29, .53), (-31, .61), (8, .735)],
    ],
    4: [
      [(-9, .655), (34, .53), (-34, .5), (-32, .82)],
      [(-32, .5), (30, .54), (-8, .65), (34, .755)],
      [(34, .5), (-33, .56), (14, .64), (-22, .78)],
    ],
    5: [
      [(-9, .655), (34, .53), (-34, .492), (36, .74), (-36, .845)],
      [(36, .5), (-34, .535), (3, .605), (38, .73), (-30, .8)],
    ],
  };

  void _seat(int page, List<FrogId> frogs) {
    for (var g = 0; g < groups; g++) {
      final from = _share(frogs.length, groups, g);
      final to = _share(frogs.length, groups, g + 1);
      if (from == to) continue;
      final options = _layouts[to - from]!;
      final layout = options[(page + g) % options.length];
      for (var i = from; i < to; i++) {
        final (x, y) = layout[i - from];
        _pageOf[frogs[i]] = page;
        _spots[frogs[i]] = Offset(
            (page * w + (g + .5) * _groupW + x * _spread).roundToDouble(),
            (h * y).roundToDouble());
      }
    }
  }

  int pageOf(FrogId id) => _pageOf[id]!;

  /// 존의 첫 페이지.
  int firstPageOf(Rarity zone) => pages.indexWhere((p) => p.zone == zone);

  /// 개구리가 앉는 자리(발밑). 첫 페이지 왼쪽 위가 원점.
  Offset spotOf(FrogId id) => _spots[id]!;

  /// 놀러 온 개구리가 연잎을 대는 자리. 주인 가까이, 남의 자리는 피해서.
  /// [taken]은 이미 다른 손님이 차지한 곳.
  Offset visitSpot(FrogId host, [List<Offset> taken = const []]) {
    final page = pageOf(host), home = spotOf(host), bush = bushOf(page);
    final seats = [for (final id in pages[page].frogs) spotOf(id), ...taken];
    var best = home, bestScore = double.negativeInfinity;
    for (var x = page * w + 24.0; x <= (page + 1) * w - 24; x += 4) {
      for (var y = (h * .5).roundToDouble(); y <= h * .84; y += 4) {
        final at = Offset(x, y);
        if ((x - bush.dx).abs() < 52 && y > bush.dy - 34) continue;
        // 세로로는 서른 칸쯤만 떨어져도 겹치지 않는다.
        double gap(Offset o) =>
            math.sqrt(math.pow((x - o.dx) / 42, 2) + math.pow((y - o.dy) / 30, 2));
        final room = seats.map(gap).reduce(math.min);
        final score = math.min(room, 1.05) * 100 - (at - home).distance * .35;
        if (score > bestScore) {
          best = at;
          bestScore = score;
        }
      }
    }
    return best;
  }

  /// 페이지마다 하나씩 있는 풀숲의 밑동 가운데.
  Offset bushOf(int page) => Offset(
      page * w +
          math
              .min(w - 29, (groups - .5) * _groupW + 34 * _spread)
              .roundToDouble(),
      h - 5);

  Offset toCell(Offset screen) => screen / cell;
  Offset toScreen(Offset at) => at * cell;
}
