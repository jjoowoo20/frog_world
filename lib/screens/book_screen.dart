import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../art/frog_actor.dart';
import '../art/scenery.dart';
import '../game/frog_catalog.dart';
import '../game/pond_controller.dart';
import 'pixel_panel.dart';

/// 도감. 만난 개구리는 움직이고, 아직이면 그림자와 힌트만 보인다.
class BookScreen extends StatefulWidget {
  const BookScreen({super.key, required this.pond});

  final PondController pond;

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen>
    with SingleTickerProviderStateMixin {
  /// 도트답게 초당 12번만 바뀌는 시간.
  final _time = ValueNotifier(0.0);
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(
        (e) => _time.value = (e.inMilliseconds * 12 ~/ 1000) / 12)
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF8FD0D2),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: CustomScrollView(slivers: [
              SliverToBoxAdapter(child: _header(context)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                sliver: SliverGrid.builder(
                  gridDelegate:
                      const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    mainAxisExtent: 232,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                  ),
                  itemCount: frogCatalog.length,
                  itemBuilder: (_, i) => _entry(frogCatalog[i]),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 10, 20, 10),
        child: Row(children: [
          IconButton(
            tooltip: '연못으로 돌아가기',
            onPressed: () => Navigator.pop(context),
            icon: PixelIcon.back,
          ),
          const SizedBox(width: 4),
          const Expanded(
            child: Text('개구리 도감',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: inkColor,
                    fontSize: 22,
                    fontWeight: FontWeight.w800)),
          ),
          Text('${widget.pond.residents.length} / ${frogCatalog.length}마리',
              style: const TextStyle(
                  color: inkColor, fontSize: 14, fontWeight: FontWeight.w600)),
        ]),
      );

  Widget _entry(FrogSpec f) {
    final known = widget.pond.hasMet(f.id);
    return PixelPanel(
      color: known ? paperColor : const Color(0xFFC3E3E2),
      onTap: known ? () => _open(f) : null,
      child: Column(children: [
        Expanded(child: _portrait(f, known)),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
          child: Column(children: [
            Text(known ? f.name : '아직 모르는 개구리',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: inkColor,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(keepWords(known ? f.line : f.hint),
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: inkColor.withValues(alpha: .8),
                    fontSize: 12.5,
                    height: 1.35)),
          ]),
        ),
      ]),
    );
  }

  Widget _portrait(FrogSpec f, bool known) => RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _Portrait(
              f.id, known, _time, MediaQuery.devicePixelRatioOf(context)),
        ),
      );

  void _open(FrogSpec f) {
    final met = widget.pond.metAt(f.id)!;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: paperColor,
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const PixelBorder(step: 4),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(height: 220, child: _portrait(f, true)),
            const SizedBox(height: 12),
            Text(f.name,
                style: const TextStyle(
                    color: inkColor,
                    fontSize: 24,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(keepWords(f.line),
                textAlign: TextAlign.center,
                style: const TextStyle(color: inkColor, fontSize: 16)),
            const SizedBox(height: 14),
            Text(keepWords(f.habit),
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: inkColor.withValues(alpha: .85),
                    fontSize: 14.5,
                    height: 1.5)),
            const SizedBox(height: 18),
            Text('${f.rarity.label}  ·  ${met.month}월 ${met.day}일에 처음 만남',
                style: TextStyle(
                    color: inkColor.withValues(alpha: .75), fontSize: 13)),
          ]),
        ),
      ),
    );
  }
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
