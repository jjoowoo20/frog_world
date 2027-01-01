import 'frog_catalog.dart';

/// 꺼 둔 사이 개구리가 두고 가는 선물. 개구리마다 하나씩 있다.
class Treasure {
  const Treasure(this.name, this.line);

  final String name, line;
}

const treasures = <FrogId, Treasure>{
  FrogId.tree: Treasure(
    '네잎클로버',
    '세 잎인데 한 장을 이어 붙였다. 정성이다.',
  ),
  FrogId.sleepy: Treasure(
    '낡은 안대',
    '귀에 거는 끈이 없다. 귀가 없으니까.',
  ),
  FrogId.lotus: Treasure(
    '연잎 부채',
    '부치면 시원하다. 얼굴을 가리기엔 더 좋다.',
  ),
  FrogId.pond: Treasure(
    '한 음짜리 악보',
    '쉼표가 더 많다. 그래서 명곡이다.',
  ),
  FrogId.kid: Treasure(
    '올챙이 꼬리 리본',
    '꼬리가 있던 자리에 묶었던 것. 이제 필요 없다.',
  ),
  FrogId.blush: Treasure(
    '못 부친 편지',
    '"안녕하세요" 다음이 비어 있다.',
  ),
  FrogId.moss: Treasure(
    '작은 화분',
    '아직 아무것도 안 났다. 기다리면 된단다.',
  ),
  FrogId.mud: Treasure(
    '진흙 경단',
    '동글동글 정성껏 빚었다. 먹지는 말자.',
  ),
  FrogId.pebble: Treasure(
    '아주 평범한 돌',
    '"친척이야"라고 적힌 쪽지가 붙어 있었다.',
  ),
  FrogId.yawn: Treasure(
    '하품 병',
    '뚜껑을 열지 말 것. 옮는다.',
  ),
  FrogId.chubby: Treasure(
    '반쪽 쿠키',
    '원래는 한 개였다. 오는 길이 길었다.',
  ),
  FrogId.drop: Treasure(
    '유리구슬',
    '방울이의 어릴 적 모습이라고 한다.',
  ),
  FrogId.tangerine: Treasure(
    '귤껍질 별',
    '한 번에 깠다. 세 시간 걸렸다.',
  ),
  FrogId.umbrella: Treasure(
    '비 한 병',
    '어느 화요일에 내린 비. 맛은 평범하다.',
  ),
  FrogId.strawberry: Treasure(
    '줄무늬 빨대',
    '끝이 조금 씹혀 있다.',
  ),
  FrogId.mushroom: Treasure(
    '아기 버섯',
    '모자 밑에 있던 모자. 물을 주면 안 된다.',
  ),
  FrogId.fishing: Treasure(
    '장화 한 짝',
    '왼쪽이다. 늘 왼쪽이다.',
  ),
  FrogId.scarf: Treasure(
    '남은 털실',
    '목도리가 되지 못한 쪽. 그래도 따뜻하다.',
  ),
  FrogId.book: Treasure(
    '꽃잎 책갈피',
    '3일째 같은 자리에 꽂혀 있던 것.',
  ),
  FrogId.bee: Treasure(
    '꿀단지',
    '반은 꿀, 반은 자랑이다.',
  ),
  FrogId.teacup: Treasure(
    '말린 찻잎',
    '한 번 우린 거다. 진한 쪽으로 골랐다.',
  ),
  FrogId.blossom: Treasure(
    '눌러 말린 벚꽃',
    '작년 봄이다. 그 전 봄일 수도 있다.',
  ),
  FrogId.snowman: Treasure(
    '안 녹는 눈뭉치',
    '만지면 차갑다. 자존심으로 버티는 중이다.',
  ),
  FrogId.guitar: Treasure(
    '기타 피크',
    '세 번째 코드에서 떨어뜨렸다.',
  ),
  FrogId.glass: Treasure(
    '무지개 조각',
    '햇빛에 비추면 벽에 무지개가 생긴다.',
  ),
  FrogId.cloud: Treasure(
    '구름 한 줌',
    '봉투를 열면 날아가니까 그냥 들고 있자.',
  ),
  FrogId.firefly: Treasure(
    '꼬마 전구',
    '혼자서도 가끔 깜빡인다.',
  ),
  FrogId.moon: Treasure(
    '초승달 조각',
    '보름이 되면 조금 커진다.',
  ),
  FrogId.galaxy: Treasure(
    '별사탕',
    '삼켰다가 남긴 별. 씻었다고 한다.',
  ),
  FrogId.grandpa: Treasure(
    '하얀 수염 한 올',
    '기타 줄로 써도 된다고 하셨다.',
  ),
};

/// 이만큼 비우면 선물이 하나, 둘, 셋. 더 오래 비워도 셋까지만 놓여 있다.
const giftsAfter = [
  Duration(minutes: 30),
  Duration(hours: 4),
  Duration(hours: 12),
];

int giftsFor(Duration away) => giftsAfter.where((d) => away >= d).length;
