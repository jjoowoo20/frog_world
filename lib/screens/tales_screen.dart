import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/calm_art.dart';
import '../art/frog_actor.dart';
import '../art/scene.dart';
import '../game/decor.dart';
import '../game/economy.dart';
import '../game/frog_catalog.dart';
import '../game/incidents.dart';
import '../game/pond_controller.dart';
import 'pixel_panel.dart';

/// 목격담. 연못을 켜 두고 보다가 마주친 사건들이 적힌다.
class TalesScreen extends StatelessWidget {
  const TalesScreen({super.key, required this.pond});

  final PondController pond;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF8FD0D2),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
                children: [
                  Row(children: [
                    IconButton(
                      tooltip: '도감으로 돌아가기',
                      onPressed: () => Navigator.pop(context),
                      icon: PixelIcon.back,
                    ),
                    const SizedBox(width: 4),
                    Text('목격담  ${pond.witnessed} / ${incidents.length}',
                        style: const TextStyle(
                            color: inkColor,
                            fontSize: 22,
                            fontWeight: FontWeight.w800)),
                  ]),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
                    child: Text(
                        keepWords('가만히 보고 있으면 저절로 벌어져요. 단서를 보고 짝을 찾아 직접 붙여 놓을 수도 있어요. '
                            '지금까지 만나게 해 준 짝은 ${pond.pairs}쌍이에요.'),
                        style: TextStyle(
                            color: inkColor.withValues(alpha: .82),
                            fontSize: 14,
                            height: 1.4)),
                  ),
                  for (final i in incidents)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _tale(context, i),
                    ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 14, 12, 12),
                    child: Text('고요할 때 지나간 손님',
                        style: TextStyle(
                            color: inkColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w800)),
                  ),
                  for (final p in Passer.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _passer(context, p),
                    ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _passer(BuildContext context, Passer p) {
    final at = pond.sawPasser(p);
    return PixelPanel(
      color: at != null ? paperColor : const Color(0xFFC3E3E2),
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      child: Row(children: [
        SizedBox(
          width: 84,
          height: 62,
          child: CustomPaint(
              painter: _PasserIcon(
                  p, at != null, MediaQuery.devicePixelRatioOf(context))),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(at != null ? p.title : '아직 못 본 손님',
                  style: const TextStyle(
                      color: inkColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                  keepWords(at != null
                      ? '${p.tale} (${at.month}월 ${at.day}일)'
                      : '한 시간 넘게 켜 둔 아주 고요한 연못에만 온대요'),
                  style: TextStyle(
                      color: inkColor.withValues(alpha: .85),
                      fontSize: 13.5,
                      height: 1.4)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _tale(BuildContext context, Incident i) {
    final at = pond.witnessedAt(i.id);
    final ready = pond.canHappen(i);
    // 개구리는 다 있는데 소품만 없는 경우
    final wants = !ready && i.cast.every(pond.hasMet) ? i.decor : null;
    final (title, body) = at != null
        ? (i.title, i.tale)
        : ready
            ? ('아직 못 본 사건', '단서: ${i.hint}')
            : wants != null
                ? (
                    '소품이 필요한 사건',
                    pond.owns(wants)
                        ? '${decorOf(wants).name} 소품을 놓아두면 벌어질지도 몰라요'
                        : '아직 없는 소품에서 벌어지는 일이에요'
                  )
                : ('아직 일어날 수 없는 사건', '등장할 개구리를 다 만나지 못했어요');
    return PixelPanel(
      color: at != null ? paperColor : const Color(0xFFC3E3E2),
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      child: Row(children: [
        SizedBox(
          width: 84,
          height: 62,
          child: CustomPaint(
            painter: _Cast(
                [for (final id in i.cast) (id, pond.hasMet(id))],
                MediaQuery.devicePixelRatioOf(context)),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      color: inkColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(keepWords(body),
                  style: TextStyle(
                      color: inkColor.withValues(alpha: .85),
                      fontSize: 13.5,
                      height: 1.4)),
              if (at != null || ready) ...[
                const SizedBox(height: 6),
                Text(
                    at != null
                        ? '${at.month}월 ${at.day}일에 목격'
                        : '${specOf(i.host).rarity.label} 존 어딘가에서',
                    style: TextStyle(
                        color: inkColor.withValues(alpha: .75), fontSize: 12)),
              ],
            ],
          ),
        ),
      ]),
    );
  }
}

/// 등장한 개구리들의 얼굴. 못 만난 개구리는 그림자로.
class _Cast extends CustomPainter {
  const _Cast(this.cast, this.ratio);

  final List<(FrogId, bool)> cast;
  final double ratio;

  @override
  void paint(Canvas c, Size size) {
    final cell = math.max(1, (1.5 * ratio).round()) / ratio;
    final w = size.width / cell, h = size.height / cell;
    c.save();
    c.scale(cell);
    // 뒤에서부터 조금씩 어긋나게 겹친다.
    final n = cast.length;
    for (var i = 0; i < n; i++) {
      final (id, met) = cast[i];
      final k = n == 1 ? .5 : i / (n - 1);
      final at = Offset((16 + (w - 32) * (n > 2 && i.isOdd ? 1 - k : k)).roundToDouble(),
          ((h - 14) * k).roundToDouble());
      c.save();
      c.translate(at.dx, at.dy);
      if (!met) {
        c.saveLayer(
            null,
            Paint()
              ..colorFilter =
                  const ColorFilter.mode(Color(0xFF4A7F8C), BlendMode.srcIn));
      }
      paintPeekingHead(c, id, 1.5);
      if (!met) c.restore();
      c.restore();
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Cast old) => true;
}

class _PasserIcon extends CustomPainter {
  const _PasserIcon(this.p, this.seen, this.ratio);

  final Passer p;
  final bool seen;
  final double ratio;

  @override
  void paint(Canvas c, Size size) {
    final cell = math.max(1, (1.5 * ratio).round()) / ratio;
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(cell);
    if (!seen) {
      c.saveLayer(
          null,
          Paint()
            ..colorFilter =
                const ColorFilter.mode(Color(0xFF4A7F8C), BlendMode.srcIn));
    }
    // 손님이 연못에서 서는 자리를 그림 가운데로 끌어온다.
    final scene = Scene(const Size(390, 844), 1);
    final (x, y) = switch (p) {
      Passer.deer => (scene.w * .33 - 28, scene.shore - 36.0),
      Passer.heron => (scene.w * .72 - 26, scene.shore - 19.0),
      Passer.dragon => (4.0, scene.h * .63 - 20),
    };
    c.translate(-x.roundToDouble(), -y.roundToDouble());
    paintPasser(c, p, scene, p == Passer.dragon ? 7.4 : 10,
        under: p == Passer.dragon);
    if (!seen) c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(_PasserIcon old) => old.seen != seen;
}
