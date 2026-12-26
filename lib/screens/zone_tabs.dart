import 'package:flutter/material.dart';

import '../game/frog_catalog.dart';
import 'pixel_panel.dart';

const zoneColors = {
  Rarity.common: Color(0xFFCDE8A6),
  Rarity.rare: Color(0xFFFBD08A),
  Rarity.epic: Color(0xFFFFCAD9),
  Rarity.legend: Color(0xFFCFC3F7),
};

/// 희귀도별 존을 오가는 탭. 연못과 도감이 같은 것을 쓴다.
class ZoneTabs extends StatelessWidget {
  const ZoneTabs(
      {super.key,
      required this.current,
      required this.isOpen,
      required this.onSelect});

  final Rarity current;
  final bool Function(Rarity zone) isOpen;
  final ValueChanged<Rarity> onSelect;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final zone in Rarity.values)
            Flexible(
              child: Semantics(
                button: true,
                selected: zone == current,
                label: isOpen(zone) ? '${zone.label} 존' : '${zone.label} 존, 잠김',
                excludeSemantics: true,
                onTap: () => onSelect(zone),
                // 보이는 탭보다 눌리는 자리를 넉넉하게.
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect(zone),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
                    child: PixelPanel(
                      color: zone == current
                          ? zoneColors[zone]!
                          : isOpen(zone)
                              ? paperColor
                              : const Color(0xFFC9D6D4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 8),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (!isOpen(zone)) ...[
                          PixelIcon.lock,
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(zone.label,
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                  color: inkColor.withValues(
                                      alpha: zone == current ? 1 : .75),
                                  fontSize: 14,
                                  fontWeight: zone == current
                                      ? FontWeight.w800
                                      : FontWeight.w600)),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
}

/// 잠긴 존을 여는 방법.
String howToOpen(Rarity zone) {
  final before = Rarity.values[zone.index - 1];
  return '${before.label} 개구리를 모두 만나면 열려요';
}
