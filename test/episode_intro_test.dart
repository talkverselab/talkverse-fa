import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/services/dialogue_service.dart';
import 'package:persian_universe/widgets/episode_intro.dart';

Dialogue _d() => Dialogue.fromJson({
      'id': 'r1_x',
      'goal': '길 묻기',
      'turns': [
        {'num': 1, 'speaker': 'A', 'tl': 'ببخشید آقا، بازار کجا است؟', 'tl_col': 'ببخشید آقا، بازار کجاست؟', 'ko': '시장이 어디예요?', 'note': 'ببخشید = 실례합니다', 'new': ['بازار', 'دیدن', '없는말']},
        {'num': 2, 'speaker': 'B', 'tl': 'x', 'ko': 'y', 'note': 'ببخشید = 실례합니다', 'new': ['بازار']},
      ],
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('새 낱말: 턴의 new 가운데 뜻이 있고 L0 가 아닌 것만, 겹침 없이', () async {
    final w = await EpisodeWordIntro.wordsOf(_d());
    expect([for (final x in w) x.word], ['بازار']); // دیدن = L0(41위), 없는말 = 뜻 없음
    expect(w.first.ko, isNotEmpty);
  });

  test('문법 한 장: 턴의 「표현 = 뜻」을 겹침 없이', () {
    final p = EpisodeGrammarIntro.points(_d());
    expect(p.length, 1);
    expect(p.first.$1, 'ببخشید');
    expect(p.first.$2, '실례합니다');
  });

  testWidgets('문법 한 장 화면: 외우지 마세요 안내와 회화 보기 단추', (t) async {
    var done = false;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: EpisodeGrammarIntro(dialogue: _d(), onDone: () => done = true))));
    expect(find.textContaining('외우지 마세요'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('grammar-next')));
    expect(done, isTrue);
  });
}
