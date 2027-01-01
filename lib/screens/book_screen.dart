import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../art/frog_actor.dart';
import '../art/scenery.dart';
import '../game/friendship.dart';
import '../game/frog_catalog.dart';
import '../game/pond_controller.dart';
import '../game/treasures.dart';
import 'pixel_panel.dart';
import 'tales_screen.dart';
import 'treasure_screen.dart';
import 'zone_tabs.dart';

/// 도감. 옆으로 밀면 희귀도가 바뀌고, 위아래로 밀면 더 보인다.
/// 만난 개구리는 움직이고, 아직이면 그림자와 힌트만 보인다.
class BookScreen extends StatefulWidget {
  const BookScreen(
      {super.key, required this.pond, this.zone = Rarity.common, this.fresh = false});

  final PondController pond;

  /// 처음 펼칠 희귀도.
  final Rarity zone;

  /// 아직 안 읽은 목격담이 있는지.
  final bool fresh;

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen>
    with SingleTickerProviderStateMixin {
  /// 도트답게 초당 12번만 바뀌는 시간.
  final _time = ValueNotifier(0.0);
  late final Ticker _ticker;
  late final _pages = PageController(initialPage: widget.zone.index);
  late Rarity _zone = widget.zone;
  late bool _fresh = widget.fresh;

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
    _pages.dispose();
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
            child: Column(children: [
              _header(context),
              ZoneTabs(
                current: _zone,
                isOpen: widget.pond.isOpen,
                onSelect: (zone) => _pages.animateToPage(zone.index,
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) =>
                      setState(() => _zone = Rarity.values[i]),
                  children: [for (final zone in Rarity.values) _shelf(zone)],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _shelf(Rarity zone) {
    if (!widget.pond.isOpen(zone)) {
      final before = Rarity.values[zone.index - 1];
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: PixelPanel(
            color: const Color(0xFFC3E3E2),
            padding: const EdgeInsets.fromLTRB(28, 26, 28, 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Transform.scale(
                  scale: 2,
                  child: const Padding(
                      padding: EdgeInsets.all(8), child: PixelIcon.lock)),
              const SizedBox(height: 18),
              Text('${zone.label} 존은 아직 잠겨 있어요',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: inkColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(
                  keepWords('${howToOpen(zone)} '
                      '(${widget.pond.metIn(before)}/${frogsIn(before).length})'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: inkColor.withValues(alpha: .8),
                      fontSize: 14,
                      height: 1.4)),
            ]),
          ),
        ),
      );
    }
    final frogs = frogsIn(zone);
    final met = widget.pond.metIn(zone);
    return CustomScrollView(
      key: PageStorageKey(zone),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 2),
            child: Text('${zone.label} 개구리  $met / ${frogs.length}',
                style: const TextStyle(
                    color: inkColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisExtent: 232,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
            ),
            itemCount: frogs.length,
            itemBuilder: (_, i) => _entry(frogs[i]),
          ),
        ),
      ],
    );
  }

  Widget _header(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 10, 14, 10),
        child: Row(children: [
          IconButton(
            tooltip: '연못으로 돌아가기',
            onPressed: () => Navigator.pop(context),
            icon: PixelIcon.back,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
                '도감  ${widget.pond.residents.length} / ${frogCatalog.length}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: inkColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w800)),
          ),
          PixelPanel(
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => TreasureScreen(pond: widget.pond))),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: const Text('보물',
                style: TextStyle(
                    color: inkColor,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 7),
          PixelPanel(
            onTap: () {
              setState(() => _fresh = false);
              Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => TalesScreen(pond: widget.pond)));
            },
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Text('목격담',
                  style: TextStyle(
                      color: inkColor,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800)),
              if (_fresh) const FreshDot(),
            ]),
          ),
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
            Text(known ? widget.pond.nameOf(f.id) : '아직 모르는 개구리',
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
        child: ListenableBuilder(
          listenable: widget.pond,
          builder: (context, _) => _detail(context, f, met),
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  Widget _detail(BuildContext context, FrogSpec f, DateTime met) {
    final pond = widget.pond;
    final hearts = pond.heartsOf(f.id);
    Text line(String words, double size,
            {FontWeight weight = FontWeight.w400, double alpha = 1}) =>
        Text(keepWords(words),
            textAlign: TextAlign.center,
            style: TextStyle(
                color: inkColor.withValues(alpha: alpha),
                fontSize: size,
                height: 1.45,
                fontWeight: weight));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(height: 200, child: _portrait(f, true)),
        const SizedBox(height: 10),
        line(pond.nameOf(f.id), 24, weight: FontWeight.w800),
        if (pond.hasNickname(f.id)) line(f.name, 13, alpha: .78),
        const SizedBox(height: 8),
        Semantics(
          label: '친한 정도 $hearts / ${heartSteps.length}',
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < heartSteps.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: i < hearts ? PixelIcon.heart : PixelIcon.noHeart,
              ),
          ]),
        ),
        const SizedBox(height: 12),
        line(f.line, 16),
        const SizedBox(height: 8),
        line(f.habit, 14.5, alpha: .85),
        const SizedBox(height: 14),
        PixelPanel(
          color: hearts >= secretHearts
              ? const Color(0xFFFFE3EA)
              : const Color(0xFFECEEE4),
          padding: const EdgeInsets.fromLTRB(16, 11, 16, 12),
          child: Column(children: [
            line('속마음', 13, weight: FontWeight.w800),
            line(
                hearts >= secretHearts
                    ? closeTalk[f.id]!.$2
                    : '하트 다섯 개가 되면 들려준대요',
                14,
                alpha: hearts >= secretHearts ? 1 : .78),
          ]),
        ),
        const SizedBox(height: 12),
        if (pond.treasureAt(f.id) != null)
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            TreasureIcon(f.id, size: 40),
            const SizedBox(width: 10),
            Flexible(
                child: line('받은 선물: ${treasures[f.id]!.name}', 13.5,
                    alpha: .9)),
          ]),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            PixelButton('날벌레 주기 (${pond.snacks})',
                icon: PixelIcon.fly,
                onTap: pond.snacks > 0 ? () => pond.feed(f.id) : null),
            if (hearts >= nameHearts)
              PixelButton(pond.hasNickname(f.id) ? '별명 바꾸기' : '별명 짓기',
                  quiet: true, onTap: () => _rename(context, f)),
          ],
        ),
        if (hearts < nameHearts) ...[
          const SizedBox(height: 10),
          line('하트 세 개가 되면 별명을 지어 줄 수 있어요', 12.5, alpha: .75),
        ],
        const SizedBox(height: 16),
        line('${f.rarity.label}  ·  ${met.month}월 ${met.day}일에 처음 만남', 13,
            alpha: .75),
      ]),
    );
  }

  Future<void> _rename(BuildContext context, FrogSpec f) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(
          of: f.name,
          now: widget.pond.hasNickname(f.id) ? widget.pond.nameOf(f.id) : ''),
    );
    if (name != null) widget.pond.rename(f.id, name);
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.of, required this.now});

  final String of, now;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _text = TextEditingController(text: widget.now);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: paperColor,
        shape: const PixelBorder(step: 4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(keepWords('${widget.of}의 별명'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: inkColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              TextField(
                controller: _text,
                autofocus: true,
                maxLength: PondController.maxNameLength,
                textAlign: TextAlign.center,
                cursorColor: inkColor,
                style: const TextStyle(color: inkColor, fontSize: 18),
                decoration: const InputDecoration(
                  hintText: '비우면 원래 이름',
                  focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: inkColor, width: 2)),
                ),
                onSubmitted: (v) => Navigator.pop(context, v),
              ),
              const SizedBox(height: 12),
              Row(mainAxisSize: MainAxisSize.min, children: [
                PixelButton('취소',
                    quiet: true, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 10),
                PixelButton('정하기',
                    onTap: () => Navigator.pop(context, _text.text)),
              ]),
            ]),
          ),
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
