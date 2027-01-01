import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../game/frog_catalog.dart';
import 'dots.dart';
import 'frog_sprites.dart';

/// 물이나 찻잔에 몸을 담근 개구리는 따로 앉을 자리가 필요 없다.
bool isSoaking(FrogId id) =>
    const {Seat.soak, Seat.cup}.contains(specOf(id).seat);

/// 개구리 한 마리를 제 버릇과 함께 그린다. 발밑 가운데가 원점, 단위는 도트.
///
/// [t]는 흐르는 시간(초), [tapped]는 마지막으로 눌린 뒤 지난 시간,
/// [night]는 0 낮, 1 밤.
void paintFrog(Canvas c, FrogId id, double t,
    {double tapped = 1e9, double night = 0, bool playingStone = false,
    bool still = false,
    bool drowsy = false}) {
  c.save();
  c.translate(-widthOf(id) / 2, -frogH.toDouble());
  final a = _Act(c, id, t, tapped, night)
    ..playingStone = playingStone
    ..still = still
    ..drowsy = drowsy;
  switch (id) {
    case FrogId.tree:
      a.tree();
    case FrogId.sleepy:
      a.sleepy();
    case FrogId.lotus:
      a.lotus();
    case FrogId.tangerine:
      a.tangerine();
    case FrogId.fishing:
      a.fishing();
    case FrogId.pond:
      a.pond();
    case FrogId.kid:
      a.kid();
    case FrogId.blush:
      a.blush();
    case FrogId.umbrella:
      a.umbrella();
    case FrogId.moss:
      a.moss();
    case FrogId.mud:
      a.mud();
    case FrogId.pebble:
      a.pebble();
    case FrogId.mushroom:
      a.mushroom();
    case FrogId.yawn:
      a.yawn();
    case FrogId.chubby:
      a.chubby();
    case FrogId.strawberry:
      a.strawberry();
    case FrogId.drop:
      a.dropFrog();
    case FrogId.scarf:
      a.scarf();
    case FrogId.book:
      a.book();
    case FrogId.bee:
      a.bee();
    case FrogId.teacup:
      a.teacup();
    case FrogId.blossom:
      a.blossom();
    case FrogId.snowman:
      a.snowman();
    case FrogId.guitar:
      a.guitar();
    case FrogId.glass:
      a.glass();
    case FrogId.cloud:
      a.cloud();
    case FrogId.firefly:
      a.firefly();
    case FrogId.moon:
      a.moon();
    case FrogId.galaxy:
      a.galaxy();
    case FrogId.grandpa:
      a.grandpa();
  }
  c.restore();
}

/// 풀숲에서 튀어나와 날아가는 모습.
void paintFlyingFrog(Canvas c, FrogId id) {
  c.save();
  if (id == FrogId.kid) {
    kidSprite(blink: false, jumping: true).draw(c, -8, -12);
  } else {
    c.translate(-widthOf(id) / 2, -frogH.toDouble());
    bodySprite(id, jumping: true).draw(c, 0, headH);
    headSprite(id, Eyes.wide).draw(c, 0, 0);
    prop('mouth', openMouth).draw(c, widthOf(id) ~/ 2 - 3, 7);
    paintHat(c, id, 0);
  }
  c.restore();
}

/// 물 위로 눈만 내놓고 헤엄치는 모습. 수면 가운데가 원점.
void paintSwimmingFrog(Canvas c, FrogId id, double t,
    {required int look, bool croak = false, bool resting = false}) {
  final half = widthOf(id) ~/ 2;
  final beat = resting ? 1.9 : .9;
  final dip = t % beat < beat * .4 ? 1 : 0;
  final blink = t % 3.3 < .18;
  c.save();
  c.clipRect(const Rect.fromLTRB(-34, -40, 34, 0));
  if (id == FrogId.kid) {
    kidSprite(blink: blink, jumping: false).draw(c, -8, -7 + dip);
  } else {
    c.translate(-half.toDouble(), -headH + 2.0 + dip);
    final eyes = blink
        ? Eyes.blink
        : look < 0
            ? Eyes.left
            : look > 0
                ? Eyes.right
                : resting
                    ? Eyes.happy
                    : Eyes.dots;
    headSprite(id, eyes).draw(c, 0, 0);
    if (croak) prop('mouth', openMouth).draw(c, half - 3, 5);
    paintHat(c, id, 0);
  }
  c.restore();
  // 몸이 물에 잠긴 자리
  final w = (id == FrogId.kid ? 8 : half) + 2 + dip;
  box(c, -w, -1, w * 2, 1, 0xF2FFFB, .9);
  box(c, -w + 3, 0, w * 2 - 6, 1, 0x3F7F92, .45);
  box(c, -w - 3, 0, 3, 1, 0xF2FFFB, .6);
  box(c, w, 0, 3, 1, 0xF2FFFB, .6);
}

/// 풀숲 위로 빼꼼 내민 머리.
void paintPeekingHead(Canvas c, FrogId id, double t) {
  final blink = t % 3.1 < .2;
  if (id == FrogId.kid) {
    kidSprite(blink: blink, jumping: false).draw(c, -8, 2);
    return;
  }
  final look = (t * .7).floor() % 3;
  headSprite(
          id,
          blink
              ? Eyes.blink
              : const [Eyes.left, Eyes.dots, Eyes.right][look])
      .draw(c, -widthOf(id) ~/ 2, 0);
}

/// 벚꽃 한 송이.
Sprite get _sakura => Sprite.of('sakura', 13, 13, (d) {
      for (var i = 0; i < 5; i++) {
        final a = -math.pi / 2 + i * math.pi * 2 / 5;
        d.blob(6.5 + math.cos(a) * 3, 6.5 + math.sin(a) * 3, 2.4, 2.4, 0xF9A8C0);
        d.blob(6.5 + math.cos(a) * 2.6, 6.5 + math.sin(a) * 2.6, 1.4, 1.4,
            0xFFD3DF);
      }
      d.blob(6.5, 6.5, 1.3, 1.3, 0xF7CB52);
      d.outline(ink);
    });

/// 머리에 얹는 것. (이름, 그림, 왼쪽 칸, 위쪽 칸)
const _hats = <FrogId, (String, List<String>, int, int)>{
  FrogId.sleepy: ('nightcap', nightcap, 8, -3),
  FrogId.lotus: ('leafhat', leafHat, -2, -9),
  FrogId.tangerine: ('orange', orange, 11, -5),
  FrogId.fishing: ('straw', strawHat, 8, -3),
  FrogId.umbrella: ('umbrella', umbrella, 0, -12),
  FrogId.moss: ('mosstuft', mossTuft, 10, -3),
  FrogId.mushroom: ('mushroom', mushroomCap, 2, -5),
  FrogId.drop: ('droplet', droplet, 12, -1),
  FrogId.bee: ('antennae', antennae, 10, -2),
  FrogId.firefly: ('antennae', antennae, 10, -2),
  FrogId.snowman: ('tophat', topHat, 9, -2),
  FrogId.moon: ('crescent', crescent, 12, -4),
};

void paintHat(Canvas c, FrogId id, int dy) {
  if (_hats[id] case (final name, final art, final x, final y)) {
    prop(name, art).draw(c, x, y + dy);
  }
  if (id == FrogId.blossom) _sakura.draw(c, 17, -5 + dy);
  if (id == FrogId.snowman) prop('carrot', carrot).draw(c, 13, 5 + dy);
  if (id == FrogId.grandpa) {
    prop('beard', beard).draw(c, 7, 9 + dy);
    prop('brow', brow).draw(c, 2, 1 + dy);
    prop('brow', brow).draw(c, 22, 1 + dy);
  }
}

class _Act {
  _Act(this.c, this.id, this.t, this.tapped, this.night)
      : mid = widthOf(id) ~/ 2;

  final Canvas c;
  final FrogId id;
  final double t, tapped, night;

  /// 사건 때문에 끝까지 돌인 척해야 하는 중.
  bool playingStone = false;

  /// 소품이 대신 움직여 주니 제자리에 있는 중.
  bool still = false;

  /// 연못이 고요해서 꾸벅꾸벅 조는 중.
  bool drowsy = false;

  /// 몸 가운데 칸.
  final int mid;

  /// 눌리면 폴짝, 입을 벌려 개굴.
  int get hop => tapped < .5 ? (math.sin(tapped / .5 * math.pi) * 7).round() : 0;
  bool get croaking => tapped < .9;
  bool get blinking {
    final n = (t / 3.7).floor();
    final x = t - n * 3.7 - hash(n * 7 + id.index) * 2.5;
    return x > 0 && x < .16 || hash(n + id.index) > .7 && x > .32 && x < .46;
  }

  /// 숨쉬기: 머리가 한 칸 내려갔다 올라온다.
  int breath([double period = 1.9]) => t % period < period * .45 ? 1 : 0;

  /// 흔한 눈: 가끔 두리번거리고 깜빡인다.
  Eyes get idleEyes {
    if (drowsy && t * .045 % 1 < .55) return Eyes.asleep;
    if (blinking) return Eyes.blink;
    return switch ((t * .35 + id.index * .4).floor() % 5) {
      1 => Eyes.left,
      3 => Eyes.right,
      _ => Eyes.dots,
    };
  }

  /// 몸통과 머리와 모자를 그리고, 머리가 옮겨진 칸 수를 돌려준다.
  int frog(
      {required Eyes eyes,
      int? headDy,
      int lift = 0,
      int hatDy = 0,
      bool hat = true}) {
    final dy = -hop - lift;
    final head = dy + (hop > 0 ? 0 : (headDy ?? breath()));
    bodySprite(id, jumping: hop > 2).draw(c, 0, headH + dy);
    headSprite(id, eyes).draw(c, 0, head);
    if (croaking) prop('mouth', openMouth).draw(c, mid - 3, 7 + head);
    if (hat) paintHat(c, id, head + hatDy);
    return head;
  }

  // 청개구리: 날벌레를 좇다가 혀를 쏙
  void tree() {
    const cycle = 12.0, snap = 8.4;
    final x = t % cycle;
    final near = 1 - smooth(1, 3, x);
    final calm = 1 - smooth(snap - 1.2, snap - .3, x) * .8;
    final fx = 36 + math.cos(x * 2) * 9 * calm + near * 34;
    final fy = -4 + math.sin(x * 2.9) * 6 * calm - near * 24;
    final flying = x > .8 && x < snap + .16;
    final licking = x > snap && x < snap + .32;
    final happy = x > snap + .4 && x < snap + 2;
    frog(
      eyes: happy
          ? Eyes.happy
          : x > snap - .7 && x <= snap + .4
              ? Eyes.wide
              : blinking
                  ? Eyes.blink
                  : flying
                      ? Eyes.right
                      : Eyes.dots,
      headDy: happy ? (x * 6).floor() % 2 : null,
    );
    if (licking) {
      const from = Offset(17, 8);
      final reach = x < snap + .16 ? 1.0 : .5;
      final tip = Offset.lerp(from, Offset(fx, fy), reach)!;
      final n = math.max((tip.dx - from.dx).abs(), (tip.dy - from.dy).abs());
      for (var i = 0; i <= n; i++) {
        final p = Offset.lerp(from, tip, i / n)!;
        box(c, p.dx - 1, p.dy - 1, 4, 4, ink);
      }
      for (var i = 0; i <= n; i++) {
        final p = Offset.lerp(from, tip, i / n)!;
        box(c, p.dx, p.dy, 2, 2, 0xF58A9A);
      }
    }
    if (flying) {
      box(c, fx, fy, 2, 1, ink);
      final up = (t * 12).floor().isEven ? -1 : 0;
      box(c, fx - 1, fy + up, 1, 1, 0xFFFFFF);
      box(c, fx + 2, fy + up, 1, 1, 0xFFFFFF);
    }
  }

  // 졸린 개구리: 콧방울이 부풀다 터진다
  void sleepy() {
    const cycle = 10.0, pop = 8.0;
    final x = t % cycle;
    final awake = x > pop && x < pop + 1.2 || tapped < 1.4;
    final nod = awake ? -1 : (x / pop * 2).floor().clamp(0, 2);
    final slow = t % 2.6 < 1.3 ? 1 : 0;
    bodySprite(id).draw(c, 0, headH);
    headSprite(id, awake ? Eyes.half : Eyes.asleep)
        .draw(c, 0, awake ? 0 : math.max(nod, slow));
    final head = awake ? 0 : math.max(nod, slow);
    paintHat(c, id, head);
    if (x < pop && tapped > 1.4) {
      final r = (x / pop * 4 + slow * .6).round();
      if (r > 0) _bubble(18 + r, 7 + head + r ~/ 2, r);
    } else if (x > pop && x < pop + .3) {
      for (final (dx, dy) in const [
        (-5, 0), (5, 0), (0, -5), (0, 5), (-4, -4), (4, -4), (4, 4), (-4, 4),
      ]) {
        box(c, 22 + dx, 9 + dy, 1, 1, 0xFFFFFF);
      }
    }
    if (awake) return;
    for (var i = 0; i < 2; i++) {
      final k = (t * .24 + i / 2) % 1;
      final big = k > .5;
      Sprite.art(('z', big), big ? _bigZ : _smallZ, const {'w': 0x5E6FB0})
          .draw(c, 31 + k * 9 + (k * 6).floor() % 2, -4 - k * 18,
              alpha: k > .88 ? .5 : 1);
    }
  }

  static const _smallZ = ['wwww', '..w.', '.w..', 'wwww'];
  static const _bigZ = ['wwwww', '...w.', '..w..', '.w...', 'wwwww'];

  void _bubble(int x, int y, int r) => Sprite.of(('bubble', r), 13, 13, (d) {
        d.blob(6.5, 6.5, r + .5, r + .5, 0xD9F1F8, 0x7FB1C8);
        if (r > 1) d.set(6 - r ~/ 2, 6 - r ~/ 2, 0xFFFFFF);
      }, ox: 6, oy: 6).draw(c, x, y);

  // 연잎 쓴 개구리: 부끄러우면 푹 눌러쓴다
  void lotus() {
    final x = t % 13;
    final shy = x > 7 && x < 11 || tapped > .6 && tapped < 2.4;
    final peek = x > 9 && x < 10.2 || tapped > 1.5 && tapped < 2.2;
    final down = !shy ? 0 : peek ? 2 : 5;
    frog(
      eyes: peek
          ? ((t * 2.5).floor().isEven ? Eyes.left : Eyes.right)
          : blinking
              ? Eyes.blink
              : Eyes.dots,
      headDy: shy ? 2 : null,
      hatDy: down,
    );
    // 잎끝에서 똑 떨어지는 물방울
    final k = (t * .3) % 1;
    if (!shy && k > .5) {
      final fall = (k - .5) * 2;
      box(c, 0, 2 + fall * fall * 16, 1, 2, 0xE4F8FF);
    }
  }

  // 귤 얹은 개구리: 반신욕
  void tangerine() {
    final x = t % 11;
    final bob = 8 + (t % 2.4 < 1.2 ? 1 : 0);
    final slip = x > 5.5 && x < 8.8;
    final roll = slip ? (math.sin((x - 5.5) * 3.8) * 3).round() : 0;
    // 물에 비친 턱
    Sprite.of('soak', 40, 8, (d) {
      d.blob(20, 3, 15, 3, 0xB9D8BE);
    }, ox: 5).draw(c, 0, 17);
    c.save();
    c.clipRect(const Rect.fromLTWH(-20, -40, 80, 59), doAntiAlias: false);
    headSprite(id, slip ? Eyes.wide : Eyes.happy).draw(c, 0, bob);
    if (croaking) prop('mouth', openMouth).draw(c, 12, 6 + bob);
    c.restore();
    prop('orange', orange).draw(c, 11 + roll, -5 + bob - (roll.abs() == 3 ? 1 : 0));
    // 물결
    final wide = (t * 1.2).floor() % 3;
    box(c, -3 - wide, 18, 6, 1, 0xEAFBF6);
    box(c, 27 + wide, 18, 6, 1, 0xEAFBF6);
    box(c, 3, 21 + (wide == 1 ? 1 : 0), 24, 1, 0xC3EAE4);
    // 김
    for (var i = 0; i < 4; i++) {
      final k = (t * .2 + i / 4) % 1;
      final sway = (k * 5 + i).floor().isEven ? 0 : 1;
      if (k < .85) {
        box(c, -2 + i * 11 + sway, 12 - k * 22, k > .4 ? 2 : 1, 2, 0xFFFFFF,
            .75 - k * .6);
      }
    }
  }

  // 낚시하는 개구리: 대부분 장화
  void fishing() {
    const cycle = 16.0, bite = 8.0, pull = 9.4, release = 14.2;
    final n = (t / cycle).floor();
    final x = t % cycle;
    final biting = x > bite && x < pull;
    final up = x > pull && x < release;
    final lucky = n % 3 == 1;
    final head = hop > 0 ? -hop : breath();
    frog(
      eyes: up
          ? (lucky ? Eyes.happy : Eyes.meh)
          : biting
              ? Eyes.wide
              : blinking
                  ? Eyes.blink
                  : Eyes.right,
    );
    if (up && lucky && !croaking) prop('mouth', openMouth).draw(c, 12, 7 + head);
    // 낚싯대
    final dy = -hop + (biting && (t * 12).floor().isEven ? 1 : 0);
    const len = 17;
    final rise = up ? 1.35 : .8;
    for (var i = 0; i < len; i++) {
      final ry = 12 - (i * rise).round() + dy;
      final tall = up ? 2 : 1;
      box(c, 26 + i, ry - tall + 1, 1, tall, 0x9A6840);
      box(c, 27 + i, ry - tall + 1, 1, tall, 0x6B4229);
    }
    final tipY = 12 - ((len - 1) * rise).round() + dy;
    final endY = up ? tipY + 11 : 17 + (biting ? 1 : 0);
    box(c, 44, tipY, 1, endY - tipY, 0xFFFFFF);
    if (up) {
      final swing = (t * 2).floor().isEven ? 0 : 1;
      if (lucky) {
        prop('fish', fish).draw(c, 41 + swing, endY);
      } else {
        prop('boot', boot).draw(c, 41 + swing, endY);
        final k = (t * 1.3) % 1;
        box(c, 43, endY + 8 + k * 9, 1, 1, 0xE4F8FF);
      }
    } else {
      final sink = biting && (t * 8).floor().isEven ? 1 : 0;
      box(c, 43, endY + sink, 3, 1, 0xE0695A);
      if (sink == 0) box(c, 43, endY + 1, 3, 1, 0xFFFFFF);
      final wide = biting ? 5 : 2 + (t * 1.5).floor() % 2;
      box(c, 43 - wide - 1, endY + 2, wide, 1, 0xEAFBF6);
      box(c, 47, endY + 2, wide, 1, 0xEAFBF6);
    }
  }

  // ── 여기부터 한 화면에 다섯 마리씩 늘어나는 식구들 ──

  /// [every]초마다 [length]초 동안 참.
  bool during(double every, double length, [double from = 0]) {
    final x = t % every;
    return x >= from && x < from + length;
  }

  void _note(double phase, int x, int y) {
    final k = (t * .4 + phase) % 1;
    if (k > .85) return;
    prop('note', note)
        .draw(c, x + (k * 6).floor() % 2 + k * 6, y - k * 16);
  }

  void _drip(int x, int y, int fall, double phase, int color) {
    final k = (t * .6 + phase) % 1;
    box(c, x, y + k * k * fall, 1, k > .15 ? 2 : 1, color);
  }

  void _spark(int x, int y, double phase, [int color = 0xFFFFFF]) {
    final k = (t * .6 + phase) % 1;
    if (k > .5) return;
    if (k > .15 && k < .35) {
      box(c, x - 1, y, 3, 1, color);
      box(c, x, y - 1, 1, 3, color);
    } else {
      box(c, x, y, 1, 1, color);
    }
  }

  // 참개구리: 볼을 부풀려 한 음으로 열창
  void pond() {
    final singing = during(8, 4, 2);
    final puff = singing && (t * 2.5).floor().isEven;
    final head = frog(eyes: singing ? Eyes.happy : idleEyes, headDy: puff ? 0 : null);
    if (puff && !croaking) {
      Sprite.of('puff', 16, 11, (d) => d.blob(8, 5.5, 7, 5, 0xFFFDF0, ink))
          .draw(c, 7, 9 + head);
    }
    if (singing) {
      _note(0, 31, 4);
      _note(.5, 35, 8);
    }
  }

  // 꼬마 개구리: 가만히 못 있는다
  void kid() {
    final side = (t * .55).floor() % 4;
    final k = (t * 2.2) % 1;
    final up = (still ? 0 : (math.sin(k * math.pi) * 6).round()) + hop;
    final x = 7 + (still ? 0 : const [-6, 0, 6, 0][side]);
    kidSprite(blink: during(2.3, .15), jumping: up > 2).draw(c, x, 9 - up);
    if (croaking) box(c, x + 7, 14 - up, 2, 2, 0x8C3B49);
  }

  // 볼 빨간 개구리: 보고 있으면 점점 빨개진다
  void blush() {
    final hot = during(9, 4, 4) || tapped < 2.5;
    final head = frog(
        eyes: hot
            ? ((t * 2).floor().isEven ? Eyes.left : Eyes.right)
            : idleEyes);
    if (!hot) return;
    for (final x in const [1, 24]) {
      box(c, x, 6 + head, 5, 3, 0xF25C68, .75);
    }
    for (var i = 0; i < 3; i++) {
      final k = (t * .7 + i / 3) % 1;
      if (k < .7) box(c, 7 + i * 8 + (k * 4).floor() % 2, -2 - k * 9, 1, 2, 0xFFFFFF, .85);
    }
    if (tapped < 2.5) prop('heart', heart).draw(c, 28, -5 - tapped * 3);
  }

  // 우산 쓴 개구리: 여기만 비가 온다
  void umbrella() {
    final head = -hop + (hop > 0 ? 0 : breath());
    box(c, 14, -4 + head, 2, 8, ink);
    frog(eyes: idleEyes);
    for (var i = 0; i < 9; i++) {
      final k = (t * 1.3 + hash(i)) % 1;
      final x = -3 + i * 4.4;
      box(c, x, -26 + k * 14, 1, 2, 0x7FC4E8);
      final out = i.isEven ? -3 : 32;
      box(c, out + (i % 3), -8 + k * 25, 1, 2, 0x7FC4E8);
    }
  }

  // 이끼 개구리: 머리 꽃에 나비가 앉는다
  void moss() {
    final still = during(9, 6);
    frog(
        eyes: still ? (blinking ? Eyes.asleep : Eyes.dots) : Eyes.asleep,
        headDy: t % 5 < 2.5 ? 0 : 1);
    final x = t % 14;
    final away = 1 - smooth(1, 4, x) * (1 - smooth(10, 12.5, x));
    final flap = away > .05 ? (t * 8).floor().isEven : (t * 1.5).floor().isEven;
    final bx = 13 + away * 34 + math.sin(t * 3) * away * 5;
    final by = -7 - away * 12 + math.cos(t * 2.3) * away * 4 - hop;
    if (away < .98) {
      flap
          ? prop('butterfly', butterfly).draw(c, bx, by)
          : box(c, bx + 2, by, 1, 3, 0xE59BB8);
    }
  }

  // 진흙 개구리: 뚝뚝, 뽀글
  void mud() {
    frog(eyes: during(6, 1.6, 3) ? Eyes.happy : idleEyes);
    _drip(5, 9, 9, 0, 0x7A543B);
    _drip(24, 8, 10, .4, 0x7A543B);
    _drip(15, 12, 6, .7, 0x7A543B);
    for (var i = 0; i < 3; i++) {
      final k = (t * .5 + i / 3) % 1;
      final r = k < .8 ? 1 + (k * 3).floor() : 0;
      if (r > 0) {
        Sprite.of(('mudbubble', r), 9, 9,
            (d) => d.blob(4.5, 4.5, r + .5, r + .5, 0xB98F6A, 0x6B4A36),
            ox: 4, oy: 4).draw(c, const [-4, 33, 12][i], const [18, 16, 22][i]);
      }
    }
  }

  // 조약돌 개구리: 돌인 척
  void pebble() {
    final hiding = (during(9, 5.5) || playingStone) && tapped > 1.5;
    if (!hiding) {
      frog(eyes: during(9, 1.2, 5.6) ? Eyes.half : idleEyes);
      return;
    }
    Sprite.of('pebble', 34, 20, (d) {
      d.blob(17, 12, 15, 9, 0xBFC5BE);
      d.blob(15, 9.5, 11, 5.5, 0xD3D8D0);
      d.box(0, 19, 34, 1, -1);
      for (final (x, y) in const [(9, 8), (21, 7), (25, 13), (12, 15), (18, 11), (6, 13)]) {
        d.box(x, y, 2, 1, 0x949E9B);
      }
      d.box(24, 16, 5, 1, 0x8FBF70);
      d.outline(ink);
    }).draw(c, -2, 1);
    // 슬쩍 뜬 실눈
    if (during(9, .9, 3.4)) {
      box(c, 9, 9, 3, 1, ink);
      box(c, 18, 9, 3, 1, ink);
    }
  }

  // 버섯 모자 개구리: 포자가 솔솔
  void mushroom() {
    final sway = during(5, .5) ? 1 : 0;
    frog(eyes: idleEyes, hatDy: -sway);
    for (var i = 0; i < 5; i++) {
      final k = (t * .22 + i / 5) % 1;
      final x = -4 + i * 9 + math.sin(t + i * 2) * 3;
      if (k < .9) box(c, x, 1 + k * 15, 1, 1, i.isEven ? 0xFFE9B0 : 0xFFFFFF);
    }
  }

  // 하품하는 개구리
  void yawn() {
    final x = t % 7;
    final open = x > 3 && x < 5 || tapped < 1.2;
    final head = frog(
        eyes: open ? Eyes.asleep : (x > 2.2 && x < 5.8 ? Eyes.meh : idleEyes),
        headDy: open ? -1 : null);
    if (open) {
      prop('bigmouth', bigMouth).draw(c, 11, 6 + head);
      box(c, 2, 6 + head, 1, 2, 0xD9F1F8);
      box(c, 27, 6 + head, 1, 2, 0xD9F1F8);
    }
  }

  // 통통한 개구리: 배가 출렁
  void chubby() {
    final jiggle = (t * 1.6).floor().isEven ? 0 : 1;
    final head = frog(eyes: during(8, 2, 3) ? Eyes.happy : idleEyes, headDy: jiggle);
    if (hop > 0) return;
    // 접힌 뱃살
    box(c, 13 - jiggle, 14, 12 + jiggle * 2, 1, 0xE3D3AC);
    if (during(8, 2, 3)) {
      box(c, 34, 8 + head, 2, 1, 0xFFFFFF);
      box(c, 37, 6 + head, 3, 2, 0xFFFFFF, .8);
    }
  }

  // 딸기우유 개구리: 쪼옵
  void strawberry() {
    final sip = during(6, 2.4, 2) && !croaking;
    final head = frog(eyes: sip ? Eyes.happy : idleEyes);
    final y = 11 - hop;
    for (var i = 0; i < 6; i++) {
      // 입에서 우유갑까지 휘어진 빨대
      box(c, 18 + i, 8 + head + (i > 2 ? 0 : 0), 1, 1,
          sip && (t * 8).floor() % 6 == 5 - i ? 0xF27F9B : 0xFFFFFF);
    }
    box(c, 24, 8 + head, 1, y - 8 - head + 1, 0xFFFFFF);
    prop('carton', carton).draw(c, 21, y);
    if (sip) {
      box(c, 1, 7 + head, 4, 2, 0xF25C7F, .6);
      box(c, 25, 7 + head, 4, 1, 0xF25C7F, .6);
    }
  }

  // 물방울 개구리: 방울이가 통통
  void dropFrog() {
    final k = (t * 1.1) % 1;
    final up = (math.sin(k * math.pi) * 9).round();
    final head = frog(
        eyes: up > 6 ? Eyes.wide : idleEyes, headDy: k < .15 ? 1 : 0, hat: false);
    prop('droplet', droplet).draw(c, 12, -1 + head - up);
    if (k < .2) {
      box(c, 9, 0 + head, 1, 1, 0xE4F8FF);
      box(c, 20, 0 + head, 1, 1, 0xE4F8FF);
    }
  }

  // 목도리 두른 개구리: 바람 없이도 휘날린다
  void scarf() {
    final head = frog(eyes: during(7, 1.5, 4) ? Eyes.happy : idleEyes);
    final y = 10 + math.min(0, head);
    final wave = (t * 5).floor();
    for (var i = 0; i < 13; i++) {
      final dy = const [0, 1, 1, 0, -1, -1][(i ~/ 2 + wave) % 6];
      box(c, 25 + i, y - 1 + dy - i ~/ 5, 1, 5, ink);
    }
    for (var i = 0; i < 12; i++) {
      final dy = const [0, 1, 1, 0, -1, -1][(i ~/ 2 + wave) % 6];
      box(c, 25 + i, y + dy - i ~/ 5, 1, 3, i % 4 < 2 ? 0xE0695A : 0xFFF1DC);
    }
    box(c, 3, y - 1, 24, 5, ink);
    for (var i = 0; i < 22; i++) {
      box(c, 4 + i, y, 1, 3, i % 4 < 2 ? 0xE0695A : 0xFFF1DC);
    }
  }

  // 책 읽는 개구리
  void book() {
    final x = t % 9;
    final laugh = x > 7;
    final head = frog(
        eyes: laugh ? Eyes.happy : ((t * .8).floor().isEven ? Eyes.left : Eyes.right));
    // 동그란 안경
    for (final gx in const [2, 21]) {
      box(c, gx, 2 + head, 7, 1, 0x6B4229);
      box(c, gx, 7 + head, 7, 1, 0x6B4229);
      box(c, gx - 1, 3 + head, 1, 4, 0x6B4229);
      box(c, gx + 7, 3 + head, 1, 4, 0x6B4229);
    }
    box(c, 10, 4 + head, 10, 1, 0x6B4229);
    final y = 11 - hop;
    prop('book', bookOpen).draw(c, 6, y);
    final turn = x % 3.5;
    if (turn < .4) box(c, turn < .2 ? 17 : 12, y - 1, 2, 6, 0xFFFFFF);
  }

  // 꿀벌 개구리: 세 뼘쯤 난다
  void bee() {
    final flying = during(7, 4, 2);
    final lift = flying ? 5 + (t * 3).floor() % 2 : 0;
    final flap = (t * 12).floor().isEven;
    Sprite.of(('beewing', flap), 46, 14, (d) {
      for (final (x, tilt) in const [(8.0, -1), (38.0, 1)]) {
        final y = flap ? 5.0 : 9.0;
        d.blob(x, y, 7, flap ? 4.5 : 3, 0xEFFAFF, 0x8FB4C4);
        d.set(x.round() + tilt, y.round() - 1, 0xFFFFFF);
      }
    }).draw(c, -8, 5 - lift - hop, alpha: .85);
    frog(eyes: flying ? Eyes.happy : idleEyes, lift: lift);
  }

  // 찻잔 속 개구리: 우러나는 중
  void teacup() {
    final bob = t % 2.8 < 1.4 ? 1 : 0;
    final happy = !during(8, 2, 5);
    Sprite.of('saucer', 50, 10, (d) {
      d.blob(25, 6, 23, 3.8, 0x5C9DAE);
      d.blob(25, 4.5, 23, 4, 0xFFF9EC, 0xC9B79A);
    }).draw(c, -10, 13);
    headSprite(id, happy ? Eyes.happy : idleEyes).draw(c, 0, -3 + bob - hop);
    if (croaking) prop('mouth', openMouth).draw(c, 12, 4 + bob - hop);
    Sprite.of('teacup', 48, 16, (d) {
      for (var y = 0; y < 13; y++) {
        final cut = y < 6 ? 0 : (y - 5) * (y - 5) ~/ 6 + 1;
        d.box(4 + cut, 1 + y, 34 - cut * 2, 1, y > 9 ? 0xE9DCC4 : 0xFFF9EC);
      }
      d.box(4, 1, 34, 2, 0xB8764A);
      d.box(4, 3, 34, 1, 0xE9DCC4);
      for (final x in const [9, 19, 29]) {
        d.stamp(heart, x, 6, const {'f': 0xF59AA8});
      }
      // 손잡이
      d.box(38, 4, 5, 2, 0xFFF9EC);
      d.box(41, 5, 2, 5, 0xFFF9EC);
      d.box(36, 9, 6, 2, 0xFFF9EC);
      d.outline(ink);
    }).draw(c, -6, 4);
    // 잔을 붙든 앞발
    for (final x in const [6, 21]) {
      box(c, x, 4, 4, 3, ink);
      box(c, x + 1, 4, 2, 2, looks[id]!.skin);
    }
    for (var i = 0; i < 3; i++) {
      final k = (t * .25 + i / 3) % 1;
      if (k < .85) {
        box(c, -3 + i * 17 + (k * 5).floor() % 2, 1 - k * 18, 1, 3, 0xFFFFFF, .8 - k * .6);
      }
    }
  }

  // 벚꽃 개구리: 늘 4월
  void blossom() {
    frog(eyes: during(7, 2, 3) ? Eyes.happy : idleEyes);
    for (var i = 0; i < 6; i++) {
      final k = (t * .16 + i / 6) % 1;
      final x = 38 - i * 5 - k * 22 + math.sin(t * 1.5 + i) * 3;
      box(c, x, -12 + k * 32, (t * 3 + i).floor().isEven ? 2 : 1, 1,
          i.isEven ? 0xF9A8C0 : 0xFFD9E3);
    }
  }

  // 눈사람 개구리: 눈을 뿌리며 버틴다
  void snowman() {
    final sweat = night < .5 && during(8, 3, 4);
    final head = frog(eyes: sweat ? Eyes.meh : idleEyes);
    if (hop < 3) {
      box(c, 14, 13, 2, 1, ink);
      box(c, 14, 16, 2, 1, ink);
    }
    if (sweat) _drip(26, 3 + head, 14, 0, 0x8CCDEB);
    for (var i = 0; i < 7; i++) {
      final k = (t * .2 + hash(i + 3)) % 1;
      box(c, -5 + i * 6.5 + math.sin(t + i) * 2, -14 + k * 33, i % 3 == 0 ? 2 : 1,
          i % 3 == 0 ? 2 : 1, 0xFFFFFF);
    }
  }

  // 기타 치는 개구리
  void guitar() {
    final beat = (t * 2.4).floor();
    final head = frog(eyes: during(10, 7) ? Eyes.happy : idleEyes, headDy: beat.isEven ? 0 : 1);
    final y = 11 - hop;
    prop('guitar', guitarArt).draw(c, 5, y);
    // 줄을 튕기는 앞발
    box(c, 9, y + 1 + beat % 2 * 2, 4, 3, ink);
    box(c, 10, y + 1 + beat % 2 * 2, 2, 2, blend(looks[id]!.skin, 0xFFFBD0, .4));
    if (during(10, 7)) {
      _note(0, 32, 2 + head);
      _note(.5, -7, 4 + head);
    }
  }

  // 유리 개구리: 반짝
  void glass() {
    c.saveLayer(const Rect.fromLTWH(-4, -12, 40, 34),
        Paint()..color = const Color(0xB0FFFFFF));
    frog(eyes: tapped < 1.5 ? Eyes.wide : idleEyes, headDy: 0);
    c.restore();
    _spark(4, 1, 0);
    _spark(26, 5, .35);
    _spark(7, 15, .7);
  }

  // 구름 개구리: 둥둥, 찔끔
  void cloud() {
    final lift = 5 + (math.sin(t * 1.1) * 2).round();
    final rain = during(9, 2.4, 5);
    if (rain) {
      for (var i = 0; i < 5; i++) {
        _drip(1 + i * 7, 19 - lift, lift + 5, i * .23, 0x7FC4E8);
      }
    }
    frog(eyes: rain ? Eyes.wide : idleEyes, lift: lift);
    Sprite.of('cloudseat', 46, 15, (d) {
      for (final (x, y, r) in const [
        (8.0, 9.0, 5.0), (16.0, 7.0, 5.5), (26.0, 7.5, 6.0), (35.0, 8.5, 5.0), (40.0, 10.0, 3.5),
      ]) {
        d.blob(x, y, r, r * .8, 0xFFFFFF);
      }
      d.box(6, 11, 34, 2, 0xDCEAF5);
      d.outline(0x9DB6CC);
    }).draw(c, -8, 11 - lift);
    Sprite.of('cloudpuff', 16, 9, (d) {
      d.blob(4.5, 5, 3, 2.6, 0xFFFFFF);
      d.blob(8.5, 4, 3.4, 3, 0xFFFFFF);
      d.blob(12, 5.2, 2.6, 2.3, 0xFFFFFF);
      d.outline(ink);
    }).draw(c, 7, -4 - lift - hop);
  }

  // 반딧불 개구리: 꼬리가 깜빡, 밤에 더 밝다
  void firefly() {
    final on = t % 2.4 < 1.5;
    if (on) {
      final power = lerp(.3, .62, night);
      for (final (r, k) in const [(13, .35), (9, .6), (5, 1.0)]) {
        Sprite.of(('glow', r), 27, 27,
            (d) => d.blob(13.5, 13.5, r + .4, r + .4, 0xF6FF8C),
            ox: 13, oy: 13).draw(c, 29, 13 - hop, alpha: power * k);
      }
    }
    Sprite.of(('tail', on), 9, 9,
            (d) => d.blob(4.5, 4.5, 3.6, 3.6, on ? 0xFBFFC2 : 0xB7B56E, ink))
        .draw(c, 25, 9 - hop);
    frog(eyes: idleEyes);
  }

  // 달빛 개구리: 은빛 가루
  void moon() {
    for (final r in const [25, 19]) {
      Sprite.of(('moonhalo', r), 54, 54,
          (d) => d.blob(27, 27, r + 0.0, r + 0.0, 0xFFF6C9),
          ox: 27, oy: 27).draw(c, 15, 6, alpha: lerp(.07, .15, night));
    }
    final lift = 1 + (math.sin(t * .9) * 1.4).round().clamp(0, 2);
    frog(eyes: during(7, 3, 2) ? Eyes.asleep : idleEyes, lift: lift);
    for (var i = 0; i < 6; i++) {
      _spark((-6 + i * 8.4).round(), const [-6, 4, -12, -10, 2, 12][i], i * .17,
          i.isEven ? 0xFFF3B0 : 0xFFFFFF);
    }
  }

  // 은하수 개구리: 작은 행성이 돈다
  void galaxy() {
    final a = t * 1.2;
    final behind = math.sin(a) < 0;
    void planetAt() => prop('planet', planet)
        .draw(c, 11 + math.cos(a) * 21, -4 + math.sin(a) * 4);
    if (behind) planetAt();
    frog(eyes: idleEyes);
    if (!behind) planetAt();
    _spark(5, 14, 0);
    _spark(24, 6, .3, 0x8CD0F2);
    _spark(11, 4, .6);
    _spark(-4, 2, .8, 0xF0A8DC);
    final k = (t % 6) / .7;
    if (k < 1) {
      for (var i = 0; i < 6; i++) {
        box(c, 38 - k * 40 + i * 2, -18 + k * 13 - i * .8, 2, 1, 0xFFF1B8, 1 - i * .15);
      }
    }
  }

  // 연못 할아버지: 수염을 쓰다듬는다
  void grandpa() {
    prop('cane', cane).draw(c, -5, 6);
    final awake = during(10, 2.5, 6) || tapped < 2;
    final head = frog(
        eyes: awake ? Eyes.half : Eyes.asleep, headDy: t % 4 < 2 ? 0 : 1);
    if (croaking) {
      // 수염이 입을 가려 들썩이기만 한다
      box(c, 13, 9 + head, 4, 2, 0x8C3B49);
    }
    if (during(10, 3, 1)) {
      final y = 11 + head + (t * 2).floor() % 3;
      box(c, 17, y, 5, 4, ink);
      box(c, 18, y + 1, 3, 2, blend(looks[id]!.skin, 0xFFFBD0, .4));
    }
  }
}
