import 'dart:math' as math;
import 'dart:ui';

import '../game/frog_catalog.dart';

/// 화면을 도트 칸으로 나눈 장면.
///
/// 한 칸은 언제나 실제 화면 픽셀의 정수 배라 도트가 뭉개지지 않는다.
/// 연못은 화면 하나 폭의 [페이지]가 옆으로 이어진 모양이고,
/// 개구리는 다섯 마리씩 무리 지어 앉는다. 넓은 창은 한 페이지에 여러 무리가 든다.
class Scene {
  factory Scene(Size size, double pixelRatio) {
    final byHeight = (size.height * pixelRatio / 270).round();
    final byWidth = (size.width * pixelRatio / 122).floor();
    final cell = math.max(1, math.min(byHeight, byWidth)) / pixelRatio;
    return Scene._(
        cell, (size.width / cell).ceil(), (size.height / cell).ceil());
  }

  Scene._(this.cell, this.w, this.h) : groups = math.max(1, w ~/ 150);

  static const groupSize = 5;

  /// 한 칸의 논리 픽셀 크기.
  final double cell;

  /// 한 페이지의 폭과 높이.
  final int w, h;

  /// 한 페이지에 드는 무리 수.
  final int groups;

  int get cx => w ~/ 2;
  int get shore => (h * .345).round();

  double get _groupW => w / groups;
  double get _spread => (_groupW / 125).clamp(1, 1.9);

  /// 무리마다 돌려 쓰는 세 가지 자리 배치. (가운데에서 옆으로, 높이 비율)
  static const _layouts = [
    [(-9, .655), (34, .53), (-34, .492), (36, .74), (-36, .845)],
    [(36, .5), (-34, .535), (3, .605), (38, .73), (-30, .8)],
    [(-32, .5), (28, .53), (-6, .635), (38, .725), (-34, .8)],
  ];

  int pageOf(FrogId id) => id.index ~/ (groupSize * groups);

  int get allPages => pageOf(FrogId.values.last) + 1;

  /// 지금까지 열린 페이지 수. 다음 손님의 자리까지 보인다.
  int openPages(int residents) =>
      math.min(residents, FrogId.values.length - 1) ~/ (groupSize * groups) + 1;

  double _groupCenter(int group) => (group + .5) * _groupW;

  /// 개구리가 앉는 자리(발밑). 첫 페이지 왼쪽 위가 원점.
  Offset spotOf(FrogId id) {
    final group = id.index ~/ groupSize;
    final (x, y) = _layouts[group % _layouts.length][id.index % groupSize];
    return Offset((_groupCenter(group) + x * _spread).roundToDouble(),
        (h * y).roundToDouble());
  }

  /// 페이지마다 하나씩 있는 풀숲의 밑동 가운데.
  Offset bushOf(int page) => Offset(
      page * w +
          math
              .min(w - 29, _groupCenter(groups - 1) + 34 * _spread)
              .roundToDouble(),
      h - 5);

  Offset toCell(Offset screen) => screen / cell;
  Offset toScreen(Offset at) => at * cell;
}
