import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/treasure_art.dart';
import '../game/frog_catalog.dart';
import '../game/pond_controller.dart';
import '../game/treasures.dart';
import 'pixel_panel.dart';
import 'zone_tabs.dart';

/// 보물 상자. 개구리들이 두고 간 선물이 모인다.
class TreasureScreen extends StatelessWidget {
  const TreasureScreen({super.key, required this.pond});

  final PondController pond;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF8FD0D2),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: CustomScrollView(slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            IconButton(
                              tooltip: '도감으로 돌아가기',
                              onPressed: () => Navigator.pop(context),
                              icon: PixelIcon.back,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                  '보물 상자  ${pond.treasureCount} / ${treasures.length}',
                                  style: const TextStyle(
                                      color: inkColor,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800)),
                            ),
                          ]),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                            child: Text(
                                keepWords('연못을 쉬게 해 두면 그사이 개구리가 선물을 두고 가요.'),
                                style: TextStyle(
                                    color: inkColor.withValues(alpha: .82),
                                    fontSize: 14,
                                    height: 1.4)),
                          ),
                        ]),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 124,
                      mainAxisExtent: 118,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                    ),
                    itemCount: FrogId.values.length,
                    itemBuilder: (context, i) =>
                        _slot(context, FrogId.values[i]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );

  Widget _slot(BuildContext context, FrogId from) {
    final owned = pond.treasureAt(from) != null;
    return PixelPanel(
      color: owned ? paperColor : const Color(0xFFC3E3E2),
      onTap: owned ? () => _look(context, from) : null,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (owned)
          TreasureIcon(from, size: 54)
        else
          SizedBox(
            height: 54,
            child: Center(
              child: Text('?',
                  style: TextStyle(
                      color: inkColor.withValues(alpha: .6),
                      fontSize: 24,
                      fontWeight: FontWeight.w800)),
            ),
          ),
        const SizedBox(height: 7),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(owned ? treasures[from]!.name : '아직',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: inkColor.withValues(alpha: owned ? 1 : .75),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }

  void _look(BuildContext context, FrogId from) {
    final at = pond.treasureAt(from)!;
    final t = treasures[from]!;
    Text line(String words, double size,
            {FontWeight weight = FontWeight.w400, double alpha = 1}) =>
        Text(keepWords(words),
            textAlign: TextAlign.center,
            style: TextStyle(
                color: inkColor.withValues(alpha: alpha),
                fontSize: size,
                height: 1.45,
                fontWeight: weight));
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: paperColor,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const PixelBorder(step: 4),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 26, 28, 28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TreasureIcon(from, size: 110),
            const SizedBox(height: 16),
            line(t.name, 21, weight: FontWeight.w800),
            const SizedBox(height: 8),
            line(t.line, 15),
            const SizedBox(height: 14),
            PixelPanel(
              color: zoneColors[specOf(from).rarity]!,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: line('${pond.nameOf(from)} · ${at.month}월 ${at.day}일', 13,
                  weight: FontWeight.w700),
            ),
          ]),
        ),
      ),
    );
  }
}

/// 선물 그림. 도트가 뭉개지지 않는 가장 큰 크기로 그린다.
class TreasureIcon extends StatelessWidget {
  const TreasureIcon(this.from, {super.key, required this.size});

  final FrogId from;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size.square(size),
      painter: _TreasurePainter(from, MediaQuery.devicePixelRatioOf(context)));
}

class _TreasurePainter extends CustomPainter {
  const _TreasurePainter(this.from, this.ratio);

  final FrogId from;
  final double ratio;

  @override
  void paint(Canvas c, Size size) {
    final cell = math.max(1, (size.width / 11 * ratio).floor()) / ratio;
    c.translate(((size.width - 11 * cell) / 2 * ratio).round() / ratio,
        ((size.height - 10 * cell) / 2 * ratio).round() / ratio);
    c.scale(cell);
    treasureSprite(from).draw(c, 0, 0);
  }

  @override
  bool shouldRepaint(_TreasurePainter old) =>
      old.from != from || old.ratio != ratio;
}
