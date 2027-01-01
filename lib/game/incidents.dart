import 'decor.dart';
import 'frog_catalog.dart';

/// 개구리들끼리 벌이는 작은 사건. 연못을 켜 둔 채 보고 있던 사람만 목격한다.
enum IncidentId {
  flyDuel,
  leafBlanket,
  jumpClass,
  mudBall,
  yawnChain,
  stoneSeat,
  rainShare,
  honeyMilk,
  spoiler,
  hotSpring,
  petalVsSnow,
  duet,
  mirror,
  leak,
  bootOwner,
  wish,
  hammockFull,
  concert,
  slideStuck,
  giantBug,
  fireplace,
  shower,
  lampRival,
  dizzy,
}

/// [at]초에 [who]가 폴짝 뛰며 [text]라고 말한다. 비어 있으면 뛰기만 한다.
class Beat {
  const Beat(this.at, this.who, [this.text = '']);

  final double at;
  final FrogId who;
  final String text;
}

class Incident {
  const Incident({
    required IncidentId id,
    required this.title,
    required this.tale,
    required this.hint,
    required this.cast,
    required this.beats,
    this.length = 14,
    this.onTop = false,
    this.decor,
  }) : _id = id;

  /// 목격담에 남지 않는 소소한 만남.
  const Incident.meeting({
    required this.cast,
    required this.beats,
    this.length = 6.6,
  })  : _id = null,
        title = '',
        tale = '',
        hint = '',
        onTop = false,
        decor = null;

  final IncidentId? _id;
  bool get isStory => _id != null;
  IncidentId get id => _id!;
  final String title;

  /// 도감에 남는 목격담.
  final String tale;

  /// 아직 못 봤을 때의 단서.
  final String hint;

  /// 첫 번째가 주인. 같은 연못에 없는 나머지는 연잎을 타고 놀러 온다.
  final List<FrogId> cast;
  final List<Beat> beats;
  final double length;

  /// 손님이 주인 위에 올라탄다.
  final bool onTop;

  /// 이 소품이 놓여 있어야 벌어진다. 주인은 그 소품의 단골이다.
  final DecorId? decor;

  FrogId get host => cast.first;

  /// 손님이 오고 가는 데 쓰는 시간.
  static const enter = 2.0, leave = 1.6;
}

const incidents = <Incident>[
  Incident(
    id: IncidentId.flyDuel,
    title: '벌레 쟁탈전',
    tale: '둘이 서로 째려보는 사이, 벌레는 퇴근했다.',
    hint: '벌레는 하나, 혀는 둘.',
    cast: [FrogId.tree, FrogId.pond],
    beats: [
      Beat(2.4, FrogId.tree, '저거 내 거.'),
      Beat(5, FrogId.pond, '내가 먼저 봤는데?'),
      Beat(7.6, FrogId.tree, '내가 먼저 배고팠어.'),
      Beat(10.8, FrogId.pond, '…어? 어디 갔어.'),
    ],
  ),
  Incident(
    id: IncidentId.leafBlanket,
    title: '연잎 이불',
    tale: '연잎 개구리는 여분의 연잎을 들고 다닌다. 이럴 때 쓰려고.',
    hint: '누가 자는 애한테 뭘 덮어 줬다.',
    cast: [FrogId.sleepy, FrogId.lotus],
    beats: [
      Beat(2.4, FrogId.lotus, '감기 걸려요…'),
      Beat(6.6, FrogId.sleepy, '…따뜻해.'),
      Beat(9.6, FrogId.lotus, '비, 비밀이에요.'),
    ],
  ),
  Incident(
    id: IncidentId.jumpClass,
    title: '꼬마의 점프 교실',
    tale: '선생님은 어제까지 올챙이였다. 학생은 칭찬받고 터졌다.',
    hint: '박자에 맞춰 뭔가 통통 튄다.',
    cast: [FrogId.blush, FrogId.kid],
    beats: [
      Beat(2.4, FrogId.kid, '나 따라 해 봐!'),
      Beat(4.2, FrogId.kid),
      Beat(5.2, FrogId.blush),
      Beat(6.2, FrogId.kid),
      Beat(7.2, FrogId.blush),
      Beat(8.4, FrogId.kid, '잘하는데?!'),
      Beat(10.6, FrogId.blush, '저, 저요…?!'),
    ],
  ),
  Incident(
    id: IncidentId.mudBall,
    title: '진흙 배달 사고',
    tale: '맞은 자리에서 꽃이 폈다. 거름이었던 모양이다.',
    hint: '이끼가 전보다 화사하다.',
    cast: [FrogId.moss, FrogId.mud],
    beats: [
      Beat(2.4, FrogId.mud, '선물이야. 받아!'),
      Beat(6, FrogId.moss, '…………야.'),
      Beat(9.4, FrogId.moss, '…어, 꽃 폈다.'),
      Beat(11.4, FrogId.mud, '거봐.'),
    ],
  ),
  Incident(
    id: IncidentId.yawnChain,
    title: '하품 도미노',
    tale: '하품은 옮는다. 돌한테도 옮는 줄은 몰랐다.',
    hint: '하나가 시작하면 줄줄이.',
    cast: [FrogId.yawn, FrogId.chubby, FrogId.drop, FrogId.pebble],
    beats: [
      Beat(2.2, FrogId.yawn, '하아아암…'),
      Beat(4.8, FrogId.chubby, '하아암…'),
      Beat(7.4, FrogId.drop, '하암…'),
      Beat(10, FrogId.pebble, '…하암. 아니, 돌입니다.'),
    ],
  ),
  Incident(
    id: IncidentId.stoneSeat,
    title: '앉기 좋은 돌',
    tale: '꼬마는 좋은 돌을 찾았다고 좋아했다. 돌은 끝까지 참았다.',
    hint: '돌은 말이 없다. 원칙적으로는.',
    cast: [FrogId.pebble, FrogId.kid],
    onTop: true,
    beats: [
      Beat(2.8, FrogId.kid, '이 돌 되게 폭신하다!'),
      Beat(6, FrogId.pebble, '(참자. 난 돌이다.)'),
      Beat(9, FrogId.kid, '돌이 방금 숨 쉬었어!'),
    ],
  ),
  Incident(
    id: IncidentId.rainShare,
    title: '비 나눠 쓰기',
    tale: '우산은 비를 막고, 물방울은 비를 모았다. 방울이가 셋이 됐다.',
    hint: '비를 반기는 손님이 있다.',
    cast: [FrogId.umbrella, FrogId.drop],
    beats: [
      Beat(2.4, FrogId.umbrella, '우산 안 써도 돼?'),
      Beat(5, FrogId.drop, '비 오는 날이 장날이지!'),
      Beat(9, FrogId.drop, '방울이 동생 생겼다!'),
    ],
  ),
  Incident(
    id: IncidentId.honeyMilk,
    title: '꿀 딸기우유',
    tale: '한 방울 넣었을 뿐인데 둘 다 말이 없어졌다. 맛있어서.',
    hint: '달달한 거에 더 달달한 걸 넣으면.',
    cast: [FrogId.strawberry, FrogId.bee],
    beats: [
      Beat(2.4, FrogId.bee, '한 방울만 넣어 봐. 붕.'),
      Beat(6.4, FrogId.strawberry, '쪼오옵.'),
      Beat(8.8, FrogId.strawberry, '!!!'),
      Beat(10.6, FrogId.bee, '거봐. 붕붕.'),
    ],
  ),
  Incident(
    id: IncidentId.spoiler,
    title: '스포일러',
    tale: '3일째 읽던 책의 결말을 찻잔이 한마디로 끝내 버렸다.',
    hint: '책을 덮게 만드는 한마디.',
    cast: [FrogId.book, FrogId.teacup],
    beats: [
      Beat(2.4, FrogId.teacup, '아, 그 책? 봤어.'),
      Beat(4.8, FrogId.book, '말하지 마.'),
      Beat(7, FrogId.teacup, '범인 개구리야.'),
      Beat(9.6, FrogId.book, '…다 개구리잖아.'),
    ],
  ),
  Incident(
    id: IncidentId.hotSpring,
    title: '온천에 간 눈사람',
    tale: '9초 버텼다. 본인은 10초라고 우긴다.',
    hint: '가면 안 되는 손님이 온천에 갔다.',
    cast: [FrogId.tangerine, FrogId.snowman],
    beats: [
      Beat(2.4, FrogId.tangerine, '어서 와~ 뜨끈해~'),
      Beat(5, FrogId.snowman, '나, 나도 온천 좋아해.'),
      Beat(8, FrogId.snowman, '코가 녹는 것 같은데?'),
      Beat(10.6, FrogId.tangerine, '당근은 원래 익혀 먹어.'),
    ],
  ),
  Incident(
    id: IncidentId.petalVsSnow,
    title: '꽃눈 싸움',
    tale: '봄과 겨울이 싸웠다. 치우는 건 아무도 안 했다.',
    hint: '하얀 것과 분홍 것이 날아다닌다.',
    cast: [FrogId.blossom, FrogId.snowman],
    beats: [
      Beat(2.4, FrogId.snowman, '받아라, 겨울!'),
      Beat(5.2, FrogId.blossom, '받아라, 봄!'),
      Beat(8.2, FrogId.snowman, '앗, 예쁘다.'),
      Beat(10.6, FrogId.blossom, '그치?'),
    ],
  ),
  Incident(
    id: IncidentId.duet,
    title: '한 음 합주',
    tale: '코드 세 개와 음 하나로 연못이 꽉 찼다.',
    hint: '기타 소리를 듣고 누가 찾아온다.',
    cast: [FrogId.guitar, FrogId.pond],
    beats: [
      Beat(2.4, FrogId.guitar, '원, 투, 원 투 쓰리…'),
      Beat(4.8, FrogId.pond, '개굴!'),
      Beat(6.8, FrogId.pond, '개굴~!'),
      Beat(8.8, FrogId.pond, '개굴!!'),
      Beat(11, FrogId.guitar, '우리 데뷔할까?'),
    ],
  ),
  Incident(
    id: IncidentId.mirror,
    title: '거울인 줄 알고',
    tale: '유리에 비친 자기랑 눈이 마주쳐서 빨개졌다.',
    hint: '투명한 친구 앞에서는 표정 관리.',
    cast: [FrogId.glass, FrogId.blush],
    beats: [
      Beat(2.4, FrogId.blush, '누, 누구세요…?'),
      Beat(5, FrogId.blush, '왜 이렇게 쳐다보세요…'),
      Beat(8, FrogId.glass, '그거 너야.'),
      Beat(10.4, FrogId.blush, '!!!'),
    ],
  ),
  Incident(
    id: IncidentId.leak,
    title: '구름 누수',
    tale: '반딧불이 꺼졌다. 구름은 하루 종일 사과했다.',
    hint: '깜빡이던 불이 치익, 하고.',
    cast: [FrogId.firefly, FrogId.cloud],
    beats: [
      Beat(4.6, FrogId.firefly, '앗 차가!'),
      Beat(7, FrogId.cloud, '미안. 또 샜어.'),
      Beat(9.6, FrogId.firefly, '괜찮아. 다시 켜면 돼.'),
    ],
  ),
  Incident(
    id: IncidentId.bootOwner,
    title: '장화 주인',
    tale: '연못에서 나온 장화 여섯 짝. 전부 한 분 거였다.',
    hint: '장화에는 주인이 있다.',
    cast: [FrogId.fishing, FrogId.grandpa],
    beats: [
      Beat(2.4, FrogId.fishing, '또 장화네. 하…'),
      Beat(6.4, FrogId.grandpa, '허허, 그거 내 걸세.'),
      Beat(9, FrogId.fishing, '여섯 짝이 다요…?'),
      Beat(11, FrogId.grandpa, '젊을 때 급했거든.'),
    ],
  ),
  Incident(
    id: IncidentId.wish,
    title: '별똥별 소원',
    tale: '셋 다 같은 소원을 빌었다. 내일도 여기 있게 해 달라고.',
    hint: '하늘이 유난히 바쁜 순간.',
    cast: [FrogId.galaxy, FrogId.moon, FrogId.grandpa],
    length: 16,
    beats: [
      Beat(2.4, FrogId.galaxy, '꺼억. 어, 쏟아진다.'),
      Beat(5.4, FrogId.moon, '소원 빌어. 작은 걸로.'),
      Beat(9, FrogId.grandpa, '…다 빌었네.'),
      Beat(12, FrogId.moon, '나도.'),
    ],
  ),
  Incident(
    id: IncidentId.hammockFull,
    title: '해먹 정원 초과',
    tale: '한 마리용 해먹이었다. 아무도 일어날 생각이 없었다.',
    hint: '해먹 옆에서 하품 소리가 난다.',
    decor: DecorId.hammock,
    cast: [FrogId.sleepy, FrogId.yawn],
    beats: [
      Beat(2.4, FrogId.yawn, '자리 좀… 하암…'),
      Beat(5.4, FrogId.sleepy, 'zzz… 좁아…'),
      Beat(8.2, FrogId.yawn, '그럼 옆에서 잘게.'),
      Beat(11, FrogId.sleepy, '…잘 자.'),
    ],
  ),
  Incident(
    id: IncidentId.concert,
    title: '첫 단독 콘서트',
    tale: '한 음으로 앙코르까지 갔다. 관객은 둘, 전석 매진.',
    hint: '무대에는 관객이 필요하다.',
    decor: DecorId.stage,
    cast: [FrogId.pond, FrogId.kid, FrogId.blush],
    beats: [
      Beat(2.4, FrogId.pond, '와 줘서 고맙습니다! 개굴!'),
      Beat(5, FrogId.kid, '우와 멋있다!!'),
      Beat(7.4, FrogId.blush, '누, 눈 마주쳤어요…'),
      Beat(9.4, FrogId.pond, '앙코르? 개굴!!'),
      Beat(11.6, FrogId.kid),
    ],
  ),
  Incident(
    id: IncidentId.slideStuck,
    title: '미끄럼틀 교통 체증',
    tale: '중간에 멈춘 건 미끄럼틀이 아니라 배였다.',
    hint: '줄이 줄어들지 않는 이유가 있다.',
    decor: DecorId.slide,
    onTop: true,
    cast: [FrogId.kid, FrogId.chubby],
    beats: [
      Beat(2.4, FrogId.chubby, '나도 한 번만 타 볼게.'),
      Beat(5.2, FrogId.kid, '빨리 내려가!'),
      Beat(7.6, FrogId.chubby, '…안 내려가져.'),
      Beat(10.4, FrogId.kid, '내가 밀어 줄게! 으쌰!'),
    ],
  ),
  Incident(
    id: IncidentId.giantBug,
    title: '초대형 벌레 발견',
    tale: '렌즈에 붙은 벌레였다. 둘은 아직도 우주 생물이라고 믿는다.',
    hint: '망원경 끝에 뭔가 붙어 있다.',
    decor: DecorId.telescope,
    cast: [FrogId.lotus, FrogId.tree],
    beats: [
      Beat(2.4, FrogId.lotus, '저, 저기 엄청 큰 게…'),
      Beat(5, FrogId.tree, '뭐?! 비켜 봐.'),
      Beat(7.6, FrogId.tree, '저건… 한 달 치다.'),
      Beat(10.6, FrogId.lotus, '우주 벌레인가 봐요…'),
    ],
  ),
  Incident(
    id: IncidentId.fireplace,
    title: '불멍 거리 두기',
    tale: '따뜻한 건 좋은데 녹는 건 싫다. 그래서 멀리서 고구마만 받았다.',
    hint: '불을 무서워하는 손님이 온다.',
    decor: DecorId.campfire,
    cast: [FrogId.chubby, FrogId.snowman],
    beats: [
      Beat(2.4, FrogId.snowman, '여기까지가 한계야.'),
      Beat(5, FrogId.chubby, '고구마 던져 줄까?'),
      Beat(8.4, FrogId.snowman, '앗 뜨거! 맛있다!'),
      Beat(11, FrogId.chubby, '한입만 남겨 줘.'),
    ],
  ),
  Incident(
    id: IncidentId.shower,
    title: '누구세요',
    tale: '진흙이 씻기자 처음 보는 개구리가 나왔다. 본인도 놀랐다.',
    hint: '분수 밑에서 누가 달라진다.',
    decor: DecorId.fountain,
    cast: [FrogId.drop, FrogId.mud],
    beats: [
      Beat(2.4, FrogId.mud, '잠깐 지나갈게.'),
      Beat(5.6, FrogId.mud, '어, 어어, 씻긴다!'),
      Beat(8.4, FrogId.drop, '…누구세요?'),
      Beat(10.8, FrogId.mud, '나야. 나라니까.'),
    ],
  ),
  Incident(
    id: IncidentId.lampRival,
    title: '밝기 대결',
    tale: '진 쪽도 이긴 쪽도 결국 책을 같이 봤다.',
    hint: '불빛이 두 개가 되는 밤.',
    decor: DecorId.lamp,
    cast: [FrogId.book, FrogId.firefly],
    beats: [
      Beat(2.4, FrogId.firefly, '그 등, 나보다 밝아?'),
      Beat(5, FrogId.book, '둘 다 끄지 마. 읽는 중이야.'),
      Beat(7.8, FrogId.firefly, '깜빡! 깜빡깜빡!'),
      Beat(10.6, FrogId.book, '…딱 좋네. 거기 있어.'),
    ],
  ),
  Incident(
    id: IncidentId.dizzy,
    title: '어지러운 비행',
    tale: '바람개비를 따라 돌다가 벌이 먼저 졌다.',
    hint: '빙글빙글 도는 걸 따라 돌면.',
    decor: DecorId.pinwheel,
    cast: [FrogId.scarf, FrogId.bee],
    beats: [
      Beat(2.4, FrogId.bee, '저거보다 내가 빨라. 붕.'),
      Beat(5.4, FrogId.scarf, '오, 도네. 돈다.'),
      Beat(8.4, FrogId.bee, '세상이… 돌아… 붕…'),
      Beat(11, FrogId.scarf, '바람은 못 이겨.'),
    ],
  ),
];

/// 이넘 순서와 목록 순서는 같다 (테스트로 지킨다).
Incident incidentOf(IncidentId id) => incidents[id.index];
