import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/decor_art.dart';
import '../game/decor.dart';
import '../game/pond_controller.dart';
import 'pixel_panel.dart';

/// 소품 상자. 놓을 소품을 고르면 그 이름표를 돌려준다.
Future<DecorId?> showDecorBox(BuildContext context, PondController pond) =>
    showModalBottomSheet<DecorId>(
      context: context,
      isScrollControlled: true,
      backgroundColor: paperColor,
      constraints: BoxConstraints(
          maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .78),
      shape: const PixelBorder(step: 4),
      builder: (_) => SafeArea(
        child: ListenableBuilder(
          listenable: pond,
          builder: (context, _) => ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
            children: [
              const Text('연못 꾸미기',
                  style: TextStyle(
                      color: inkColor,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(keepWords('목격담을 모으면 소품이 생겨요. 놓아두면 단골이 이사 와서 써요.'),
                  style: TextStyle(
                      color: inkColor.withValues(alpha: .82),
                      fontSize: 13.5,
                      height: 1.4)),
              const SizedBox(height: 12),
              for (final d in decorCatalog)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _item(context, pond, d),
                ),
            ],
          ),
        ),
      ),
    );

Widget _item(BuildContext context, PondController pond, DecorSpec d) {
  final owned = pond.owns(d.id);
  final placed = pond.decor.containsKey(d.id);
  final met = pond.hasMet(d.regular);
  return PixelPanel(
    color: owned ? Colors.white : const Color(0xFFD5E3E1),
    padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
    child: Row(children: [
      SizedBox(
        width: 84,
        height: 72,
        child: CustomPaint(
            painter: _DecorIcon(
                d.id, owned, MediaQuery.devicePixelRatioOf(context))),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(owned ? d.name : '???',
              style: const TextStyle(
                  color: inkColor, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(
              keepWords(owned
                  ? d.line
                  : '목격담 ${d.tales}개를 모으면 생겨요 (${pond.witnessed}/${d.tales})'),
              style: TextStyle(
                  color: inkColor.withValues(alpha: .85),
                  fontSize: 13,
                  height: 1.35)),
          if (owned) ...[
            const SizedBox(height: 2),
            Text(keepWords('단골: ${met ? pond.nameOf(d.regular) : '아직 못 만난 개구리'}'),
                style: TextStyle(
                    color: inkColor.withValues(alpha: .75), fontSize: 12)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              PixelButton(placed ? '옮기기' : '놓기',
                  onTap: () => Navigator.pop(context, d.id)),
              if (placed)
                PixelButton('치우기',
                    quiet: true, onTap: () => pond.putAway(d.id)),
            ]),
          ],
        ]),
      ),
    ]),
  );
}

class _DecorIcon extends CustomPainter {
  const _DecorIcon(this.id, this.owned, this.ratio);

  final DecorId id;
  final bool owned;
  final double ratio;

  @override
  void paint(Canvas c, Size size) {
    final cell =
        math.max(1, (size.width / 68 * ratio).floor()) / ratio;
    c.save();
    c.clipRect(Offset.zero & size);
    c.translate((size.width / 2 * ratio).round() / ratio,
        (size.height * .82 * ratio).round() / ratio);
    c.scale(cell);
    if (!owned) {
      c.saveLayer(
          null,
          Paint()
            ..colorFilter =
                const ColorFilter.mode(Color(0xFF7E9FA4), BlendMode.srcIn));
    }
    paintDecorBack(c, id, 0, 0, 1);
    paintDecorFront(c, id, 0, 0, 1);
    if (!owned) c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(_DecorIcon old) => old.id != id || old.owned != owned;
}
