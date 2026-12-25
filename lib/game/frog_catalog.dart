/// 개구리 도감 데이터. 순서가 곧 해금 순서다 (무작위 없음).
enum FrogId { tree, sleepy, lotus, tangerine, fishing }

enum Rarity {
  common('흔함'),
  sometimes('가끔'),
  rare('희귀'),
  legend('전설');

  const Rarity(this.label);
  final String label;
}

class FrogSpec {
  const FrogSpec({
    required this.id,
    required this.name,
    required this.rarity,
    required this.line,
    required this.habit,
    required this.hint,
    required this.croak,
  });

  final FrogId id;
  final String name;
  final Rarity rarity;

  final String line;
  final String habit;

  /// 아직 만나지 못했을 때 도감에 보이는 힌트.
  final String hint;
  final String croak;
}

const frogCatalog = <FrogSpec>[
  FrogSpec(
    id: FrogId.tree,
    name: '청개구리',
    rarity: Rarity.common,
    line: '이 연못에 제일 먼저 온 손님',
    habit: '날벌레가 지나가면 눈으로 좇다가 혀를 쏙 내민다.',
    hint: '처음부터 여기 있었다',
    croak: '개굴!',
  ),
  FrogSpec(
    id: FrogId.sleepy,
    name: '졸린 개구리',
    rarity: Rarity.common,
    line: '일어난 걸 본 사람이 없다',
    habit: '콧방울이 터지면 잠깐 놀라지만, 곧 다시 잔다.',
    hint: '어디선가 코 고는 소리가 난다',
    croak: '…음냐',
  ),
  FrogSpec(
    id: FrogId.lotus,
    name: '연잎 쓴 개구리',
    rarity: Rarity.common,
    line: '비가 안 와도 일단 쓰고 나온다',
    habit: '부끄러우면 연잎을 푹 눌러쓰고 숨는다.',
    hint: '연잎 하나가 걸어 다닌다는 소문',
    croak: '개…굴',
  ),
  FrogSpec(
    id: FrogId.tangerine,
    name: '귤 얹은 개구리',
    rarity: Rarity.sometimes,
    line: '연못을 온천이라고 믿고 있다',
    habit: '귤이 기울면 고개도 같이 기운다. 떨어뜨린 적은 없다.',
    hint: '새콤한 냄새가 물 위로 번진다',
    croak: '개구울~',
  ),
  FrogSpec(
    id: FrogId.fishing,
    name: '낚시하는 개구리',
    rarity: Rarity.sometimes,
    line: '장화만 벌써 세 켤레째',
    habit: '물고기도 가끔 낚는다. 대부분은 장화다.',
    hint: '누가 자꾸 찌를 던져 놓는다',
    croak: '쉿!',
  ),
];

/// 앞 개구리를 맞이한 뒤 이 개구리가 오기까지 걸리는 시간.
/// 첫 해금 5분에서 시작해 한 마리마다 5분씩 길어진다. (5, 10, 15, …)
Duration waitFor(FrogId id) =>
    Duration(minutes: 5 * frogCatalog.indexWhere((f) => f.id == id));

FrogSpec specOf(FrogId id) => frogCatalog.firstWhere((f) => f.id == id);
