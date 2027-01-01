import 'package:flutter/material.dart';

import '../art/dots.dart';

const inkColor = Color(0xFF000000 | ink);
const paperColor = Color(0xFFFFF9EC);

/// 한글이 단어 중간에서 줄바꿈되지 않게 글자 사이를 붙여 둔다.
String keepWords(String s) =>
    s.splitMapJoin(RegExp(r'\s'),
        onNonMatch: (w) => w.split('').join('\u2060'));

/// 모서리를 한 칸씩 깎은 도트 테두리.
class PixelBorder extends ShapeBorder {
  const PixelBorder({this.step = 3, this.color = inkColor});

  final double step;
  final Color color;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(step);

  Path _notched(Rect r, double cut) => Path()
    ..moveTo(r.left + cut, r.top)
    ..lineTo(r.right - cut, r.top)
    ..lineTo(r.right - cut, r.top + cut)
    ..lineTo(r.right, r.top + cut)
    ..lineTo(r.right, r.bottom - cut)
    ..lineTo(r.right - cut, r.bottom - cut)
    ..lineTo(r.right - cut, r.bottom)
    ..lineTo(r.left + cut, r.bottom)
    ..lineTo(r.left + cut, r.bottom - cut)
    ..lineTo(r.left, r.bottom - cut)
    ..lineTo(r.left, r.top + cut)
    ..lineTo(r.left + cut, r.top + cut)
    ..close();

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _notched(rect, step);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _notched(rect.deflate(step), step);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    // Path.combine은 웹에서 안쪽까지 칠해 버려서, 네모 여덟 개로 두른다.
    final p = Paint()
      ..color = color
      ..isAntiAlias = false;
    final r = rect, s = step;
    for (final edge in [
      Rect.fromLTWH(r.left + s, r.top, r.width - s * 2, s),
      Rect.fromLTWH(r.left + s, r.bottom - s, r.width - s * 2, s),
      Rect.fromLTWH(r.left, r.top + s, s, r.height - s * 2),
      Rect.fromLTWH(r.right - s, r.top + s, s, r.height - s * 2),
      Rect.fromLTWH(r.left + s, r.top + s, s, s),
      Rect.fromLTWH(r.right - s * 2, r.top + s, s, s),
      Rect.fromLTWH(r.left + s, r.bottom - s * 2, s, s),
      Rect.fromLTWH(r.right - s * 2, r.bottom - s * 2, s, s),
    ]) {
      canvas.drawRect(edge, p);
    }
  }

  @override
  ShapeBorder scale(double t) => PixelBorder(step: step * t, color: color);
}

class PixelPanel extends StatelessWidget {
  const PixelPanel({
    super.key,
    required this.child,
    this.color = paperColor,
    this.padding = EdgeInsets.zero,
    this.onTap,
  });

  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        shape: const PixelBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      );
}

/// 도트 그림 아이콘.
class PixelIcon extends StatelessWidget {
  const PixelIcon(this.name, this.art, this.colors, {super.key, this.dot = 2});

  static const book = PixelIcon('book', [
    '.####.####.',
    '#wwww#wwww#',
    '#wggw#wggw#',
    '#wwww#wwww#',
    '#wggw#wggw#',
    '#wwww#wwww#',
    '#rrrr#rrrr#',
    '.#########.',
  ], {'w': 0xFFFFFF, 'g': 0x7FBF62, 'r': 0xE0695A});

  static const back = PixelIcon('back', [
    '...#...',
    '..##...',
    '.######',
    '#######',
    '.######',
    '..##...',
    '...#...',
  ], {});

  static const gear = PixelIcon('gear', [
    '...##...',
    '.#.##.#.',
    '..####..',
    '###..###',
    '###..###',
    '..####..',
    '.#.##.#.',
    '...##...',
  ], {});

  static const lantern = PixelIcon('lantern', [
    '...##...',
    '..#..#..',
    '.######.',
    '#yyyyyy#',
    '#yyoyyy#',
    '#yooyyy#',
    '#yyyyyy#',
    '.######.',
  ], {'y': 0xF7DD85, 'o': 0xF07A3C});

  static const drop = PixelIcon('drop', [
    '....#....',
    '...#a#...',
    '..#aaa#..',
    '.#aaaaa#.',
    '#awwaaaa#',
    '#awaaaaa#',
    '#aaaaaaa#',
    '.#aaaaa#.',
    '..#####..',
  ], {'a': 0x8FD6F2, 'w': 0xFFFFFF}, dot: 3);

  static const heart = PixelIcon('heart', [
    '.##.##.',
    '#ff#ff#',
    '#fffff#',
    '#fffff#',
    '.#fff#.',
    '..#f#..',
    '...#...',
  ], {'f': 0xF27F9B});

  static const noHeart = PixelIcon('noheart', [
    '.##.##.',
    '#ff#ff#',
    '#fffff#',
    '#fffff#',
    '.#fff#.',
    '..#f#..',
    '...#...',
  ], {'f': 0xE3E3DA});

  static const fly = PixelIcon('fly', [
    '.ww.ww.',
    '.ww.ww.',
    '..###..',
    '.#w#w#.',
    '.#####.',
    '..###..',
  ], {'w': 0xBFD6E2});

  static const calm = PixelIcon('calm', [
    '....#....',
    '.#.#f#.#.',
    '#f#fwf#f#',
    '#ff#f#ff#',
    '.#ffyff#.',
    '..#####..',
  ], {'f': 0xFFB7CB, 'w': 0xFFE3EA, 'y': 0xF7DD85});

  static const notCalm = PixelIcon('notcalm', [
    '....#....',
    '.#.#f#.#.',
    '#f#fff#f#',
    '#ff#f#ff#',
    '.#fffff#.',
    '..#####..',
  ], {'f': 0xCFE0DF});

  static const lock = PixelIcon('lock', [
    '..###..',
    '.#...#.',
    '.#...#.',
    '#######',
    '#yyyyy#',
    '#yy#yy#',
    '#yyyyy#',
    '#######',
  ], {'y': 0xF7DD85});

  static const turn = PixelIcon('turn', [
    '....##.',
    '...#w#.',
    '..#ww#.',
    '.#www#.',
    '#wwww#.',
    '.#www#.',
    '..#ww#.',
    '...#w#.',
    '....##.',
  ], {'w': 0xFFF9EC}, dot: 3);

  final String name;
  final List<String> art;
  final Map<String, int> colors;
  final double dot;

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size(art.first.length * dot, art.length * dot),
      painter: _IconPainter(this));
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.icon);

  final PixelIcon icon;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(icon.dot);
    Sprite.art(('icon', icon.name), icon.art, icon.colors).draw(canvas, 0, 0);
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.icon.name != icon.name;
}

/// 새로 적힌 목격담이 있다는 작은 표시.
class FreshDot extends StatelessWidget {
  const FreshDot({super.key, this.label = '새 목격담'});

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        child: Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(left: 7),
          color: const Color(0xFFE0695A),
        ),
      );
}

class PixelButton extends StatelessWidget {
  const PixelButton(this.label,
      {super.key, required this.onTap, this.icon, this.quiet = false});

  final String label;
  final VoidCallback? onTap;
  final PixelIcon? icon;

  /// 덜 중요한 쪽.
  final bool quiet;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: PixelPanel(
          onTap: onTap,
          color: onTap == null
              ? const Color(0xFFD9DDD8)
              : quiet
                  ? paperColor
                  : const Color(0xFFCDE8A6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[icon!, const SizedBox(width: 7)],
            Text(label,
                style: TextStyle(
                    color: inkColor.withValues(alpha: onTap == null ? .6 : 1),
                    fontSize: 14,
                    fontWeight: FontWeight.w800)),
          ]),
        ),
      );
}
