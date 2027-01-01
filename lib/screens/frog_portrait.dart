import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/frog_actor.dart';
import '../art/scenery.dart';
import '../game/frog_catalog.dart';

/// 연잎에 앉은 개구리. 아직 모르는 개구리는 그림자로 보인다.
class FrogPortrait extends StatelessWidget {
  const FrogPortrait(this.id,
      {super.key, required this.known, required this.time});

  final FrogId id;
  final bool known;
  final ValueNotifier<double> time;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _Portrait(
              id, known, time, MediaQuery.devicePixelRatioOf(context)),
        ),
      );
}

class _Portrait extends CustomPainter {
  _Portrait(this.id, this.known, this.time, this.ratio)
      : super(repaint: known ? time : null);

  final FrogId id;
  final bool known;
  final ValueNotifier<double> time;
  final double ratio;

  @override
  void paint(Canvas c, Size size) {
    // 칸 크기는 여기서도 화면 픽셀의 정수 배.
    final fit = math.min(size.width / 54, size.height / 45) * ratio;
    final cell = math.max(1, fit.floor()) / ratio;
    c.save();
    c.clipRect(Offset.zero & size);
    c.translate((size.width / 2 * ratio).round() / ratio,
        (size.height * .84 * ratio).round() / ratio);
    c.scale(cell);
    // 낚싯대가 오른쪽으로 길게 나와 왼쪽으로 당겨 앉힌다.
    if (id == FrogId.fishing) c.translate(-8, 0);
    if (id == FrogId.umbrella) c.translate(0, 3);
    final seat = specOf(id).seat;
    if (seat != Seat.cloud && !isSoaking(id)) paintPad(c, 0, -2, 20, 7);
    if (known) {
      paintFrog(c, id, time.value + id.index * 4);
    } else {
      c.saveLayer(
          null,
          Paint()
            ..colorFilter =
                const ColorFilter.mode(Color(0xFF4A7F8C), BlendMode.srcIn));
      paintFrog(c, id, .5);
      c.restore();
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Portrait old) =>
      old.known != known || old.id != id || old.ratio != ratio;
}
