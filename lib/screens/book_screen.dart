import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../art/frog_actor.dart';
import '../art/plants.dart';
import '../game/frog_catalog.dart';
import '../game/pond_controller.dart';

const _cream = Color(0xFFF4F7DF);

/// 한글이 단어 중간에서 줄바꿈되지 않게 글자 사이를 붙여 둔다.
String _keepWords(String s) =>
    s.split(' ').map((w) => w.split('').join('\u2060')).join(' ');

/// 도감. 위에서 내려다본 밤 연못처럼, 칸마다 연잎이 한 장씩 있다.
class BookScreen extends StatefulWidget {
  const BookScreen({super.key, required this.pond});

  final PondController pond;

  @override
  State<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends State<BookScreen>
    with SingleTickerProviderStateMixin {
  final _time = ValueNotifier(0.0);
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((e) => _time.value = e.inMicroseconds / 1e6)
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
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2B7F80), Color(0xFF144A5B)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _header(context)),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    sliver: SliverGrid.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 260,
                            mainAxisExtent: 236,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 14,
                          ),
                      itemCount: frogCatalog.length,
                      itemBuilder: (_, i) => _entry(frogCatalog[i]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final met = widget.pond.residents.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 20, 10),
      child: Row(
        children: [
          IconButton(
            tooltip: '연못으로 돌아가기',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded, color: _cream),
          ),
          const SizedBox(width: 4),
          const Text(
            '개구리 도감',
            style: TextStyle(
              color: _cream,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Text(
            '$met마리와 함께',
            style: TextStyle(
              color: _cream.withValues(alpha: .85),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _entry(FrogSpec f) {
    final known = widget.pond.hasMet(f.id);
    return Material(
      color: Colors.white.withValues(alpha: known ? .12 : .055),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: known ? () => _open(f) : null,
        child: Column(
          children: [
            Expanded(child: _portrait(f, known)),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              child: Column(
                children: [
                  Text(
                    known ? f.name : '아직 모르는 개구리',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _cream.withValues(alpha: known ? 1 : .75),
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _keepWords(known ? f.line : f.hint),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _cream.withValues(alpha: .78),
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _portrait(FrogSpec f, bool known) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _Portrait(f.id, known, _time),
    ),
  );

  void _open(FrogSpec f) {
    final met = widget.pond.metAt(f.id)!;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C5F68),
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 230, child: _portrait(f, true)),
              const SizedBox(height: 10),
              Text(
                f.name,
                style: const TextStyle(
                  color: _cream,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                f.line,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _cream, fontSize: 16),
              ),
              const SizedBox(height: 14),
              Text(
                f.habit,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _cream.withValues(alpha: .85),
                  fontSize: 14.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                '${f.rarity.label}  ·  ${met.month}월 ${met.day}일에 처음 만남',
                style: TextStyle(
                  color: _cream.withValues(alpha: .75),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Portrait extends CustomPainter {
  _Portrait(this.id, this.known, this.time)
    : super(repaint: known ? time : null);

  final FrogId id;
  final bool known;
  final ValueNotifier<double> time;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.clipRect(Offset.zero & size);
    final k = size.height / (id == FrogId.fishing ? 228 : 208);
    // 낚싯대가 오른쪽으로 길게 나와 왼쪽으로 당겨 앉힌다.
    final shift = id == FrogId.fishing ? -20.0 : 0.0;
    c.translate(size.width / 2, size.height * .78);
    c.scale(k);
    c.translate(shift, 0);
    final t = known ? time.value + id.index * 4 : 0.0;
    if (!isSoaking(id)) paintPad(c, const Offset(0, 1), 82, id.index + 71, t);
    if (known) {
      paintFrog(c, id, t);
    } else {
      c.saveLayer(
        null,
        Paint()
          ..colorFilter = const ui.ColorFilter.mode(
            Color(0xFF0E3947),
            BlendMode.srcIn,
          ),
      );
      paintFrog(c, id, 0);
      c.restore();
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Portrait old) => old.known != known || old.id != id;
}
