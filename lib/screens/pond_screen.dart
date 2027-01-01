import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../art/calm_art.dart' show passerStay;
import '../art/palette.dart';
import '../art/pond_painter.dart';
import '../art/roaming.dart';
import '../art/scene.dart';
import '../art/scenery.dart';
import '../game/decor.dart';
import '../game/economy.dart';
import '../game/friendship.dart';
import '../game/frog_catalog.dart';
import '../game/incidents.dart';
import '../game/meetings.dart';
import '../game/pond_controller.dart';
import '../game/settings.dart';
import '../game/sound.dart';
import '../game/treasures.dart';
import '../game/weather.dart';
import 'book_screen.dart';
import 'decor_sheet.dart';
import 'pixel_panel.dart';
import 'settings_sheet.dart';
import 'shop_sheet.dart';
import 'treasure_screen.dart';
import 'zone_tabs.dart';

class PondScreen extends StatefulWidget {
  const PondScreen(
      {super.key,
      required this.pond,
      required this.settings,
      this.sound = const PondSound(),
      this.fixedHour,
      this.weather,
      this.hurry = 1,
      this.roam = true,
      this.luck});

  final PondController pond;
  final Settings settings;
  final PondSound sound;

  /// 개발용: 날씨를 고정한다.
  final Weather? weather;

  /// 개발용: 사건이 몇 배 자주 벌어지는지.
  final double hurry;

  /// 개구리가 스스로 돌아다니는지.
  final bool roam;

  /// 테스트에서 우연을 고정한다.
  final math.Random? luck;

  /// 개발용: 하루 중 시각을 고정한다.
  final double? fixedHour;

  @override
  State<PondScreen> createState() => _PondScreenState();
}

class _PondScreenState extends State<PondScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// 평소에는 초당 12번만 다시 그린다. 도트답게 끊기고 배터리도 아낀다.
  static const _framesPerSecond = 12;

  final _moment = PondMoment();
  final _frame = ValueNotifier(0);
  late final Ticker _ticker;

  PondBackdrop? _backdrop;
  late Scene _scene;
  (Size, double, int)? _bakedFor;

  int _lastFrame = -1;
  double _lastTick = 0;
  double _arrivedAt = -1e9;
  bool _splashed = true;

  /// 보고 있는 페이지와, 그쪽으로 미끄러지는 중인지.
  int _page = -1;
  bool _dragging = false;

  /// 끄는 동안 가운데에 걸린 존까지 따라가는 탭.
  Rarity _zone = Rarity.common;
  double _lastTime = 0;

  FrogSpec? _card;

  /// 방금 연 선물.
  ({FrogId from, bool first, int drops})? _gift;

  /// 새로 열렸다고 알려 줄 존과, 잠겨 있다고 알려 줄 존.
  Rarity? _opened;
  Rarity? _locked;
  double _lockedAt = -1e9;
  FrogId? _speaker;

  /// 사건: 다음에 벌어질 때, 지금 것이 시작된 때, 다음 대사 차례.
  late final _luck = widget.luck ?? math.Random();
  late double _nextIncident = _after(25, 45);
  double _incidentAt = 0;

  /// 지금 사건이 손으로 붙여 놓아 벌어진 것인지.
  bool _byHand = false;

  /// 개구리를 들고 있는 손가락과, 화면 끝에 머문 때.
  Offset? _finger;
  double _edgeSince = -1;
  int _lifts = 0;
  int _beat = 0;

  /// 위쪽에 잠깐 뜨는 알림.
  String? _toast;
  double _toastUntil = 0;

  /// 아직 안 본 목격담과 새 소품이 있는지.
  bool _freshTale = false, _freshDecor = false;

  late double _nextOuting = _moment.t + 1.5;
  FrogId? _lastOut;
  late double _nextFly = _after(20, 40);
  late double _nextBubble = _after(4, 8);
  late double _nextPasser = _after(20, 40);

  /// 도감을 보는 동안에도 물방울은 모인다.
  late final Timer _clock;
  int _calmSeen = 0;

  /// 말풍선에 날벌레 주기 버튼을 함께 띄울지.
  bool _offering = false;
  String _words = '';
  final Map<FrogId, int> _said = {};
  double _hushAt = -1e9;

  PondController get pond => widget.pond;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    pond.addListener(_sync);
    _sync();
    _ticker = createTicker(_onFrame)..start();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _onSecond());
    WidgetsBinding.instance.addPostFrameCallback((_) => _greet());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    pond.removeListener(_sync);
    _ticker.dispose();
    _clock.cancel();
    _backdrop?.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        pond.comeBack();
        _greet();
      case AppLifecycleState.inactive:
        // 다른 창을 보고 있을 뿐, 연못은 옆에 켜져 있다.
        pond.save();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        pond.leave();
        widget.sound
          ..crickets(false)
          ..rain(false);
    }
  }

  /// 자리를 비운 사이 모인 물방울을 알려 준다.
  void _greet() {
    final n = pond.takeAwayGain();
    if (!mounted) return;
    if (pond.gifts.isNotEmpty) {
      // 선물이 있는 연못부터 보여 준다.
      if (_bakedFor != null) _goTo(_scene.pageOf(pond.gifts.first));
      _tell(
          n > 0
              ? '물방울 $n개가 모였고, 선물도 놓여 있어요!'
              : '개구리가 선물을 두고 갔어요!',
          7);
    } else if (n > 0) {
      _tell('쉬는 동안 개구리들이 물방울 $n개를 모아 뒀어요', 6);
    }
  }

  void _onSecond() {
    pond.tick();
    if (!mounted) return;
    final calm = pond.calm;
    if (calm > _calmSeen) {
      final c = calms[calm];
      _tell('${c.name}이 됐어요. ${c.note}', 7);
    }
    if (calm != _calmSeen) setState(() => _calmSeen = calm);
    _moment.calm = calm;
    _readTally();
  }

  void _readTally() => _moment
    ..approach = pond.approach
    ..tally = pond.cost == null
        ? null
        : Tally(pond.drops, pond.cost!, bought: pond.bought);

  /// 지금부터 [from]~[to]초 사이의 어느 때.
  double _after(double from, double to) =>
      _moment.t +
      math.max(2, (from + _luck.nextDouble() * (to - from)) / widget.hurry);

  void _say(FrogId id, String words,
      {double seconds = 2.4, bool offer = false}) {
    _offering = offer && pond.snacks > 0;
    if (_offering) seconds += 4;
    _moment.tappedAt[id] = _moment.t;
    widget.sound.croak(id);
    if (words.isEmpty) return;
    setState(() {
      _speaker = id;
      _words = words;
      _hushAt = _moment.t + seconds;
    });
  }

  void _tell(String words, [double seconds = 5]) => setState(() {
        _toast = words;
        _toastUntil = _moment.t + seconds;
      });

  void _feed(FrogId id) {
    final grew = pond.feed(id);
    final hearts = pond.heartsOf(id);
    _moment
      ..fed = (id, _moment.t, grew)
      ..tappedAt[id] = _moment.t;
    widget.sound.croak(id);
    setState(() {
      _offering = pond.snacks > 0;
      _words = grew && hearts == secretHearts
          ? '속마음을 들려줄게. 도감에 적어 뒀어.'
          : grew && hearts == nameHearts
              ? '나한테 별명 지어 줄래? 도감에서!'
              : grew
                  ? '우리 좀 친해진 것 같아.'
                  : '냠. 고마워!';
      _hushAt = _moment.t + (_offering ? 6.4 : 2.4);
    });
    if (grew) widget.sound.chime();
  }

  /// 이따금 날벌레가 화면을 가로지른다.
  void _runFly(double t) {
    final born = _moment.flyBorn;
    if (born != null) {
      if (t - born > PondMoment.flyTime) {
        _moment.flyBorn = null;
        _nextFly = _after(45, 90);
      }
      return;
    }
    if (t < _nextFly || _moment.ghost != null) return;
    if (pond.snacks >= PondController.maxSnacks) {
      _nextFly = _after(60, 90);
      return;
    }
    _moment
      ..flyBorn = t
      ..flySeed = _luck.nextInt(1000);
    final never = pond.snacks == 0 && FrogId.values.every((f) => pond.fedTo(f) == 0);
    if (never) _tell('날벌레다! 눌러서 잡아 보세요', 8);
  }

  bool _catchFly(Offset cell) {
    final at = _moment.flyAt(_scene);
    if (at == null || (at - cell).distance > 14) return false;
    final first = pond.snacks == 0;
    pond.catchSnack();
    widget.sound.plop();
    _moment
      ..gains.add((at, _moment.t, 1))
      ..flyBorn = null;
    _nextFly = _after(45, 90);
    _tell(first
        ? '날벌레 1마리! 개구리를 눌러서 줘 보세요'
        : '날벌레 ${pond.snacks}마리');
    return true;
  }

  // ── 나들이 ──

  /// 보고 있는 연못에서 거의 언제나 누군가는 뛰거나 헤엄치고 있게 한다.
  void _runOutings(double t) {
    final m = _moment;
    for (final o in [...m.outings.values]) {
      if (o.isOver(t) ||
          !m.residents.contains(o.id) ||
          _scene.hasMoved(o.id) ||
          m.visits.containsKey(o.id)) {
        m.outings.remove(o.id);
        if (o.isOver(t)) m.ripples.add((_scene.spotOf(o.id), t));
        continue;
      }
      final now = o.poseAt(t).leg;
      if (now != o.seen) {
        for (var i = math.max(0, o.seen); i < now; i++) {
          _splash(o, i, t);
        }
        o.seen = now;
        // 물에서 연잎으로 뛰어오를 때도 물이 튄다.
        if (now > 0 &&
            o.legs[now].kind == Roam.leap &&
            o.legs[now - 1].kind == Roam.swim) {
          m.splashes.add((o.legs[now].from, t));
        }
      }
      // 만나면 번갈아 개굴.
      if (o.friend case final f? when o.legs[now].kind == Roam.float) {
        final turn = ((t - o.born) / .95).floor();
        final who = turn.isEven ? o.id : f;
        if (t - (m.tappedAt[who] ?? -1e9) > 1.3) m.tappedAt[who] = t;
      }
    }
    if (!widget.roam || t < _nextOuting) return;
    if (!_splashed ||
        m.held != null ||
        m.ghost != null ||
        m.incident != null ||
        t >= _nextIncident) {
      _nextOuting = t + 1;
      return;
    }
    final here = [
      for (final id in m.residents)
        if (_scene.pageOf(id) == _page && !_scene.hasMoved(id)) id,
    ];
    final out = here.where(m.outings.containsKey).length;
    final able = [
      for (final id in here)
        if (!m.outings.containsKey(id) &&
            !staysHome(id) &&
            m.outings.values.every((o) => o.friend != id) &&
            _speaker != id)
          id,
    ];
    // 방금 다녀온 개구리는 쉬게 한다.
    if (able.length > 1) able.remove(_lastOut);
    _nextOuting = t + (2 + _luck.nextDouble() * 3) * (pond.calm >= 2 ? 1.5 : 1);
    if (able.isEmpty) return;
    final id = able[_luck.nextInt(able.length)];
    // 반쯤은 집에 남아 있어야 연못이 비어 보이지 않는다.
    final full = out >= math.max(1, (here.length / 2).floor());
    final taken = {for (final o in m.outings.values) ...o.perches};
    final coming = pond.bought ? pond.next?.id : null;
    final trip = full || _luck.nextDouble() < .2
        ? null
        : planOuting(_scene, id, t, _luck, friends: [
            for (final f in here)
              if (f != id && !m.outings.containsKey(f)) f,
          ], empty: [
            for (final f in _scene.pages[_page].frogs)
              if ((!m.residents.contains(f) || _scene.hasMoved(f)) &&
                  !taken.contains(f) &&
                  f != coming &&
                  const {Seat.pad, Seat.stone, Seat.stump}
                      .contains(specOf(f).seat))
                f,
          ]);
    m.outings[id] = trip ?? bounce(id, t, _scene.spotOf(id));
    if (trip != null) _lastOut = id;
  }

  void _splash(Outing o, int leg, double t) {
    final l = o.legs[leg];
    if (l.kind != Roam.leap) return;
    _moment.ripples.add((l.to, t));
    if (l.intoWater) _moment.splashes.add((l.to, t));
  }

  /// 나들이 나간 개구리들을 집으로 부른다.
  void _callHome({FrogId? except}) {
    for (final o in [..._moment.outings.values]) {
      if (o.id == except) continue;
      final pose = o.poseAt(_moment.t);
      // 이미 집으로 뛰는 중이면 그대로 둔다.
      if (pose.kind == Roam.leap && pose.leg == o.legs.length - 1) continue;
      _moment.outings[o.id] = hurryHome(
          o.id, _moment.t, pose.ground, _scene.spotOf(o.id));
    }
  }

  // ── 집어서 옮기기 ──

  FrogId? _frogAt(Offset at) {
    final front = [..._moment.residents]..sort(
        (a, b) => _standOf(b).dy.compareTo(_standOf(a).dy));
    for (final id in front) {
      if (id == _moment.arriving && !_splashed) continue;
      final off = at - _standOf(id) + const Offset(0, 11);
      if (off.dx.abs() < 18 && off.dy.abs() < 15) return id;
    }
    return null;
  }

  Offset _standOf(FrogId id) => _moment.standOf(id, _scene);

  bool get _handsFree =>
      _card == null && _gift == null && _opened == null && _moment.ghost == null;

  bool _canGrab(Offset local) {
    if (!_handsFree || _bakedFor == null) return false;
    final cell = _scene.toCell(local);
    final fly = _moment.flyAt(_scene);
    if (fly != null && (fly - cell).distance <= 14) return false;
    return _frogAt(cell + Offset(_moment.camera, 0)) != null;
  }

  void _grab(LongPressStartDetails d) {
    final cell = _scene.toCell(d.localPosition) + Offset(_moment.camera, 0);
    final id = _frogAt(cell);
    if (id == null) return;
    // 한창인 사건에서 빼내면 그 사건은 거기서 끝난다.
    if (_moment.incident?.cast.contains(id) ?? false) _dropIncident();
    _moment.outings.remove(id);
    _callHome();
    _finger = d.localPosition;
    _edgeSince = -1;
    HapticFeedback.mediumImpact();
    _carry(id);
    _say(id, liftedCry(id, _lifts++), seconds: 1.3);
  }

  /// 손가락을 따라 든 개구리를 옮기고, 가까운 상대를 찾는다.
  void _carry(FrogId id) {
    final at = _scene.toCell(_finger!) + Offset(_moment.camera, 9);
    FrogId? near;
    var gap = double.infinity;
    for (final other in _moment.residents) {
      if (other == id || _scene.pageOf(other) != _page) continue;
      if (_moment.outings.containsKey(other)) continue;
      if (_moment.visits.containsKey(other)) continue;
      if (other == _moment.arriving && !_splashed) continue;
      final d = _standOf(other) - at;
      if (d.dx.abs() > 38 || d.dy.abs() > 27) continue;
      if (d.distance < gap) {
        near = other;
        gap = d.distance;
      }
    }
    _moment.held = (id: id, at: at, near: near);
  }

  /// 화면 끝에 잠깐 머물면 옆 연못으로 넘어간다.
  void _runHeld(double t) {
    final h = _moment.held;
    if (h == null || _finger == null) return;
    _carry(h.id);
    final x = _finger!.dx / _scene.cell;
    final side = x < 9 ? -1 : x > _scene.w - 9 ? 1 : 0;
    if (side == 0) {
      _edgeSince = -1;
    } else if (_edgeSince < 0) {
      _edgeSince = t;
    } else if (t - _edgeSince > .6) {
      _edgeSince = t + .5;
      _goTo(_page + side);
    }
  }

  void _letGo({bool cancelled = false}) {
    final h = _moment.held;
    _moment.held = null;
    _finger = null;
    if (h == null || cancelled) return;
    if (_moment.incident != null) _dropIncident();
    widget.sound.plop();
    final other = h.near;
    if (other == null) {
      final at = _scene.ontoWater(h.at, _page);
      _moment.ripples.add((at, _moment.t));
      _stage(aloneOf(h.id, _lifts), h.id, at);
      return;
    }
    final at = _scene.besideSpot(_scene.spotOf(other), h.at, _page, h.id);
    _moment.ripples.add((at, _moment.t));
    final stories = storiesOf(h.id, other);
    final ready = [
      for (final i in stories)
        // 소품에서 벌어지는 일은 단골이 그 소품에 있어야 한다.
        if (pond.canHappen(i) &&
            (i.decor == null ||
                h.id != i.host && _scene.pageOf(i.host) == _page))
          i,
    ]..sort((a, b) =>
        (pond.witnessedAt(a.id) == null ? 0 : 1) -
        (pond.witnessedAt(b.id) == null ? 0 : 1));
    final gained = pond.introduce(h.id, other);
    if (ready.isNotEmpty) {
      _stage(ready.first, h.id, at);
      return;
    }
    _stage(chatOf(h.id, other), h.id, at);
    if (stories.isNotEmpty) {
      final i = stories.first;
      _tell(
          i.decor != null && i.cast.every(pond.hasMet)
              ? pond.decor.containsKey(i.decor)
                  ? '소품 쪽으로 데려가면 뭔가 일어날 것 같아요'
                  : '어떤 소품이 있으면 뭔가 일어날 것 같아요'
              : '누가 더 있으면 뭔가 일어날 것 같아요',
          6);
    } else if (gained > 0) {
      _tell('처음 만난 사이예요. 물방울 +$gained');
    }
  }

  void _stage(Incident i, FrogId brought, Offset at) {
    i.cast.forEach(_moment.outings.remove);
    _moment.begin(i, _scene, page: _page, brought: brought, at: at);
    _incidentAt = _moment.t;
    _beat = 0;
    _byHand = true;
  }

  // ── 물방울과 손님 ──

  /// 보고 있는 연못의 개구리 머리 위에 물방울이 맺힌다.
  void _runBubbles(double t) {
    _moment.bubbles.removeWhere((id, born) =>
        t - born > PondMoment.bubbleTime || _scene.pageOf(id) != _page);
    if (t < _nextBubble || _moment.ghost != null) return;
    final gap = bubbleGap(pond.income);
    _nextBubble = _after(22 * gap, 36 * gap);
    if (pond.cost == null) return;
    final dry = [
      for (final id in _moment.residents)
        if (_scene.pageOf(id) == _page &&
            !_moment.bubbles.containsKey(id) &&
            (id != _moment.arriving || _splashed))
          id,
    ];
    if (dry.isEmpty) return;
    _moment.bubbles[dry[_luck.nextInt(dry.length)]] = t;
    if (pond.residents.length == 1 && pond.drops < 3) {
      _tell('물방울이 맺혔어요! 눌러서 모아 보세요', 8);
    }
  }

  bool _popBubble(Offset at) {
    for (final id in _moment.bubbles.keys) {
      final o = _moment.bubbleAt(id, _scene) - const Offset(0, 8);
      if ((at - o).distance > 12) continue;
      final n = pond.popBubble();
      _moment
        ..bubbles.remove(id)
        ..gains.add((o - Offset(_moment.camera, 0), _moment.t, n));
      widget.sound.plop();
      _readTally();
      return true;
    }
    return false;
  }

  bool _openGiftAt(Offset at) {
    for (final from in pond.gifts) {
      final o = _moment.giftAt(from, _scene) - const Offset(0, 8);
      if ((at - o).distance > 13) continue;
      final got = pond.openGift(from);
      if (got == null) return false;
      widget.sound.chime();
      _moment.tappedAt[from] = _moment.t;
      setState(() {
        _speaker = null;
        _toast = null;
        _gift = (from: from, first: got.first, drops: got.drops);
      });
      return true;
    }
    return false;
  }

  /// 아주 고요해지면 낯선 손님이 지나간다.
  void _runPasser(double t, {required bool still}) {
    if (_moment.passer case (final p, final born)) {
      if (t - born < passerStay) return;
      _moment.passer = null;
      _nextPasser = _after(240, 420);
      final n = pond.treat(passerMinutes);
      if (pond.greetPasser(p)) {
        widget.sound.chime();
        _freshTale = true;
        _tell('목격담에 적었어요: ${p.title} (물방울 +$n)', 7);
      }
      return;
    }
    if (pond.calm < calms.length - 1) {
      _nextPasser = _after(20, 40);
      return;
    }
    if (t < _nextPasser || !still) return;
    final fresh = [
      for (final p in Passer.values)
        if (pond.sawPasser(p) == null) p,
    ];
    final pool = fresh.isEmpty ? Passer.values : fresh;
    _moment.passer = (pool[_luck.nextInt(pool.length)], t);
  }

  /// 값 팻말을 눌렀을 때: 다음 개구리를 사는 창을 연다.
  Future<void> _tapBush(int page) async {
    if (pond.bought) return;
    if (pond.cost == null) {
      _tell('모두 데려왔어요. 이제 함께 쉬면 돼요');
      return;
    }
    setState(() => _speaker = null);
    if (!await showShop(context, pond) || !mounted) return;
    if (!pond.buy()) return;
    _bushPage = page;
    widget.sound.chime();
    _readTally();
  }

  /// 값을 치른 개구리는 풀숲에서 얼굴을 내밀었다가 바로 뛰어나온다.
  int? _bushPage;
  double _peekSince = -1;

  void _runArrival(double t) {
    if (_moment.guest == null || !_splashed || !_handsFree) {
      _peekSince = -1;
      return;
    }
    if (_peekSince < 0) {
      _peekSince = t;
    } else if (t - _peekSince > .9) {
      _peekSince = -1;
      _welcome((_bushPage ?? _page).clamp(0, _pages - 1));
    }
  }

  void _tellCalm() {
    final now = calms[pond.calm];
    if (pond.calm == calms.length - 1) {
      _tell('${now.name} · 물방울이 ${_times(now.gain)} 모여요', 6);
      return;
    }
    final next = calms[pond.calm + 1];
    _tell(
        '${now.name} · ${about(next.after - pond.open)} 더 켜 두면 '
        '물방울이 ${_times(next.gain)}',
        6);
  }

  static String _times(double x) =>
      '${x == x.roundToDouble() ? x.toInt() : x}배';

  // ── 소품 놓기 ──

  Future<void> _openDecor() async {
    setState(() {
      _card = null;
      _speaker = null;
      _freshDecor = false;
    });
    final id = await showDecorBox(context, pond);
    if (id == null || !mounted) return;
    final old = _scene.decor[id];
    // 옮길 때는 있던 자리에서, 새로 놓을 때는 보고 있는 연못의 빈자리에서.
    if (old != null) _goTo((old.dx / _scene.w).floor());
    final at = old ??
        _scene.freeSpotOn(_page, moving: id) ??
        Offset((_page + .5) * _scene.w, _scene.h * .66);
    if (_moment.incident != null) _dropIncident();
    _callHome();
    setState(() => _moment.ghost =
        (id: id, at: at, ok: _scene.canPlace(at, moving: id)));
  }

  void _moveGhost(Offset to) {
    final g = _moment.ghost;
    if (g == null) return;
    final left = _page * _scene.w;
    final at = Offset(
        to.dx.clamp(left + 10.0, left + _scene.w - 10.0).roundToDouble(),
        to.dy.clamp(_scene.shore + 10.0, _scene.h - 10.0).roundToDouble());
    setState(() => _moment.ghost =
        (id: g.id, at: at, ok: _scene.canPlace(at, moving: g.id)));
  }

  /// 끄는 동안의 정확한 위치. 화면에는 칸에 맞춰 보인다.
  Offset _held = Offset.zero;

  void _dragGhost(Offset by) => _moveGhost(_held += by);

  void _turnWithGhost(int page) {
    _goTo(page);
    if (_moment.ghost case final g?) {
      _moveGhost(Offset(g.at.dx % _scene.w + _page * _scene.w, g.at.dy));
    }
  }

  void _settleGhost({required bool keep}) {
    final g = _moment.ghost;
    if (g == null) return;
    setState(() => _moment.ghost = null);
    if (!keep) return;
    pond.place(g.id, _scene.toSpot(g.at));
    widget.sound.plop();
    _moment.ripples.add((g.at, _moment.t));
    final d = decorOf(g.id);
    if (pond.hasMet(d.regular)) {
      _say(d.regular, '여기 내 자리 할래!');
    }
  }

  /// 보고 있는 연못에서 사건이 벌어지게 하고, 진행하고, 끝낸다.
  void _runIncident(double t, {required bool still}) {
    final i = _moment.incident;
    if (i == null) {
      if (t < _nextIncident || !still) return;
      final here = [
        for (final i in incidents)
          if (pond.canHappen(i) && _scene.pageOf(i.host) == _page) i,
      ];
      if (here.isEmpty) {
        _nextIncident = _after(10, 15);
        return;
      }
      final fresh = [
        for (final i in here)
          if (pond.witnessedAt(i.id) == null) i,
      ];
      final all = fresh.isEmpty ? here : fresh;
      // 나들이 나간 개구리는 돌아올 때까지 기다린다.
      final pool = [
        for (final i in all)
          if (!i.cast.any(_moment.outings.containsKey)) i,
      ];
      if (pool.isEmpty) return;
      _moment.begin(pool[_luck.nextInt(pool.length)], _scene);
      _incidentAt = t;
      _beat = 0;
      _byHand = false;
      return;
    }
    // 다른 데로 가 버리면 그 사건은 못 본 것이다.
    if (_moment.incidentPage != _page) {
      _dropIncident();
      return;
    }
    final age = _moment.incidentAge = t - _incidentAt;
    if (_beat < i.beats.length && age >= i.beats[_beat].at) {
      final b = i.beats[_beat++];
      _say(b.who, b.text);
    }
    if (age < i.length) return;
    _dropIncident();
    if (!i.isStory) return;
    final fresh = pond.witnessedAt(i.id) == null;
    final n = pond.treat(fresh ? newTaleMinutes : oldTaleMinutes);
    if (!pond.witness(i.id, byHand: _byHand)) {
      _tell(_byHand ? '이 둘은 만나면 꼭 이러네요' : '좋은 구경이었어요. 물방울 +$n');
    } else {
      widget.sound.chime();
      final gift = [
        for (final d in decorCatalog)
          if (d.tales == pond.witnessed) d.name,
      ];
      _freshTale = true;
      if (gift.isNotEmpty) _freshDecor = true;
      _tell(
          gift.isEmpty
              ? '목격담에 적었어요: ${i.title} (물방울 +$n)'
              : '목격담에 적었어요: ${i.title} · 새 소품 ${gift.first}! (물방울 +$n)',
          6);
    }
  }

  void _dropIncident() {
    _moment.finish();
    // 볼 게 남아 있으면 2~4분, 다 봤으면 조금 더 뜸하게.
    final all = pond.witnessed == incidents.length;
    // 고요할수록 잦아진다.
    final hush = 1 - pond.calm * .15;
    _nextIncident =
        all ? _after(200 * hush, 400 * hush) : _after(120 * hush, 240 * hush);
  }

  void _sync() {
    _moment
      ..residents = [for (final f in pond.residents) f.id]
      ..guest = pond.someoneWaiting ? pond.next!.id : null
      ..gifts = pond.gifts
      ..calm = pond.calm;
    _readTally();
    if (_bakedFor != null) {
      _moment.openPages = _pages;
      _scene.furnish(pond.decor, pond.hasMet);
    }
    if (mounted) setState(() {});
  }

  void _onFrame(Duration elapsed) {
    final t = elapsed.inMicroseconds / 1e6;
    _moment
      ..t = t
      ..arrivalAge = t - _arrivedAt;
    if (t - _lastTick >= .25) {
      _lastTick = t;
      if (pond.bought) pond.tick();
      _readTally();
      _moment
        ..ripples.removeWhere((r) => t - r.$2 > 2)
        ..gains.removeWhere((g) => t - g.$2 > 1)
        ..splashes.removeWhere((g) => t - g.$2 > 1);
      // 안개는 서서히 짙어지고 서서히 걷힌다.
      final want = pond.calm / (calms.length - 1);
      _moment.hush += (want - _moment.hush).clamp(-.02, .012);
      if (_paletteStep() != _bakedFor?.$3) setState(() {});
    }
    if (!_splashed && _moment.arrivalAge >= PondMoment.flight) {
      _splashed = true;
      final id = _moment.arriving!;
      _moment.ripples.add((_scene.spotOf(id), t));
      widget.sound.plop();
      setState(() => _card = specOf(id));
    }
    if (_locked != null && t - _lockedAt > 2.6) {
      setState(() => _locked = null);
    }
    if (_toast != null && t > _toastUntil) setState(() => _toast = null);
    if (_speaker != null && t > _hushAt) {
      setState(() => _speaker = null);
    }
    // 웹에서는 첫 순간 화면 크기가 0이라 아직 연못이 없을 수 있다.
    if (_bakedFor == null) return;
    // 도감을 보다 돌아왔다면 그사이의 사건은 놓친 것이다.
    if (t - _lastTime > 3 && _moment.incident != null) _dropIncident();
    final sliding = _slide(t - _lastTime);
    final middle = (_moment.camera / _scene.w + .5).floor().clamp(0, _pages - 1);
    if (_scene.pages[middle].zone != _zone) {
      setState(() => _zone = _scene.pages[middle].zone);
    }
    _runIncident(t,
        still: !sliding &&
            _splashed &&
            _card == null &&
            _gift == null &&
            _opened == null &&
            _moment.held == null &&
            _moment.ghost == null);
    _runFly(t);
    _runHeld(t);
    _runOutings(t);
    _runArrival(t);
    _runBubbles(t);
    _runPasser(t,
        still: !sliding && _card == null && _moment.ghost == null);
    if (_lastTime.floor() != t.floor()) {
      _moment.weather = widget.weather ??
          (widget.fixedHour != null
              ? Weather.clear
              : weatherAt(DateTime.now()));
      widget.sound
        ..crickets(_backdrop!.palette.night > .5 &&
            _moment.weather == Weather.clear)
        ..rain(_moment.weather == Weather.rain);
    }
    _lastTime = t;
    // 날아오거나 연못을 미는 동안만 매끄럽게.
    final poses = [for (final o in _moment.outings.values) o.poseAt(t).kind];
    final leaping = poses.contains(Roam.leap);
    final frame = (t *
            (poses.contains(Roam.swim) ? _framesPerSecond * 2 : _framesPerSecond))
        .floor();
    if (!_splashed ||
        sliding ||
        _moment.incident != null ||
        _moment.held != null ||
        leaping ||
        _moment.passer != null ||
        _moment.gains.isNotEmpty ||
        frame != _lastFrame) {
      _lastFrame = frame;
      _frame.value++;
      // 말풍선이 돌아다니는 개구리를 따라가게 한다.
      if (_moment.outings.containsKey(_speaker)) setState(() {});
    }
  }

  int get _pages =>
      _scene.pages.where((p) => pond.isOpen(p.zone)).length;

  /// 카메라를 지금 페이지로 부드럽게 옮긴다. 움직였으면 참.
  bool _slide(double dt) {
    if (_dragging) return true;
    final goal = _page * _scene.w + 0.0;
    final gap = goal - _moment.camera;
    if (gap == 0) return false;
    _moment.camera =
        gap.abs() < .4 ? goal : goal - gap * math.exp(-dt.clamp(0, .1) * 7);
    return true;
  }

  void _goTo(int page) {
    final to = page.clamp(0, _pages - 1);
    if (to == _page) return;
    setState(() {
      _page = to;
      _speaker = null;
    });
  }

  void _onDrag(DragUpdateDetails d) {
    // 끝에서는 고무줄처럼 조금만 끌려온다.
    final next = _moment.camera - d.delta.dx / _scene.cell;
    final end = (_pages - 1) * _scene.w + 0.0;
    final over = next < 0 || next > end;
    _moment.camera -= d.delta.dx / _scene.cell * (over ? .3 : 1);
  }

  void _onDragEnd(DragEndDetails d) {
    _dragging = false;
    final v = d.primaryVelocity ?? 0;
    final at = _moment.camera / _scene.w;
    _goTo(v.abs() > 250
        ? (v < 0 ? at.ceil() : at.floor())
        : at.round());
  }

  double _hour() {
    if (widget.fixedHour != null) return widget.fixedHour!;
    final now = DateTime.now();
    return now.hour + now.minute / 60;
  }

  int _paletteStep() => PondPalette.stepOf(_hour());

  /// 크기나 하늘빛이 바뀔 때만 풍경을 다시 굽는다.
  void _bake(Size size, double ratio) {
    final key = (size, ratio, _paletteStep());
    if (key == _bakedFor) return;
    _bakedFor = key;
    _scene = Scene(size, ratio)..furnish(pond.decor, pond.hasMet);
    _moment.ghost = null;
    _moment.outings.clear();
    // 자리가 바뀌었으니 벌어지던 사건은 접는다.
    if (_moment.incident != null) _dropIncident();
    // 처음 켜면 가장 최근에 온 개구리 앞에서 시작한다.
    if (_page < 0) _page = _scene.pageOf(pond.residents.last.id);
    _page = _page.clamp(0, _pages - 1);
    _moment.openPages = _pages;
    if (!_dragging) _moment.camera = _page * _scene.w + 0.0;
    final old = _backdrop;
    _backdrop = PondBackdrop(_scene, PondPalette.at(_hour()));
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  void _onTap(TapUpDetails d) {
    if (_card != null) {
      _closeCard();
      return;
    }
    if (_opened != null) {
      _enterOpened();
      return;
    }
    if (_gift != null) {
      setState(() => _gift = null);
      return;
    }
    if (_catchFly(_scene.toCell(d.localPosition))) return;
    final at =
        _scene.toCell(d.localPosition) + Offset(_moment.camera, 0);
    if (_popBubble(at) || _openGiftAt(at)) return;
    final page = (at.dx / _scene.w).floor().clamp(0, _pages - 1);
    final bush = at - _scene.bushOf(page);
    if (bush.dx.abs() < bushW / 2 + 2 && bush.dy > -bushH - 14) {
      _tapBush(page);
      return;
    }
    if (_frogAt(at) case final id?) {
      final talk = pond.talkOf(id);
      final n = _said[id] ?? 0;
      _said[id] = n + 1;
      _say(id, talk[n % talk.length], offer: _moment.incident == null);
      return;
    }
    if (at.dy > _scene.shore + 3 && at.dy < _scene.h * .9) {
      _moment.ripples.add((at, _moment.t));
      widget.sound.plop();
    }
  }

  Offset _placeOf(FrogId id) => _moment.placeOf(id, _scene);

  void _closeCard() {
    setState(() => _card = null);
    if (pond.pairs == 0) {
      _tell('개구리를 꾹 누르면 집을 수 있어요. 다른 개구리 옆에 놓아 볼까요?', 9);
    }
  }

  /// 새로 열린 존으로 구경 간다.
  void _enterOpened() {
    final zone = _opened!;
    setState(() => _opened = null);
    _goTo(_scene.firstPageOf(zone));
  }

  /// 잠긴 존 바로 앞, 아직 다 못 모은 존.
  Rarity get _blocking => Rarity.values[_locked!.index - 1];

  void _pickZone(Rarity zone) {
    if (pond.isOpen(zone)) {
      _goTo(_scene.firstPageOf(zone));
      return;
    }
    setState(() {
      _locked = zone;
      _lockedAt = _moment.t;
    });
  }

  void _welcome(int page) {
    // 앞 손님이 아직 공중에 있으면 기다린다.
    if (!_splashed) return;
    final openBefore = Rarity.values.where(pond.isOpen).length;
    final guest = pond.welcome();
    if (guest == null) return;
    final openNow = Rarity.values.where(pond.isOpen).length;
    if (openNow > openBefore) _opened = Rarity.values[openNow - 1];
    if (_moment.incident != null) _dropIncident();
    _moment.outings.removeWhere((_, o) => o.perches.contains(guest.id));
    widget.sound.chime();
    _arrivedAt = _moment.t;
    _moment
      ..arriving = guest.id
      ..arrivalPage = page
      ..arrivalAge = 0;
    _splashed = false;
    _sync();
    _goTo(_scene.pageOf(guest.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF8FD0D2),
      body: LayoutBuilder(builder: (context, box) {
        final size = box.biggest;
        if (size.isEmpty) return const SizedBox();
        _bake(size, MediaQuery.devicePixelRatioOf(context));
        final pad = MediaQuery.paddingOf(context);
            final bush = _scene.toScreen(_scene.bushOf(0));
        return Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: _onTap,
              onHorizontalDragStart: (_) => setState(() {
                _dragging = true;
                _speaker = null;
              }),
              onHorizontalDragUpdate: _onDrag,
              onHorizontalDragEnd: _onDragEnd,
              onHorizontalDragCancel: () => _dragging = false,
              child: RawGestureDetector(
                gestures: {
                  _GrabRecognizer:
                      GestureRecognizerFactoryWithHandlers<_GrabRecognizer>(
                    _GrabRecognizer.new,
                    (g) => g
                      ..hits = _canGrab
                      ..onLongPressStart = _grab
                      ..onLongPressMoveUpdate = ((d) {
                        _finger = d.localPosition;
                        // 말풍선이 따라오게 한다.
                        if (_speaker != null) setState(() {});
                      })
                      ..onLongPressEnd = ((_) => _letGo())
                      ..onLongPressCancel = () => _letGo(cancelled: true),
                  ),
                },
                child: RepaintBoundary(
                child: CustomPaint(
                  painter: PondPainter(
                    moment: _moment,
                    backdrop: _backdrop!,
                    ratio: MediaQuery.devicePixelRatioOf(context),
                    repaint: _frame,
                  ),
                ),
              )),
            ),
          ),
          if (_moment.ghost != null) ...[
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => _moveGhost(_scene.toCell(d.localPosition) +
                    Offset(_moment.camera, 0)),
                onPanUpdate: (d) =>
                    _dragGhost(d.delta / _scene.cell),
                onPanStart: (_) => _held = _moment.ghost!.at,
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 16 + pad.bottom,
              child: Center(
                child: PixelPanel(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                        keepWords(_moment.ghost!.ok
                            ? '끌어서 자리를 정해 주세요'
                            : '여기는 비좁아요. 조금 옮겨 볼까요?'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: inkColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      PixelButton('그만두기',
                          quiet: true,
                          onTap: () => _settleGhost(keep: false)),
                      const SizedBox(width: 10),
                      PixelButton('여기 놓기',
                          onTap: _moment.ghost!.ok
                              ? () => _settleGhost(keep: true)
                              : null),
                    ]),
                  ]),
                ),
              ),
            ),
          ],
          if (_speaker != null) _bubble(_speaker!),
          // 화면 낭독기로도 데려올 수 있게.
          if (pond.cost != null && !pond.bought)
            Positioned(
              left: bush.dx - 60,
              top: bush.dy - bushH * _scene.cell,
              width: 120,
              height: bushH * _scene.cell,
              child: IgnorePointer(
                child: Semantics(
                  button: true,
                  label: '새 개구리 데려오기, 물방울 ${pond.cost}개',
                  onTap: () => _tapBush(_page),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          if (_page > 0)
            Positioned(
              left: pad.left,
              top: size.height * .6,
              child: _TurnButton(
                  back: true, onTap: () => _turnWithGhost(_page - 1)),
            ),
          if (_page < _pages - 1)
            Positioned(
              right: pad.right,
              top: size.height * .6,
              child: _TurnButton(
                  back: false, onTap: () => _turnWithGhost(_page + 1)),
            ),
          Positioned(
            left: 14 + pad.left,
            bottom: 14 + pad.bottom,
            child: _moment.ghost != null
                ? const SizedBox()
                : Row(mainAxisSize: MainAxisSize.min, children: [
              PixelPanel(
                onTap: _openBook,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  PixelIcon.book,
                  const SizedBox(width: 9),
                  const Text('도감',
                      style: TextStyle(
                          color: inkColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w800)),
                  if (_freshTale) const FreshDot(),
                ]),
              ),
              const SizedBox(width: 6),
              Semantics(
                button: true,
                label: '연못 꾸미기',
                child: PixelPanel(
                  onTap: _openDecor,
                  padding: const EdgeInsets.fromLTRB(11, 14, 11, 14),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    PixelIcon.lantern,
                    if (_freshDecor) const FreshDot(label: '새 소품'),
                  ]),
                ),
              ),
              const SizedBox(width: 6),
              Semantics(
                button: true,
                label: '설정',
                child: PixelPanel(
                  onTap: () => showSettings(context, widget.settings),
                  padding: const EdgeInsets.fromLTRB(11, 14, 11, 14),
                  child: PixelIcon.gear,
                ),
              ),
            ]),
          ),
          if (_card == null &&
              _gift == null &&
              !(_opened != null && _splashed))
            Positioned(
              left: 6,
              right: 6,
              top: pad.top + 8,
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ZoneTabs(
                    current: _zone,
                    isOpen: pond.isOpen,
                    onSelect: _pickZone,
                  ),
                  if (_locked == null && _toast == null)
                    Semantics(
                      button: true,
                      label: '고요함 ${pond.calm}단계',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _tellCalm,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            for (var i = 1; i < calms.length; i++)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                child: i <= pond.calm
                                    ? PixelIcon.calm
                                    : PixelIcon.notCalm,
                              ),
                          ]),
                        ),
                      ),
                    ),
                  if (_locked == null && _toast != null)
                    PixelPanel(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      child: Text(keepWords(_toast!),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: inkColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w700)),
                    ),
                  if (_locked != null)
                    PixelPanel(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      child: Text(
                          keepWords('${howToOpen(_locked!)} '
                              '(${pond.metIn(_blocking)}/${frogsIn(_blocking).length})'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: inkColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w700)),
                    ),
                ]),
              ),
            ),
          Positioned(
            left: 20,
            right: 20,
            top: pad.top + 28,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: _card != null
                  ? _WelcomeCard(
                      key: ValueKey(_card!.id),
                      title: '${_card!.name}를 데려왔어요',
                      line: _card!.line,
                      onTap: _closeCard,
                    )
                  : _opened != null && _splashed
                      ? _WelcomeCard(
                          key: ValueKey(_opened),
                          color: zoneColors[_opened]!,
                          title: '${_opened!.label} 존이 열렸어요!',
                          line: '눌러서 새 연못을 구경해 보세요',
                          onTap: _enterOpened,
                        )
                      : _gift != null
                          ? _WelcomeCard(
                              key: ValueKey(_gift),
                              icon: TreasureIcon(_gift!.from, size: 66),
                              title: treasures[_gift!.from]!.name,
                              line: '${treasures[_gift!.from]!.line}\n'
                                  '${pond.nameOf(_gift!.from)}의 선물'
                                  '${_gift!.first ? '' : ' (또 받았어요)'}'
                                  ' · 물방울 +${_gift!.drops}',
                              onTap: () => setState(() => _gift = null),
                            )
                          : const SizedBox(width: double.infinity),
            ),
          ),
        ]);
      }),
    );
  }

  Widget _bubble(FrogId id) {
    const width = 220.0;
    final at = _scene.toScreen(_placeOf(id) -
        Offset(_moment.camera, id == FrogId.kid ? 24 : 36));
    final screen = _scene.w * _scene.cell;
    return Positioned(
      left: (at.dx - width / 2).clamp(6.0, math.max(6.0, screen - width - 6)),
      bottom: _scene.h * _scene.cell - at.dy,
      width: width,
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IgnorePointer(
            child: PixelPanel(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              child: Text(keepWords(_words),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: inkColor,
                      fontSize: 14.5,
                      height: 1.3,
                      fontWeight: FontWeight.w700)),
            ),
          ),
          if (_offering && pond.snacks > 0) ...[
            const SizedBox(height: 4),
            PixelButton('주기 ${pond.snacks}',
                icon: PixelIcon.fly, onTap: () => _feed(id)),
          ],
        ]),
      ),
    );
  }

  Future<void> _openBook() async {
    final fresh = _freshTale;
    setState(() {
      _card = null;
      _gift = null;
      _freshTale = false;
    });
    await Navigator.of(context).push(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => BookScreen(pond: pond, zone: _zone, fresh: fresh),
      transitionsBuilder: (_, a, _, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard(
      {super.key,
      required this.title,
      required this.line,
      required this.onTap,
      this.icon,
      this.color = paperColor});

  final String title, line;
  final Widget? icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: PixelPanel(
            onTap: onTap,
            color: color,
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[icon!, const SizedBox(height: 10)],
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: inkColor,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(keepWords(line),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: inkColor.withValues(alpha: .8),
                      fontSize: 15,
                      height: 1.4)),
            ]),
          ),
        ),
      );
}

/// 개구리 위에서 잠깐 누르고 있으면 집는다. 물이나 풀숲에서는 나서지 않는다.
class _GrabRecognizer extends LongPressGestureRecognizer {
  _GrabRecognizer() : super(duration: const Duration(milliseconds: 230));

  bool Function(Offset local) hits = (_) => false;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      hits(event.localPosition) && super.isPointerAllowed(event);
}

/// 옆 연못으로 넘어가는 화살표.
class _TurnButton extends StatelessWidget {
  const _TurnButton({required this.back, required this.onTap});

  final bool back;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: back ? '이전 연못' : '다음 연못',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 56,
            child: Center(
              child: Transform.flip(flipX: !back, child: PixelIcon.turn),
            ),
          ),
        ),
      );
}
