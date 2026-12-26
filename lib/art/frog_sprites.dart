import '../game/frog_catalog.dart';
import 'dots.dart';

// 왼쪽 절반만 찍고 뒤집는다. g 피부, c 배, e 배 그늘, d 피부 그늘, p 볼, n 콧구멍
const _head = [
  '....####.......',
  '...#gggg#......',
  '..#gggggg#.....',
  '..#gkkkggg#####',
  '.#ggkkkgggggggg',
  '.#ggkkkgggggggg',
  '#ggggggggggggng',
  '#gppggggggkgggg',
  '#gppgggggggkkkk',
  '.#ggggccccccccc',
  '..#gccccccccccc',
];
const _sitting = [
  '.#gg#dddeeeeeee',
  '#gggg#gggcccccc',
  '#gggg#gggcccccc',
  '#gggg#gg#cccccc',
  '#gggg#gg#cccccc',
  '.#gg#gggg#ccccc',
  '#gg#g#gg#g#####',
  '.##.#.##.#.....',
];
const _jumping = [
  '##.#ggggccccccc',
  '#g##ggggccccccc',
  '#gggggggccccccc',
  '.####gggceeeeee',
  '...#ggg########',
  '..#gg##........',
  '.#gg#..........',
  '#g#g#..........',
  '.#.#...........',
];

const frogW = 30, headH = 11, frogH = 19;

enum Eyes { dots, left, right, wide, asleep, blink, happy, meh, half }

/// 개구리마다 다른 겉모습. 몸통은 모두 같은 도트를 쓴다.
class Look {
  const Look(this.skin,
      {this.belly = 0xFFF6DC,
      this.cheek = 0xF79B93,
      this.face = ink,
      this.wide = 0,
      this.marks = const {}});

  final int skin, belly, cheek;

  /// 눈과 입의 색. 어두운 개구리만 밝게 바꾼다.
  final int face;

  /// 몸통 가운데를 양쪽으로 몇 칸씩 늘릴지.
  final int wide;

  /// 피부 위에만 찍히는 무늬. 색 → 칸들.
  final Map<int, List<(int, int)>> marks;
}

const looks = <FrogId, Look>{
  FrogId.tree: Look(0xB5D66B),
  FrogId.sleepy: Look(0x9DC3DC),
  FrogId.lotus: Look(0xEBC57E),
  FrogId.tangerine: Look(0xD3D272),
  FrogId.fishing: Look(0x72C3A0),
  FrogId.pond: Look(0xA9B65E, marks: {
    0x74803F: [
      (10, 5), (11, 5), (10, 4), (19, 5), (20, 5), (8, 6), (22, 6), (2, 13),
      (3, 13), (2, 14), (26, 13), (27, 14), (26, 14), (7, 12), (22, 12), (4, 1), (25, 1),
    ],
    0xD9DE93: [(14, 4), (15, 4), (14, 5), (15, 5)],
  }),
  FrogId.kid: Look(0xCBE87C),
  FrogId.blush: Look(0xDDE59A, cheek: 0xF9827F, marks: {
    0xFBB1A2: [
      (1, 6), (2, 6), (3, 6), (4, 6), (5, 7), (5, 8), (6, 7), (28, 6), (27, 6),
      (26, 6), (25, 6), (24, 7), (24, 8), (23, 7),
    ],
  }),
  FrogId.umbrella: Look(0x8ECFC4),
  FrogId.moss: Look(0x86A765, marks: {
    0x5F8A49: [
      (9, 4), (10, 4), (11, 5), (20, 4), (19, 5), (3, 12), (3, 13), (2, 15),
      (26, 12), (27, 13), (26, 15), (8, 7), (7, 6), (22, 7), (7, 13), (22, 14),
    ],
    0xB9D67F: [(12, 4), (18, 4), (3, 14), (26, 13), (8, 6), (23, 7)],
  }),
  FrogId.mud: Look(0xB98F6A, belly: 0xF0DDBB, marks: {
    0x8A6246: [
      (9, 4), (10, 4), (11, 4), (10, 5), (20, 5), (21, 5), (4, 1), (5, 1),
      (2, 12), (3, 12), (2, 13), (26, 14), (27, 14), (27, 13), (22, 12), (8, 7),
      (12, 5), (25, 1), (7, 14), (3, 15), (23, 6),
    ],
  }),
  FrogId.pebble: Look(0xBFC5BE, belly: 0xE9E8DF, marks: {
    0x949E9B: [
      (10, 4), (17, 5), (20, 4), (8, 6), (22, 7), (3, 13), (26, 12), (2, 15),
      (27, 14), (7, 13), (12, 5),
    ],
    0xE3E6DF: [(11, 4), (19, 4), (4, 12), (25, 14)],
  }),
  FrogId.mushroom: Look(0xF0DDB8),
  FrogId.yawn: Look(0xA6D4A2),
  FrogId.chubby: Look(0xC3DC74, wide: 4),
  FrogId.strawberry: Look(0xF9BECB, belly: 0xFFF7F2, cheek: 0xF4849A),
  FrogId.drop: Look(0xA9DFEC, belly: 0xF4FCFF),
  FrogId.scarf: Look(0x9FCB86),
  FrogId.book: Look(0xC7CF82),
  FrogId.bee: Look(0xF9D762, marks: {
    0x4A3A33: [
      (13, 4), (14, 4), (15, 4), (16, 4), (14, 5), (15, 5), (1, 13), (2, 13),
      (3, 13), (4, 13), (1, 15), (2, 15), (3, 15), (4, 15), (25, 13), (26, 13),
      (27, 13), (28, 13), (25, 15), (26, 15), (27, 15), (28, 15),
    ],
  }),
  FrogId.teacup: Look(0xD9B48A),
  FrogId.blossom: Look(0xFCDCE4, belly: 0xFFFAFA, cheek: 0xF58FA8),
  FrogId.snowman: Look(0xF1F7FB, belly: 0xFFFFFF, cheek: 0xF9B3AE),
  FrogId.guitar: Look(0xF2A98F),
  FrogId.glass: Look(0xD5F1F4, belly: 0xF2FFFF, cheek: 0xBFE3F2, marks: {
    0xFFFFFF: [
      (9, 6), (10, 5), (11, 4), (12, 4), (21, 6), (22, 5), (3, 14), (4, 13),
    ],
  }),
  FrogId.cloud: Look(0xE6F1FA, belly: 0xFFFFFF, cheek: 0xF7B9C4),
  FrogId.firefly: Look(0x8FA863, belly: 0xFFF2A6),
  FrogId.moon: Look(0xCDD0F0, belly: 0xF8F5E4, cheek: 0xE9A9CF, marks: {
    0xF9EDB4: [(14, 4), (15, 4), (13, 5), (16, 5), (3, 13), (26, 13)],
  }),
  FrogId.galaxy: Look(0x4B468F,
      belly: 0x7A6FC0,
      cheek: 0xD06FB4,
      face: 0xFFF1B8,
      marks: {
        0xFFFFFF: [(10, 4), (21, 5), (3, 13), (26, 15), (8, 7)],
        0x8CD0F2: [(18, 4), (4, 1), (27, 13), (7, 13)],
        0xF0A8DC: [(12, 5), (24, 1), (2, 15), (22, 12)],
      }),
  FrogId.grandpa: Look(0x9DB08A, belly: 0xD3CDAF, marks: {
    0x7E9270: [
      (12, 4), (13, 4), (16, 4), (17, 4), (13, 5), (16, 5), (3, 12), (26, 12),
    ],
  }),
};

List<String> _withEyes(List<String> art, Eyes e) {
  if (e == Eyes.dots) return art;
  final right = art.first.length - 1;
  final g = [for (final r in art) r.split('')];
  for (var y = 2; y < 6; y++) {
    for (final x in [4, 5, 6]) {
      g[y][x] = 'g';
      g[y][right - x] = 'g';
    }
  }
  void both(List<(int, int)> spots) {
    for (final (x, y) in spots) {
      g[y][x] = 'k';
      g[y][right - x] = 'k';
    }
  }

  switch (e) {
    case Eyes.left:
    case Eyes.right:
      final by = e == Eyes.left ? -1 : 1;
      for (var y = 3; y < 6; y++) {
        for (final x in [4, 5, 6, right - 6, right - 5, right - 4]) {
          g[y][x + by] = 'k';
        }
      }
    case Eyes.wide:
      both([for (var y = 2; y < 6; y++) for (var x = 4; x < 7; x++) (x, y)]);
    case Eyes.asleep:
      both(const [(3, 4), (4, 5), (5, 5), (6, 4)]);
    case Eyes.blink:
      both(const [(4, 5), (5, 5), (6, 5)]);
    case Eyes.happy:
      both(const [(3, 5), (4, 4), (5, 4), (6, 5)]);
    case Eyes.meh:
      both(const [(3, 4), (4, 4), (5, 4), (6, 4), (4, 5), (5, 5)]);
    case Eyes.half:
      // 한쪽만 겨우 뜬 눈
      for (final (x, y) in const [
        (3, 4), (4, 4), (5, 4), (6, 4), (4, 5), (5, 5),
      ]) {
        g[y][x] = 'k';
      }
      for (final (x, y) in const [(3, 4), (4, 5), (5, 5), (6, 4)]) {
        g[y][right - x] = 'k';
      }
    case Eyes.dots:
      break;
  }
  return [for (final r in g) r.join()];
}

/// 빛은 왼쪽 위에서. 가장자리만 한 톤씩 밝고 어둡게.
List<String> _shaded(List<String> art) {
  final g = [for (final r in art) r.split('')];
  String at(int x, int y) =>
      y < 0 || y >= art.length || x < 0 || x >= art[y].length ? '.' : art[y][x];
  final half = art.first.length ~/ 2;
  for (var y = 0; y < art.length; y++) {
    for (var x = 0; x < art[y].length; x++) {
      if (art[y][x] == 'c' && x > half + 4 && at(x + 1, y) == '#') g[y][x] = 'e';
      if (art[y][x] != 'g') continue;
      if (at(x + 1, y) == '#' && (x > half - 1 || y > 11)) {
        g[y][x] = 'd';
      } else if (at(x, y - 1) == '#' && y < 5 || x < 4 && at(x - 1, y) == '#') {
        g[y][x] = 'l';
      }
    }
  }
  return [for (final r in g) r.join()];
}

Map<String, int> _paints(FrogId id) {
  final look = looks[id]!;
  return {
    'g': look.skin,
    'l': blend(look.skin, 0xFFFBD0, .38),
    'd': blend(look.skin, 0x3E7F62, .26),
    'n': blend(look.skin, look.face, .6),
    'c': look.belly,
    'e': blend(look.belly, 0x9C7B4E, .2),
    'p': look.cheek,
    'k': look.face,
  };
}

/// 가운데 칸을 되풀이해 옆으로 늘린다.
List<String> _widened(List<String> half, int by) => by == 0
    ? half
    : [for (final r in half) r.substring(0, 13) + r[12] * by + r.substring(13)];

int widthOf(FrogId id) => frogW + looks[id]!.wide * 2;

void _paintMarks(Dots d, FrogId id, int top) {
  final colors = _paints(id);
  final skin = {colors['g'], colors['l'], colors['d']};
  looks[id]!.marks.forEach((color, spots) {
    for (final (x, y) in spots) {
      if (skin.contains(d.at(x, y - top))) d.set(x, y - top, color);
    }
  });
}

Sprite headSprite(FrogId id, Eyes eyes) =>
    Sprite.of(('head', id, eyes), widthOf(id), headH, (d) {
      final half = _widened([..._head, ..._sitting], looks[id]!.wide);
      final art = _shaded(_withEyes(mirror(half), eyes));
      d.stamp(art.sublist(0, headH), 0, 0, _paints(id));
      _paintMarks(d, id, 0);
      final shine = switch (eyes) {
        Eyes.dots || Eyes.wide => 4,
        Eyes.left => 3,
        Eyes.right => 5,
        _ => null,
      };
      if (shine != null) {
        final y = eyes == Eyes.wide ? 2 : 3;
        d.set(shine, y, 0xFFFFFF);
        d.set(shine + d.w - 11, y, 0xFFFFFF);
      }
    });

Sprite bodySprite(FrogId id, {bool jumping = false}) =>
    Sprite.of(('body', id, jumping), widthOf(id), 9, (d) {
      final half = _widened(
          [..._head, ...jumping ? _jumping : _sitting], looks[id]!.wide);
      d.stamp(_shaded(mirror(half)).sublist(headH), 0, 0, _paints(id));
      _paintMarks(d, id, headH);
    });

/// 꼬마 개구리만 쓰는 작은 몸.
Sprite kidSprite({required bool blink, required bool jumping}) =>
    Sprite.of(('kid', blink, jumping), 16, 10, (d) {
      final half = [
        '..##....',
        '.#gg####',
        blink ? '#ggggggg' : '#gkkgggg',
        blink ? '#gkkgggg' : '#gkkggkg',
        '#pgggggk',
        '#pgggggg',
        '.#gccccc',
        ...jumping
            ? const ['##gg####', '#g##....', '.#......']
            : const ['#gg#cccc', '#gg#cccc', '.##.####'],
      ];
      d.stamp(mirror(half), 0, 0, _paints(FrogId.kid));
      if (!blink) {
        d.set(2, 2, 0xFFFFFF);
        d.set(12, 2, 0xFFFFFF);
      }
    });

// ── 소품 ─────────────────────────────────────────────

const propPaints = {
  'n': 0x7C78C4, 'y': 0xF7DD85, 'w': 0xFFF9EC, 'l': 0x7FBF62, 'm': 0x5C9E50,
  'o': 0xF9A23F, 'h': 0xFFD592, 'r': 0xE0695A, 'f': 0xFFB7CB, 'b': 0x8C3B49,
  's': 0xF5956B, 'a': 0xA9DDF0, 'j': 0xC9ECF7, 't': 0x4A4658, 'g': 0xB9C0C4,
  'v': 0xD9883A, 'q': 0x8C5C42, 'z': 0xFFFFFF, 'u': 0xE59BB8,
};

const nightcap = [
  '....####.......',
  '..##nnnn###....',
  '.#nnnynnnnn#...',
  '#nynnnnnynnn##.',
  '#nnnnynnn#.#ww#',
  '#wwwwwwwww##ww#',
  '.#########..##.',
];
const leafHat = [
  '.................##...............',
  '................#l#...............',
  '................#l#...............',
  '........#########l########........',
  '.....###llllllllllllllllll###.....',
  '...##llllllllllllllllllllllll##...',
  '..#lllllmmmmllllllllllmmmmlllll#..',
  '.#llllmllllllllmllmllllllllmllll#.',
  '#llllllllllllllmllmllllllllllllll#',
  '#ll#lll#####llllllllll#####lll#ll#',
  '.##.###.....##########.....###.##.',
];
const orange = [
  '.....##..',
  '....#ll#.',
  '..###l#..',
  '.#ohooo#.',
  '#ohooooo#',
  '#ooooooo#',
  '#ooooooo#',
  '.#ooooo#.',
];
const strawHat = [
  '....######....',
  '...#yyyyyy#...',
  '..#yyyyyyyy#..',
  '..#rrrrrrrr#..',
  '.#yyyyyyyyyy#.',
  '#yyyyyyyyyyyy#',
  '.############.',
];
const boot = [
  '######..',
  '#wwww#..',
  '#rrrr#..',
  '#rrrr##.',
  '#rrrrrr#',
  '#rrrrrr#',
  '########',
];
const fish = [
  '..##..',
  '.#ss#.',
  '#sksw#',
  '#sssw#',
  '#sssw#',
  '.#sw#.',
  '..##..',
  '.#ss#.',
  '#s##s#',
];
const openMouth = [
  '.####.',
  '#bbbb#',
  '#bffb#',
  '.####.',
];

const bigMouth = [
  '.######.',
  '#bbbbbb#',
  '#bbbbbb#',
  '#bffffb#',
  '#bffffb#',
  '.######.',
];
const umbrella = [
  '..............##..............',
  '.........#####rr#####.........',
  '......###rrrwwrrwwrrr###......',
  '....##rrrrwwwrrrrwwwrrrr##....',
  '...#rrrrrwwwrrrrrrwwwrrrrr#...',
  '..#rrrrrwwwwrrrrrrwwwwrrrrr#..',
  '.#rrrrrrwwwwrrrrrrwwwwrrrrrr#.',
  '.##r###rr###rrrrrr###rr###r##.',
  '..#...##...########...##...#..',
];
const mossTuft = [
  '....f.f....',
  '...ffyff...',
  '....f.f....',
  '.....m.....',
  '..#####m##.',
  '.#lmlllmll#',
  '#llmllmlllm',
];
const mushroomCap = [
  '.......############.......',
  '....###rrrrrrrrrrrr###....',
  '..##rrwwrrrrrrrrrrwwrr##..',
  '.#rrrrwwrrrrwwrrrrwwrrrr#.',
  '#rrrrrrrrrrrwwrrrrrrrrrrr#',
  '#wwrrrrrwwrrrrrrwwrrrrrww#',
  '.########################.',
];
const carton = [
  '..####..',
  '.#wwww#.',
  '#wwwwww#',
  '#ffffff#',
  '#frffrf#',
  '#ffrfff#',
  '#wwwwww#',
  '########',
];
const droplet = [
  '..##..',
  '.#zj#.',
  '#zaaa#',
  '#aaaa#',
  '.####.',
];
const bookOpen = [
  '.#######.#######.',
  '#wwwwwww#wwwwwww#',
  '#wgggggw#wgggggw#',
  '#wwwwwww#wwwwwww#',
  '#wggggww#wgggggw#',
  '#wwwwwww#wwwwwww#',
  '#rrrrrrr#rrrrrrr#',
  '.###############.',
];
const antennae = [
  'yy......yy',
  'yy......yy',
  '.#......#.',
  '..#....#..',
  '..#....#..',
];
const topHat = [
  '..########..',
  '..#tttttt#..',
  '..#tttttt#..',
  '..#tttttt#..',
  '..#rrrrrr#..',
  '############',
];
const carrot = [
  '####.',
  '#ooo#',
  '####.',
];
const guitarArt = [
  '...####...............',
  '..#vvvv##..........##.',
  '.#vvvvvvv###########q#',
  '.#vvqqvvqwqwqwqwqwqqq#',
  '.#vvqqvvv###########q#',
  '..#vvvvvv#.........##.',
  '...######.............',
];
const note = [
  '.##',
  '.#.',
  '.#.',
  '##.',
  '##.',
];
const butterfly = [
  'uu.uu',
  'uu#uu',
  '.u#u.',
];
const crescent = [
  '..###..',
  '.#yy#..',
  '#yy#...',
  '#yy#..#',
  '#yyy##y',
  '.#yyyy#',
  '..####.',
];
const planet = [
  '...##...',
  '..#ss#..',
  'yy#sr#..',
  '.y##ryy.',
  '..#rr#yy',
  '...##...',
];
const beard = [
  '..############..',
  '.#zzzzzzzzzzzz#.',
  '#zzzgzzzzzzgzzz#',
  '#zzzgzzzzzzgzzz#',
  '#zzzzzgzzgzzzzz#',
  '.#zzzzgzzgzzzz#.',
  '..#zzzzzzzzzz#..',
  '...##zzzzzz##...',
  '.....######.....',
];
const brow = ['..zzz.', '.zzzzz', 'zz..zz'];
const cane = [
  '.###.',
  '#qqq#',
  '#q#q#',
  '.##q#',
  '..#q#',
  '..#q#',
  '..#q#',
  '..#q#',
  '..#q#',
  '..#q#',
  '..#q#',
  '..#q#',
  '..###',
];
const spark = [
  '.z.',
  'zzz',
  '.z.',
];
const heart = [
  'f.f',
  'fff',
  '.f.',
];

Sprite prop(String name, List<String> art) =>
    Sprite.art(name, art, propPaints);
