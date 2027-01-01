import 'dart:async';

import 'package:flutter/material.dart';

import '../game/economy.dart';
import '../game/frog_catalog.dart';
import '../game/pond_controller.dart';
import 'frog_portrait.dart';
import 'pixel_panel.dart';

/// 다음 개구리를 물방울로 사는 창. 사기로 하면 참을 돌려준다.
Future<bool> showShop(BuildContext context, PondController pond) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: paperColor,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const PixelBorder(step: 4),
      builder: (_) => SafeArea(child: _Shop(pond)),
    ) ??
    false;

/// 대략 걸리는 시간.
String about(Duration d) {
  final m = (d.inSeconds / 60).ceil();
  if (m <= 1) return '1분쯤';
  return m < 60
      ? '약 $m분'
      : m % 60 == 0
          ? '약 ${m ~/ 60}시간'
          : '약 ${m ~/ 60}시간 ${m % 60}분';
}

class _Shop extends StatefulWidget {
  const _Shop(this.pond);

  final PondController pond;

  @override
  State<_Shop> createState() => _ShopState();
}

class _ShopState extends State<_Shop> {
  final _still = ValueNotifier(0.0);

  /// 보고 있는 동안에도 물방울은 모인다.
  late final Timer _clock =
      Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _clock;
  }

  @override
  void dispose() {
    _clock.cancel();
    _still.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pond = widget.pond;
    final frog = pond.next;
    if (frog == null) return const SizedBox();
    final price = pond.cost!, have = pond.drops;
    final later = [
      for (final f in frogCatalog.skip(frog.id.index + 1).take(3)) costOf(f.id),
    ];
    Text line(String words, double size,
            {FontWeight weight = FontWeight.w400, double alpha = 1}) =>
        Text(keepWords(words),
            textAlign: TextAlign.center,
            style: TextStyle(
                color: inkColor.withValues(alpha: alpha),
                fontSize: size,
                height: 1.4,
                fontWeight: weight));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(26, 22, 26, 26),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        line('새 개구리 데려오기', 20, weight: FontWeight.w800),
        SizedBox(
            height: 150,
            child: FrogPortrait(frog.id, known: false, time: _still)),
        const SizedBox(height: 8),
        line('"${frog.hint}"', 14.5, alpha: .85),
        const SizedBox(height: 14),
        Row(mainAxisSize: MainAxisSize.min, children: [
          PixelIcon.drop,
          const SizedBox(width: 9),
          line('$price', 30, weight: FontWeight.w800),
        ]),
        const SizedBox(height: 2),
        line('가진 물방울 $have', 14, alpha: .85),
        const SizedBox(height: 16),
        PixelButton(pond.canBuy ? '$price개 내고 데려오기' : '${price - have}개 모자라요',
            onTap: pond.canBuy ? () => Navigator.pop(context, true) : null),
        if (!pond.canBuy) ...[
          const SizedBox(height: 9),
          line('켜 두면 ${about(pond.untilEnough!)} 뒤에 살 수 있어요. 놀아 주면 더 빨라요.', 13,
              alpha: .8),
        ],
        if (later.isNotEmpty) ...[
          const SizedBox(height: 14),
          line('그다음 값은 ${later.join(', ')}…', 12.5, alpha: .75),
        ],
      ]),
    );
  }
}
