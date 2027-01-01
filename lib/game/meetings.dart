import 'frog_catalog.dart';
import 'incidents.dart';

/// 짝이 아닌 둘을 붙여 놓았을 때의 짧은 대화. (데려온 쪽, 원래 있던 쪽)
const _chats = [
  ('안녕.', '응. 안녕.'),
  ('여기 앉아도 돼?', '이미 앉았잖아.'),
  ('…', '…'),
  ('오늘 날씨 좋다.', '물속은 늘 젖어 있어.'),
  ('나 왜 여기 있지?', '나도 그게 궁금해.'),
  ('우리 좀 닮았다.', '둘 다 개구리니까.'),
  ('밥 먹었어?', '파리 한 마리.'),
  ('좀 비켜 줄래?', '네가 왔잖아.'),
  ('배고프다.', '나 쳐다보지 마.'),
  ('개굴.', '개굴?'),
  ('커다란 손이 날 옮겼어.', '나도 당해 봤어.'),
  ('비밀 하나 말해 줄까?', '하지 마. 나 입 싸.'),
  ('같이 멍때릴래?', '이미 하고 있었어.'),
  ('너 키 컸어?', '연잎이 높은 거야.'),
  ('여기 자주 와?', '살아.'),
  ('춥지 않아?', '방금까지는 안 추웠어.'),
];

const _alone = [
  '여기 내려놓는다고?',
  '혼자 있는 것도 나쁘지 않네.',
  '우리 집은 저쪽인데.',
  '오, 여기 경치 좋다.',
  '물 차갑다.',
  '나 여기서 뭐 하면 돼?',
];

const _lifted = ['으악!', '어? 어어?', '높다!', '내려 줘…', '오, 난다!', '간지러워!'];

String liftedCry(FrogId id, int times) =>
    _lifted[(id.index + times) % _lifted.length];

/// 둘을 붙여 놓으면 벌어지는 대단치 않은 일.
Incident chatOf(FrogId brought, FrogId other) {
  final (a, b) =
      _chats[(brought.index * 31 + other.index * 17) % _chats.length];
  return Incident.meeting(
    cast: [other, brought],
    beats: [Beat(.5, brought, a), Beat(2.9, other, b)],
  );
}

/// 아무도 없는 물 위에 내려놓았을 때.
Incident aloneOf(FrogId id, int times) => Incident.meeting(
      cast: [id],
      beats: [Beat(.5, id, _alone[(id.index * 5 + times) % _alone.length])],
      length: 4.8,
    );

/// 둘이 함께 나오는 사건들.
List<Incident> storiesOf(FrogId a, FrogId b) => [
      for (final i in incidents)
        if (i.cast.contains(a) && i.cast.contains(b)) i,
    ];
