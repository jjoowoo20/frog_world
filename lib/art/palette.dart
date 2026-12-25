import 'dart:ui';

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
    skyTop: Color(0xFF10193A),
    skyMid: Color(0xFF22335F),
    skyLow: Color(0xFF4A6288),
    hillFar: Color(0xFF344B72),
    hillNear: Color(0xFF223A57),
    treeDark: Color(0xFF0E2233),
    treeLight: Color(0xFF2C5560),
    grassDark: Color(0xFF112B33),
    grassLight: Color(0xFF356059),
    waterFar: Color(0xFF3A587A),
    waterMid: Color(0xFF1D3C58),
    waterDeep: Color(0xFF0F2540),
    glint: Color(0xFFCFE2FF),
    tint: Color(0xFF7F94C6),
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
    skyTop: Color(0xFF7CC3E6),
    skyMid: Color(0xFFB4E0EC),
    skyLow: Color(0xFFF0F7DF),
    hillFar: Color(0xFFA6CFD2),
    hillNear: Color(0xFF82B9A2),
    treeDark: Color(0xFF2F7258),
    treeLight: Color(0xFFA2CE6C),
    grassDark: Color(0xFF357A4B),
    grassLight: Color(0xFFB9DB6E),
    waterFar: Color(0xFFBFE6DC),
    waterMid: Color(0xFF5FB3AC),
    waterDeep: Color(0xFF2A7D85),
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
    treeDark: Color(0xFF3C4B55),
    treeLight: Color(0xFFC49A5C),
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
