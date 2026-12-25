import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../art/backdrop.dart';
import '../art/palette.dart';
import '../art/pond_painter.dart';
import '../art/scene.dart';
import '../game/frog_catalog.dart';
import '../game/pond_controller.dart';
import 'book_screen.dart';

const _ink = Color(0xFF23483F);
const _paper = Color(0xFFF7F8E8);

class PondScreen extends StatefulWidget {
  const PondScreen({super.key, required this.pond, this.fixedHour});

  final PondController pond;

  /// 개발용: 하루 중 시각을 고정한다.
  final double? fixedHour;

  @override
  State<PondScreen> createState() => _PondScreenState();
}

class _PondScreenState extends State<PondScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _moment = PondMoment();
  final _frame = ValueNotifier(0);
  late final Ticker _ticker;

  ui.Image? _backdrop;
  late PondPalette _palette;
  (Size, double, int)? _bakedFor;

  double _arrivedAt = -1e9;
  double _lastTick = 0;
  bool _splashed = true;
  FrogSpec? _card;
  FrogSpec? _speaker;
  double _spokeAt = -1e9;

  PondController get pond => widget.pond;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    pond.addListener(_sync);
    _sync();
    _ticker = createTicker(_onFrame)..start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    pond.removeListener(_sync);
    _ticker.dispose();
    _backdrop?.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    pond.tick();
    if (state != AppLifecycleState.resumed) pond.save();
  }

  void _sync() {
    _moment
      ..residents = [for (final f in pond.residents) f.id]
      ..guest = pond.someoneWaiting ? pond.next!.id : null;
    if (mounted) setState(() {});
  }

  void _onFrame(Duration elapsed) {
    final t = elapsed.inMicroseconds / 1e6;
    _moment
      ..t = t
      ..arrivalAge = t - _arrivedAt;
    if (t - _lastTick >= 1) {
      _lastTick = t;
      pond.tick();
      _moment.ripples.removeWhere((r) => t - r.$2 > 3);
      if (_minute() != _bakedFor?.$3) setState(() {});
    }
    _moment.approach = pond.approach;
    if (!_splashed && _moment.arrivalAge >= PondMoment.flight) {
      _splashed = true;
      final id = _moment.arriving!;
      _moment.ripples.add((Scene(_bakedFor!.$1).spotOf(id), t));
      setState(() => _card = specOf(id));
    }
    if (_speaker != null && t - _spokeAt > 1.5) {
      setState(() => _speaker = null);
    }
    _frame.value++;
  }

  double _hour() {
    if (widget.fixedHour != null) return widget.fixedHour!;
    final now = DateTime.now();
    return now.hour + now.minute / 60;
  }

  int _minute() => (_hour() * 60).floor();

  /// 크기나 시각(분)이 바뀔 때만 풍경을 다시 굽는다.
  void _bake(Size size, double ratio) {
    final key = (size, ratio, _minute());
    if (key == _bakedFor) return;
    _bakedFor = key;
    _palette = PondPalette.at(_hour());
    final old = _backdrop;
    _backdrop = bakeBackdrop(size, ratio, _palette);
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  void _onTap(TapUpDetails d, Size size) {
    final scene = Scene(size);
    final at = scene.toWorld(d.localPosition);
    if (_card != null) {
      setState(() => _card = null);
      return;
    }
    if ((at - scene.bush - const Offset(0, -48)).distance < 98) {
      _welcome();
      return;
    }
    // 앞에 있는 개구리부터 살핀다.
    final front = [..._moment.residents]
      ..sort((a, b) => scene.spotOf(b).dy.compareTo(scene.spotOf(a).dy));
    for (final id in front) {
      if (id == _moment.arriving && _moment.arrivalAge < PondMoment.flight) {
        continue;
      }
      final k = scene.frogScale(id);
      final center = scene.spotOf(id) - Offset(0, 58 * k);
      final off = at - center;
      if (off.dx.abs() < 64 * k && off.dy.abs() < 72 * k) {
        _moment.tappedAt[id] = _moment.t;
        setState(() {
          _speaker = specOf(id);
          _spokeAt = _moment.t;
        });
        return;
      }
    }
    if (at.dy > Scene.shore + 8 && at.dy < 900) {
      _moment.ripples.add((at, _moment.t));
    }
  }

  void _welcome() {
    // 앞 손님이 아직 공중에 있으면 기다린다.
    if (!_splashed) return;
    final guest = pond.welcome();
    if (guest == null) return;
    _arrivedAt = _moment.t;
    _moment
      ..arriving = guest.id
      ..arrivalAge = 0;
    _splashed = false;
    _sync();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2A7D85),
      body: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          if (size.isEmpty) return const SizedBox();
          _bake(size, math.min(MediaQuery.devicePixelRatioOf(context), 2.5));
          final scene = Scene(size);
          final pad = MediaQuery.paddingOf(context);
          final bush = scene.toScreen(scene.bush);
          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _onTap(d, size),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: PondPainter(
                        moment: _moment,
                        backdrop: _backdrop!,
                        palette: _palette,
                        repaint: _frame,
                      ),
                    ),
                  ),
                ),
              ),
              if (_speaker != null) _bubble(scene, _speaker!),
              // 화면 낭독기로도 손님을 맞이할 수 있게.
              if (_moment.guest != null)
                Positioned(
                  left: bush.dx - 60,
                  top: bush.dy - 100 * scene.scale,
                  width: 120,
                  height: 90 * scene.scale,
                  child: IgnorePointer(
                    child: Semantics(
                      button: true,
                      label: '부스럭거리는 풀숲 들춰 보기',
                      onTap: _welcome,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              Positioned(
                left: 16 + pad.left,
                bottom: 16 + pad.bottom,
                child: _BookButton(onTap: _openBook),
              ),
              Positioned(
                left: 20,
                right: 20,
                top: pad.top + 28,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 420),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: CurvedAnimation(
                      parent: a,
                      curve: const Interval(0, .6),
                    ),
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, -.35),
                        end: Offset.zero,
                      ).animate(a),
                      child: child,
                    ),
                  ),
                  child: _card == null
                      ? const SizedBox(width: double.infinity)
                      : _WelcomeCard(
                          key: ValueKey(_card!.id),
                          spec: _card!,
                          onTap: () => setState(() => _card = null),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bubble(Scene scene, FrogSpec spec) {
    final k = scene.frogScale(spec.id);
    final lift = switch (spec.id) {
      FrogId.lotus || FrogId.fishing || FrogId.tangerine => 164,
      _ => 146,
    };
    final at = scene.toScreen(scene.spotOf(spec.id) - Offset(0, lift * k));
    return Positioned(
      left: at.dx - 70,
      top: at.dy - 26,
      width: 140,
      child: IgnorePointer(
        child: Center(
          child: TweenAnimationBuilder(
            key: ValueKey((spec.id, _spokeAt)),
            tween: Tween(begin: .5, end: 1.0),
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: _paper,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                spec.croak,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openBook() async {
    setState(() => _card = null);
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, _, _) => BookScreen(pond: pond),
        transitionsBuilder: (_, a, _, child) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, .05),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _BookButton extends StatelessWidget {
  const _BookButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _paper.withValues(alpha: .94),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.fromLTRB(15, 12, 18, 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.menu_book_rounded, size: 20, color: _ink),
              SizedBox(width: 8),
              Text(
                '도감',
                style: TextStyle(
                  color: _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({super.key, required this.spec, required this.onTap});

  final FrogSpec spec;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
          decoration: BoxDecoration(
            color: _paper,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40123A34),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${spec.name}가 놀러 왔어요',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                spec.line,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _ink.withValues(alpha: .78),
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
