import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'decor.dart';
import 'economy.dart';
import 'friendship.dart';
import 'frog_catalog.dart';
import 'incidents.dart';
import 'treasures.dart';

/// 저장소 경계. 테스트에서는 메모리 구현으로 바꿔 끼운다.
abstract interface class PondStore {
  Future<String?> read();
  Future<void> write(String data);
}

/// 누가 연못에 와 있고, 물방울이 얼마나 모였고, 누구를 데려오는 중인지를 관리한다.
///
/// 켜 둔 동안은 고요함만큼 불어나고, 꺼 둔 동안은 조금씩, 한 마리 값까지만
/// 쌓인다. 그래서 오래 꺼 두었다 켜도 살 수 있는 건 한 마리다.
class PondController extends ChangeNotifier {
  PondController({
    required this.store,
    DateTime Function()? clock,
    this.speed = 1,
  }) : _clock = clock ?? DateTime.now;

  static const _saveEvery = Duration(seconds: 10);

  final PondStore store;
  final DateTime Function() _clock;

  /// 개발용 시간 배속.
  final double speed;

  final Map<FrogId, DateTime> _met = {};

  /// 처음 목격한 때.
  final Map<IncidentId, DateTime> _tales = {};

  final Map<DecorId, DecorSpot> _decor = {};
  final Map<FrogId, int> _fed = {};
  final Map<FrogId, String> _names = {};
  int _snacks = 0;

  static const maxSnacks = 30, maxNameLength = 8;

  /// 물방울을 내고 개구리가 풀숲에 닿기까지.
  static const _onTheWay = Duration(milliseconds: 1500);

  /// 틱 사이가 이보다 벌어지면 그동안은 안 보고 있던 것이다.
  static const _glance = Duration(seconds: 10);

  /// 이 안에 돌아오면 고요함이 이어진다.
  static const _forgive = Duration(minutes: 3);

  final Map<Passer, DateTime> _passers = {};
  double _drops = 0;
  DateTime? _boughtAt;
  Duration _open = Duration.zero;
  bool _away = false;
  double _awayGain = 0;

  /// 이번에 비운 시간, 아직 안 연 선물을 둔 개구리, 받은 보물과 받은 때.
  Duration _gone = Duration.zero;
  final List<FrogId> _gifts = [];
  final Map<FrogId, DateTime> _treasures = {};
  late DateTime _lastSeen = _clock();
  late DateTime _lastSaved = _lastSeen;

  List<FrogSpec> get residents => [
    for (final f in frogCatalog)
      if (_met.containsKey(f.id)) f,
  ];

  bool hasMet(FrogId id) => _met.containsKey(id);
  DateTime? metAt(FrogId id) => _met[id];

  DateTime? witnessedAt(IncidentId id) => _tales[id];
  int get witnessed => _tales.length;

  /// 등장하는 개구리를 모두 만난 사건만 벌어진다.
  bool canHappen(Incident i) =>
      i.cast.every(hasMet) && (i.decor == null || _decor.containsKey(i.decor));

  // ── 소품 ──

  Map<DecorId, DecorSpot> get decor => Map.unmodifiable(_decor);
  bool owns(DecorId id) => witnessed >= decorOf(id).tales;

  void place(DecorId id, DecorSpot spot) {
    if (!owns(id)) return;
    _decor[id] = spot;
    _changed();
  }

  void putAway(DecorId id) {
    _decor.remove(id);
    _changed();
  }

  // ── 날벌레와 친해지기 ──

  int get snacks => _snacks;
  int fedTo(FrogId id) => _fed[id] ?? 0;
  int heartsOf(FrogId id) => heartsFor(fedTo(id));

  void catchSnack() {
    if (_snacks >= maxSnacks) return;
    _snacks++;
    _changed();
  }

  /// 날벌레 한 마리를 준다. 하트가 새로 찼으면 참.
  bool feed(FrogId id) {
    if (_snacks == 0 || !hasMet(id)) return false;
    final before = heartsOf(id);
    _snacks--;
    _fed[id] = fedTo(id) + 1;
    _drops += math.min(income * feedMinutes, treat(feedMinutes));
    _changed();
    return heartsOf(id) > before;
  }

  String nameOf(FrogId id) => _names[id] ?? specOf(id).name;
  bool hasNickname(FrogId id) => _names.containsKey(id);

  /// 별명을 짓는다. 비우면 원래 이름으로 돌아간다.
  void rename(FrogId id, String name) {
    if (heartsOf(id) < nameHearts) return;
    final clean = name.trim();
    if (clean.isEmpty) {
      _names.remove(id);
    } else {
      _names[id] = String.fromCharCodes(clean.runes.take(maxNameLength));
    }
    _changed();
  }

  List<String> talkOf(FrogId id) => [
        ...specOf(id).talk,
        if (heartsOf(id) >= talkHearts) closeTalk[id]!.$1,
      ];

  void _changed() {
    save();
    notifyListeners();
  }

  /// 지금까지 서로 만나게 해 준 짝의 수.
  int get pairs => _pairs.length;
  final Set<String> _pairs = {};

  static String _pairKey(FrogId a, FrogId b) =>
      ([a.name, b.name]..sort()).join('+');

  /// 둘을 만나게 했다. 처음이면 번 물방울, 아니면 0.
  int introduce(FrogId a, FrogId b) {
    if (!_pairs.add(_pairKey(a, b))) return 0;
    final n = treat(newPairMinutes);
    _drops += n;
    _changed();
    return n;
  }

  /// 사건을 끝까지 지켜봤다. 처음 본 것이면 참.
  ///
  /// [byHand]는 직접 붙여 놓아 벌어진 사건. 되풀이해서는 벌 수 없다.
  bool witness(IncidentId id, {bool byHand = false}) {
    final first = !_tales.containsKey(id);
    if (first || !byHand) {
      _drops += treat(first ? newTaleMinutes : oldTaleMinutes);
    }
    if (first) _tales[id] = _clock();
    _changed();
    return first;
  }

  int metIn(Rarity zone) => frogsIn(zone).where((f) => hasMet(f.id)).length;

  /// 앞 존의 개구리를 모두 만나야 다음 존이 열린다.
  bool isOpen(Rarity zone) =>
      frogCatalog.every((f) => f.rarity.index >= zone.index || hasMet(f.id));

  /// 다음에 찾아올 개구리. 모두 만났다면 null.
  FrogSpec? get next {
    for (final f in frogCatalog) {
      if (!_met.containsKey(f.id)) return f;
    }
    return null;
  }

  // ── 물방울과 고요함 ──

  int get drops => _drops.floor();

  /// 이 개구리가 1분에 만드는 물방울.
  double rateOf(FrogId id) {
    final base = dropsPerMinute[specOf(id).rarity]!;
    final atWork = _decor.keys.any((d) => decorOf(d).regular == id);
    return base * (1 + heartsOf(id) * heartBonus + (atWork ? decorBonus : 0));
  }

  /// 모두가 1분에 만드는 물방울. 고요함은 뺀 값.
  double get income => _met.keys.fold(0, (sum, id) => sum + rateOf(id));

  /// 놀아 주고 받는 물방울. [minutes]분 벌이를 넘지 않는다.
  int treat(double minutes) => treatWorth(minutes, income, cost);

  /// 다음 개구리의 값. 모두 만났다면 null.
  int? get cost => next == null ? null : costOf(next!.id);

  /// 이번에 켜 둔 시간과 고요함의 단계.
  Duration get open => _open;
  int get calm => calmStage(_open);

  /// 0..1. 가까울수록 풀숲이 더 흔들린다.
  double get approach {
    final c = cost;
    if (c == null) return 0;
    return bought ? 1 : math.min(1, _drops / c);
  }

  /// 지금처럼 켜 두기만 하면 살 수 있기까지. 이미 되면 0.
  Duration? get untilEnough {
    final c = cost;
    if (c == null) return null;
    final perMinute = income * calms[calm].gain * speed;
    return Duration(
        seconds: math.max(0, ((c - _drops) / perMinute * 60).ceil()));
  }

  bool get bought => _boughtAt != null;
  bool get canBuy => !bought && cost != null && _drops >= cost!;

  /// 물방울을 내고 다음 개구리를 데려온다. 모자라면 거짓.
  bool buy() {
    if (!canBuy) return false;
    _drops -= cost!;
    _boughtAt = _clock();
    _changed();
    return true;
  }

  /// 눌러서 모은 물방울 하나. 번 양을 돌려준다.
  int popBubble() {
    final n = bubbleWorth(income);
    _drops += n;
    _changed();
    return n;
  }

  DateTime? sawPasser(Passer p) => _passers[p];

  /// 지나가는 손님을 끝까지 봤다. 처음이면 참.
  bool greetPasser(Passer p) {
    final first = !_passers.containsKey(p);
    _passers.putIfAbsent(p, _clock);
    _drops += treat(passerMinutes);
    _changed();
    return first;
  }

  /// 화면을 떠났다. 돌아올 때까지는 꺼 둔 것으로 친다.
  void leave() {
    tick();
    _away = true;
    save();
  }

  void comeBack() {
    tick();
    _away = false;
    _leaveGifts(_gone);
    _gone = Duration.zero;
  }

  // ── 선물 ──

  /// 아직 열지 않은 선물을 두고 간 개구리들.
  List<FrogId> get gifts => List.unmodifiable(_gifts);
  DateTime? treasureAt(FrogId from) => _treasures[from];
  int get treasureCount => _treasures.length;

  /// 비운 시간만큼 선물이 놓인다. 쌓여도 셋까지, 못 받은 것 위주로.
  void _leaveGifts(Duration away) {
    final n = math.min(giftsFor(away), giftsAfter.length - _gifts.length);
    if (n <= 0) return;
    final luck = math.Random(_clock().millisecondsSinceEpoch);
    for (var i = 0; i < n; i++) {
      final can = [
        for (final id in _met.keys)
          if (!_gifts.contains(id)) id,
      ];
      if (can.isEmpty) break;
      final fresh = [
        for (final id in can)
          if (!_treasures.containsKey(id)) id,
      ];
      final pool = fresh.isNotEmpty && luck.nextDouble() < .75 ? fresh : can;
      _gifts.add(pool[luck.nextInt(pool.length)]);
    }
    _changed();
  }

  /// 선물을 연다. 처음 받는 보물인지와 함께 들어 있던 물방울 수.
  ({bool first, int drops})? openGift(FrogId from) {
    if (!_gifts.remove(from)) return null;
    final first = !_treasures.containsKey(from);
    final n = treat(first ? newGiftMinutes : oldGiftMinutes);
    _drops += n;
    _treasures.putIfAbsent(from, _clock);
    _changed();
    return (first: first, drops: n);
  }

  /// 자리를 비운 사이 모인 물방울. 한 번 물으면 비워진다.
  int takeAwayGain() {
    final n = _awayGain.floor();
    _awayGain = 0;
    return n;
  }

  bool get someoneWaiting =>
      _boughtAt != null &&
      _clock().difference(_boughtAt!).abs() >= _onTheWay;

  Future<void> load() async {
    try {
      final raw = await store.read();
      if (raw != null) _restore(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      // 저장이 깨졌어도 연못은 열려야 한다.
      debugPrint('저장을 읽지 못해 새 연못으로 시작합니다: $e');
      _met.clear();
      _tales.clear();
      _decor.clear();
      _fed.clear();
      _names.clear();
      _snacks = 0;
      _passers.clear();
      _gifts.clear();
      _pairs.clear();
      _treasures.clear();
      _drops = 0;
      _boughtAt = null;
      _lastSeen = _clock();
    }
    _met.putIfAbsent(frogCatalog.first.id, _clock);
    comeBack();
    await save();
  }

  void _restore(Map<String, dynamic> data) {
    final met = data['met'] as Map<String, dynamic>;
    for (final f in frogCatalog) {
      final at = met[f.id.name];
      if (at != null) {
        _met[f.id] = DateTime.fromMillisecondsSinceEpoch(at as int);
      }
    }
    // 목격담이 생기기 전의 저장에는 이 칸이 없다.
    final tales = data['tales'] as Map<String, dynamic>? ?? const {};
    for (final i in IncidentId.values) {
      final at = tales[i.name];
      if (at != null) {
        _tales[i] = DateTime.fromMillisecondsSinceEpoch(at as int);
      }
    }
    final decor = data['decor'] as Map<String, dynamic>? ?? const {};
    for (final d in DecorId.values) {
      if (decor[d.name] case [final int zone, final num x, final num y]) {
        _decor[d] = (
          zone: Rarity.values[zone],
          x: x.toDouble(),
          y: y.toDouble(),
        );
      }
    }
    final fed = data['fed'] as Map<String, dynamic>? ?? const {};
    final names = data['names'] as Map<String, dynamic>? ?? const {};
    for (final f in FrogId.values) {
      if (fed[f.name] case final int n) _fed[f] = n;
      if (names[f.name] case final String n) _names[f] = n;
    }
    _snacks = data['snacks'] as int? ?? 0;
    final passers = data['passers'] as Map<String, dynamic>? ?? const {};
    for (final p in Passer.values) {
      if (passers[p.name] case final int at) {
        _passers[p] = DateTime.fromMillisecondsSinceEpoch(at);
      }
    }
    final treasures = data['treasures'] as Map<String, dynamic>? ?? const {};
    for (final f in FrogId.values) {
      if (treasures[f.name] case final int at) {
        _treasures[f] = DateTime.fromMillisecondsSinceEpoch(at);
      }
    }
    _pairs.addAll([
      for (final p in data['pairs'] as List<dynamic>? ?? const []) p as String,
    ]);
    final byName = FrogId.values.asNameMap();
    for (final name in data['gifts'] as List<dynamic>? ?? const []) {
      if (byName[name] case final id? when _met.containsKey(id)) _gifts.add(id);
    }
    _drops = (data['drops'] as num?)?.toDouble() ?? _fromWaiting(data['waited']);
    if (data['invited'] case final int at when next != null) {
      _boughtAt = DateTime.fromMillisecondsSinceEpoch(at);
    }
    _lastSeen = DateTime.fromMillisecondsSinceEpoch(data['seen'] as int);
    // 켜기 전까지는 떠나 있던 셈이다.
    _away = true;
  }

  /// 물방울이 생기기 전의 저장: 기다린 만큼을 값의 같은 비율로 바꾼다.
  double _fromWaiting(Object? waited) {
    final n = next;
    if (n == null || waited is! int) return 0;
    final wait = Duration(minutes: 5 * n.id.index).inMilliseconds;
    return costOf(n.id) * math.min(1, waited / wait);
  }

  /// 마지막으로 본 뒤 흐른 시간을 반영한다. 자주 불러도 결과는 같다.
  void tick() {
    final now = _clock();
    final elapsed = now.difference(_lastSeen);
    final before = _lastSeen;
    _lastSeen = now;
    if (elapsed > Duration.zero) {
      final minutes = elapsed.inMicroseconds / 6e7 * speed;
      if (_away || elapsed > _glance) {
        if (elapsed > _forgive) _open = Duration.zero;
        if (_away) {
          _gone += elapsed;
        } else {
          // 켜 둔 채 노트북을 덮었다 연 경우. 떠난다는 말 없이 비운 셈이다.
          _leaveGifts(elapsed);
        }
        final gain = income * awayShare * minutes;
        final room = math.max(0.0, (cost ?? 0) - _drops);
        _drops += math.min(gain, room);
        _awayGain += math.min(gain, room);
      } else if (cost != null) {
        _drops += income * calms[calm].gain * minutes;
        _open += elapsed * speed;
      } else {
        _open += elapsed * speed;
      }
    }
    // 데려온 개구리가 막 풀숲에 닿았으면 알린다.
    if (_boughtAt case final at?
        when someoneWaiting && before.difference(at).abs() < _onTheWay) {
      notifyListeners();
    }
    if (now.difference(_lastSaved).abs() >= _saveEvery) save();
  }

  /// 풀숲에 닿은 개구리를 맞이한다. 아무도 없으면 null.
  FrogSpec? welcome() {
    final guest = next;
    if (!someoneWaiting || guest == null) return null;
    _met[guest.id] = _clock();
    _boughtAt = null;
    _changed();
    return guest;
  }

  Future<void> save() async {
    _lastSaved = _clock();
    try {
      await store.write(
        jsonEncode({
          'met': {
            for (final e in _met.entries)
              e.key.name: e.value.millisecondsSinceEpoch,
          },
          'tales': {
          for (final e in _tales.entries)
            e.key.name: e.value.millisecondsSinceEpoch,
        },
        'decor': {
          for (final e in _decor.entries)
            e.key.name: [e.value.zone.index, e.value.x, e.value.y],
        },
        'fed': {for (final e in _fed.entries) e.key.name: e.value},
        'names': {for (final e in _names.entries) e.key.name: e.value},
        'snacks': _snacks,
        'passers': {
          for (final e in _passers.entries)
            e.key.name: e.value.millisecondsSinceEpoch,
        },
        'treasures': {
          for (final e in _treasures.entries)
            e.key.name: e.value.millisecondsSinceEpoch,
        },
        'gifts': [for (final g in _gifts) g.name],
        'pairs': [..._pairs],
        'drops': _drops,
        if (_boughtAt case final at?) 'invited': at.millisecondsSinceEpoch,
          'seen': _lastSeen.millisecondsSinceEpoch,
        }),
      );
    } catch (e) {
      debugPrint('저장 실패: $e');
    }
  }
}
