import 'frog_catalog.dart';

/// 연못에 놓는 소품. 순서가 곧 얻는 순서다.
enum DecorId {
  hammock,
  stage,
  slide,
  telescope,
  campfire,
  fountain,
  lamp,
  pinwheel,
}

class DecorSpec {
  const DecorSpec(this.id, this.name, this.tales, this.regular, this.line);

  final DecorId id;
  final String name;

  /// 목격담이 이만큼 모이면 얻는다.
  final int tales;

  /// 놓아두면 이사 와서 쓰는 단골.
  final FrogId regular;
  final String line;
}

const decorCatalog = <DecorSpec>[
  DecorSpec(DecorId.hammock, '해먹', 1, FrogId.sleepy, '누우면 5분만이 5년이 된다'),
  DecorSpec(DecorId.stage, '작은 무대', 2, FrogId.pond, '음이 하나여도 주인공은 주인공'),
  DecorSpec(DecorId.slide, '미끄럼틀', 4, FrogId.kid, '끝나면 다시 처음부터'),
  DecorSpec(DecorId.telescope, '망원경', 6, FrogId.lotus, '멀리서 보면 안 부끄럽다'),
  DecorSpec(DecorId.campfire, '모닥불', 8, FrogId.chubby, '불멍 반, 군고구마 반'),
  DecorSpec(DecorId.fountain, '분수', 10, FrogId.drop, '방울이의 놀이공원'),
  DecorSpec(DecorId.lamp, '독서등', 13, FrogId.book, '같은 쪽을 더 환하게'),
  DecorSpec(DecorId.pinwheel, '바람개비', 16, FrogId.scarf, '드디어 바람 부는 이유가 생겼다'),
];

DecorSpec decorOf(DecorId id) => decorCatalog[id.index];

/// 놓인 자리. 화면 크기가 달라져도 비슷한 곳에 오도록 존 안의 비율로 적는다.
typedef DecorSpot = ({Rarity zone, double x, double y});
