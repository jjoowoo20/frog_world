import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'decor.dart';
import 'friendship.dart';
import 'frog_catalog.dart';
import 'incidents.dart';

/// 저장소 경계. 테스트에서는 메모리 구현으로 바꿔 끼운다.
abstract interface class PondStore {
  Future<String?> read();
  Future<void> write(String data);
}

/// 누가 연못에 와 있고, 다음 손님이 얼마나 가까이 왔는지를 관리한다.
///
/// 시간은 벽시계 기준으로 흐르고 "다음 한 마리" 몫까지만 쌓인다.
/// 그래서 오래 꺼 두었다 켜도 정확히 한 마리만 기다리고 있다.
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

  /// 새 목격담을 적으면 소문이 나서 다음 손님이 이만큼 일찍 온다.
  static const rumor = Duration(minutes: 5);
  static const maxSnacks = 30, maxNameLength = 8;
  Duration _waited = Duration.zero;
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

  /// 사건을 끝까지 지켜봤다. 처음 본 것이면 참.
  bool witness(IncidentId id) {
    if (_tales.containsKey(id)) return false;
    _tales[id] = _clock();
    if (next case final n?) {
      final wait = waitFor(n.id);
      final sooner = _waited + rumor;
      _waited = sooner > wait ? wait : sooner;
    }
    _changed();
    return true;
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

  /// 0..1. 가까울수록 풀숲이 더 흔들린다.
  double get approach {
    final n = next;
    if (n == null) return 0;
    final wait = waitFor(n.id);
    if (wait == Duration.zero) return 1;
    return math.min(1, _waited.inMilliseconds / wait.inMilliseconds);
  }

  /// 다음 개구리가 올 때까지 남은 실제 시간. 모두 만났다면 null.
  Duration? get remaining {
    final n = next;
    return n == null ? null : (waitFor(n.id) - _waited) * (1 / speed);
  }

  bool get someoneWaiting => next != null && approach >= 1;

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
      _waited = Duration.zero;
      _lastSeen = _clock();
    }
    _met.putIfAbsent(frogCatalog.first.id, _clock);
    tick();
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
    _waited = Duration(milliseconds: data['waited'] as int);
    _lastSeen = DateTime.fromMillisecondsSinceEpoch(data['seen'] as int);
  }

  /// 마지막으로 본 뒤 흐른 시간을 반영한다. 자주 불러도 결과는 같다.
  void tick() {
    final now = _clock();
    final elapsed = now.difference(_lastSeen);
    _lastSeen = now;
    final n = next;
    if (n != null && elapsed > Duration.zero) {
      final wasWaiting = someoneWaiting;
      final total = _waited + elapsed * speed;
      final wait = waitFor(n.id);
      _waited = total > wait ? wait : total;
      if (someoneWaiting != wasWaiting) notifyListeners();
    }
    if (now.difference(_lastSaved).abs() >= _saveEvery) save();
  }

  /// 풀숲에서 기다리던 개구리를 맞이한다. 아무도 없으면 null.
  FrogSpec? welcome() {
    if (!someoneWaiting) return null;
    final guest = next!;
    _met[guest.id] = _clock();
    _waited = Duration.zero;
    _lastSeen = _clock();
    save();
    notifyListeners();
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
        'waited': _waited.inMilliseconds,
          'seen': _lastSeen.millisecondsSinceEpoch,
        }),
      );
    } catch (e) {
      debugPrint('저장 실패: $e');
    }
  }
}
