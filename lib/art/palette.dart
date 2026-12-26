import 'dart:ui';

import '../game/frog_catalog.dart';

/// 하루 중 한 시각의 연못 색. 시각 사이는 부드럽게 섞인다.
class PondPalette {
  const PondPalette({
    required this.skyTop,
    required this.skyMid,
    required this.skyLow,
    required this.hillFar,
    required this.hillNear,
    required this.treeDark,
    required this.treeLight,
    required this.grassDark,
    required this.grassLight,
    required this.waterFar,
    required this.waterMid,
    required this.waterDeep,
    required this.glint,
    required this.tint,
    required this.night,
  });

  final Color skyTop, skyMid, skyLow;
  final Color hillFar, hillNear;
  final Color treeDark, treeLight;
  final Color grassDark, grassLight;
  final Color waterFar, waterMid, waterDeep;
  final Color glint;

  /// 개구리와 연잎처럼 움직이는 것들에 곱해지는 빛의 색.
  final Color tint;

  /// 0 낮, 1 밤.
  final double night;

  static const _night = PondPalette(
    skyTop: Color(0xFF1B2350),
    skyMid: Color(0xFF2C3A6E),
    skyLow: Color(0xFF4F6796),
    hillFar: Color(0xFF3C5283),
    hillNear: Color(0xFF2D4470),
    treeDark: Color(0xFF1C3350),
    treeLight: Color(0xFF35586E),
    grassDark: Color(0xFF213F55),
    grassLight: Color(0xFF3F6C70),
    waterFar: Color(0xFF4A6C98),
    waterMid: Color(0xFF31507F),
    waterDeep: Color(0xFF253E6A),
    glint: Color(0xFFCFE2FF),
    tint: Color(0xFF9AACDC),
    night: 1,
  );
  static const _dawn = PondPalette(
    skyTop: Color(0xFF8FA9D0),
    skyMid: Color(0xFFD6C3D6),
    skyLow: Color(0xFFFFE0CC),
    hillFar: Color(0xFFB5B8CF),
    hillNear: Color(0xFF8DA6AE),
    treeDark: Color(0xFF3D6461),
    treeLight: Color(0xFF93B48F),
    grassDark: Color(0xFF3C6A54),
    grassLight: Color(0xFFA3C083),
    waterFar: Color(0xFFDCD5D8),
    waterMid: Color(0xFF85B0B4),
    waterDeep: Color(0xFF42767F),
    glint: Color(0xFFFFF3E4),
    tint: Color(0xFFF0E4EA),
    night: .12,
  );
  static const _day = PondPalette(
    skyTop: Color(0xFF8CCBEA),
    skyMid: Color(0xFFB2E1F0),
    skyLow: Color(0xFFE6F6E4),
    hillFar: Color(0xFFB3DAD6),
    hillNear: Color(0xFF93C9B4),
    treeDark: Color(0xFF4F9468),
    treeLight: Color(0xFF93CB78),
    grassDark: Color(0xFF6BAA5C),
    grassLight: Color(0xFFA6D67E),
    waterFar: Color(0xFFB4E4DC),
    waterMid: Color(0xFF8FD0D2),
    waterDeep: Color(0xFF72BAC8),
    glint: Color(0xFFFFFFFF),
    tint: Color(0xFFFFFFFF),
    night: 0,
  );
  static const _sunset = PondPalette(
    skyTop: Color(0xFF6D6FA8),
    skyMid: Color(0xFFE99A8E),
    skyLow: Color(0xFFFFD795),
    hillFar: Color(0xFFC08D9E),
    hillNear: Color(0xFF8B7387),
    treeDark: Color(0xFF454A66),
    treeLight: Color(0xFFB08A72),
    grassDark: Color(0xFF3F5A48),
    grassLight: Color(0xFFCDB061),
    waterFar: Color(0xFFF9C594),
    waterMid: Color(0xFFB27F8B),
    waterDeep: Color(0xFF4A5678),
    glint: Color(0xFFFFEBC0),
    tint: Color(0xFFFFD9BE),
    night: .2,
  );

  static const _keys = <(double, PondPalette)>[
    (0, _night),
    (4.8, _night),
    (6.4, _dawn),
    (8.5, _day),
    (16.3, _day),
    (18.4, _sunset),
    (20.3, _night),
    (24, _night),
  ];

  /// [hour]는 0 이상 24 미만의 소수 시각.
  factory PondPalette.at(double hour) {
    for (var i = 0; i < _keys.length - 1; i++) {
      final (h0, a) = _keys[i];
      final (h1, b) = _keys[i + 1];
      if (hour >= h0 && hour <= h1) return _mix(a, b, (hour - h0) / (h1 - h0));
    }
    return _night;
  }

  /// 존마다 다른 풍경 색: 단풍 숲, 벚꽃 연못, 별빛 연못.
  PondPalette inZone(Rarity zone) {
    // 밤에는 물든 색도 함께 어두워진다.
    Color dye(Color from, int to, double amount) {
      final dim = 1 - night * .5;
      final c = Color(0xFF000000 | to);
      return Color.lerp(
          from,
          Color.from(
              alpha: 1,
              red: c.r * tint.r * dim,
              green: c.g * tint.g * dim,
              blue: c.b * tint.b * dim),
          amount)!;
    }

    PondPalette dyed(
            {required (int, int) tree,
            required (int, int) grass,
            required (int, int, int) water,
            required int hill,
            required double soak}) =>
        PondPalette(
          skyTop: skyTop,
          skyMid: skyMid,
          skyLow: skyLow,
          hillFar: dye(hillFar, hill, .3),
          hillNear: dye(hillNear, hill, .5),
          treeDark: dye(treeDark, tree.$1, .88),
          treeLight: dye(treeLight, tree.$2, .88),
          grassDark: dye(grassDark, grass.$1, .88),
          grassLight: dye(grassLight, grass.$2, .88),
          waterFar: dye(waterFar, water.$1, soak),
          waterMid: dye(waterMid, water.$2, soak),
          waterDeep: dye(waterDeep, water.$3, soak),
          glint: glint,
          tint: tint,
          night: night,
        );

    return switch (zone) {
      Rarity.common => this,
      Rarity.rare => dyed(
          tree: (0xB4583C, 0xF7B154),
          grass: (0xA88B4A, 0xE3C76A),
          water: (0xCFE3C4, 0x93C9B4, 0x6BA9A6),
          hill: 0xE0B48C,
          soak: .6),
      Rarity.epic => dyed(
          tree: (0xD87799, 0xFFCBDA),
          grass: (0x7DB07A, 0xC4E3A0),
          water: (0xF0DDEB, 0xB9C6E6, 0x8FAAD6),
          hill: 0xE7BBD2,
          soak: .75),
      Rarity.legend => dyed(
          tree: (0x403C82, 0x9A86DC),
          grass: (0x55509E, 0x9C92E6),
          water: (0xB7A8EA, 0x7C78CE, 0x5550A6),
          hill: 0x7F74C4,
          soak: .9),
    };
  }

  /// 색이 같은 시각끼리는 같은 값. 배경을 다시 그릴지 정하는 데 쓴다.
  static int stepOf(double hour) {
    if (hour <= 4.8 || hour >= 20.3) return -1;
    if (hour >= 8.5 && hour <= 16.3) return -2;
    return (hour * 30).floor();
  }

  static PondPalette _mix(PondPalette a, PondPalette b, double t) {
    Color m(Color x, Color y) => Color.lerp(x, y, t)!;
    return PondPalette(
      skyTop: m(a.skyTop, b.skyTop),
      skyMid: m(a.skyMid, b.skyMid),
      skyLow: m(a.skyLow, b.skyLow),
      hillFar: m(a.hillFar, b.hillFar),
      hillNear: m(a.hillNear, b.hillNear),
      treeDark: m(a.treeDark, b.treeDark),
      treeLight: m(a.treeLight, b.treeLight),
      grassDark: m(a.grassDark, b.grassDark),
      grassLight: m(a.grassLight, b.grassLight),
      waterFar: m(a.waterFar, b.waterFar),
      waterMid: m(a.waterMid, b.waterMid),
      waterDeep: m(a.waterDeep, b.waterDeep),
      glint: m(a.glint, b.glint),
      tint: m(a.tint, b.tint),
      night: a.night + (b.night - a.night) * t,
    );
  }
}
