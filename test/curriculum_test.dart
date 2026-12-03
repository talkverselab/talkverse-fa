import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/services/access.dart';
import 'package:persian_universe/core/theme.dart';
import 'package:persian_universe/screens/curriculum_screen.dart';
import 'package:persian_universe/services/curriculum_service.dart';
import 'package:persian_universe/services/dialogue_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Dialogue _d(String id, String island, int n) => Dialogue.fromJson({
      'id': id,
      'region': 'R1',
      'island': island,
      'turns': [
        for (var i = 1; i <= n; i++) {'num': i, 'speaker': i.isOdd ? 'A' : 'B', 'tl': 'جمله $id $i', 'ko': '뜻$id$i'}
      ],
    });

void main() {
  test('저장 키 = 언어 접두 fa_curriculum_v1', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final svc = CurriculumService.instance;
    svc.state = CurriculumState(level: 'R1');
    await svc.save();
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('fa_curriculum_v1');
    expect(raw, isNotNull);
    expect((json.decode(raw!) as Map)['level'], 'R1');
  });

  group('점수 80% 경계', () {
    test('소수점 버림', () {
      expect(scorePercent(7, 9), 77);
      expect(scorePercent(2, 3), 66);
      expect(scorePercent(0, 0), 0);
    });
    test('80% 이상만 통과', () {
      expect(isPass(8, 10), isTrue);
      expect(isPass(79, 100), isFalse);
      expect(isPass(4, 5), isTrue);
      expect(isPass(23, 29), isFalse); // 79.3 → 79
      expect(isPass(24, 30), isTrue);
    });
    test('시험 기록 — 통과면 편 통과, 아니면 틀린 편 연습 다시', () {
      final st = CurriculumState(course: Course('c', ['a', 'b'], practiced: ['a', 'b']));
      expect(st.recordExam(7, 10, {'b'}, '2026-11-22'), isFalse);
      expect(st.course!.practiced, ['a']);
      expect(st.passedDialogues, isEmpty);
      st.course!.practiced.add('b');
      expect(st.recordExam(8, 10, {}, '2026-11-23'), isTrue);
      expect(st.course!.passedAt, '2026-11-23');
      expect(st.passedDialogues, ['a', 'b']);
      expect(st.course!.examScores, [70, 80]);
    });
  });

  group('간격 반복 날짜', () {
    test('1일 → 3일 → 7일 → 졸업', () {
      final st = CurriculumState();
      st.enqueue('x#1', '2026-11-22');
      expect(st.review.single.due, '2026-11-23');
      st.grade('x#1', true, '2026-11-23');
      expect(st.review.single.due, '2026-11-26');
      st.grade('x#1', true, '2026-11-26');
      expect(st.review.single.due, '2026-12-03');
      st.grade('x#1', true, '2026-12-03');
      expect(st.review, isEmpty);
    });
    test('틀리면 1일 뒤 처음 간격으로', () {
      final st = CurriculumState();
      st.enqueue('x#1', '2026-11-22');
      st.grade('x#1', true, '2026-11-23');
      st.grade('x#1', false, '2026-11-26');
      expect(st.review.single.step, 0);
      expect(st.review.single.due, '2026-11-27');
    });
    test('달·해 넘김', () {
      expect(addDays('2026-12-30', 3), '2027-01-02');
      expect(addDays('2028-02-28', 1), '2028-02-29');
    });
  });

  group('하루 분량·연속', () {
    test('새 편 목표를 채우고 복습이 없으면 끝, 연속 일수', () {
      final st = CurriculumState(dailyGoal: 1, course: Course('c', ['a', 'b']));
      expect(st.dayDone('2026-11-22'), isFalse);
      st.markPracticed('a', [1, 2], '2026-11-22');
      expect(st.dayDone('2026-11-22'), isTrue);
      expect(st.streakShown('2026-11-22'), 1);
      // 다음 날: 복습 2줄 + 새 편 1
      expect(st.dueReview('2026-11-23').length, 2);
      st.grade('a#1', true, '2026-11-23');
      st.grade('a#2', true, '2026-11-23');
      st.markPracticed('b', [1], '2026-11-23');
      expect(st.todayReview, 2);
      expect(st.streakShown('2026-11-23'), 2);
      expect(st.streakShown('2026-11-25'), 0);
    });
    test('저장 형식 왕복', () {
      final st = CurriculumState(level: 'R1', course: Course('c', ['a']));
      st.markPracticed('a', [1], '2026-11-22');
      final back = CurriculumState.fromJson(st.toJson());
      expect(back.toJson(), st.toJson());
      expect(st.toJson().keys, containsAll(['level', 'dailyGoal', 'course', 'passedDialogues', 'review', 'streak']));
    });
  });

  group('문제·추천', () {
    test('편마다 줄 수만큼, 최대 10, 보기 4개 중 정답 1', () {
      final a = _d('a', 'friends', 12), b = _d('b', 'life', 4);
      final qs = buildQuestions(a, limit: 10, pool: [b]);
      expect(qs.length, 10);
      for (final q in qs) {
        expect(q.choices.length, 4);
        expect(q.choices.toSet().length, 4);
        expect(q.choices[q.answer], '뜻a${q.turn}');
      }
      expect(buildQuestions(b, limit: 10, pool: [a]).length, 4);
    });
    test('시험 문제 수: 편당 최소 3, 전체 최대 30', () {
      expect(examPerDialogue(3), 10);
      expect(examPerDialogue(5), 6);
      expect(examPerDialogue(10), 3);
    });
    test('추천 = 안 한 편, 주제 겹치지 않게', () {
      final list = [_d('f1', 'friends', 2), _d('f2', 'friends', 2), _d('l1', 'life', 2), _d('w1', 'work', 2)];
      final r = recommend(list, {'l1'}, {}, 3);
      expect(r, ['f1', 'w1', 'f2']);
    });
  });

  testWidgets('시험 화면 — 고르고 결과까지', (t) async {
    final a = _d('a', 'friends', 5);
    final qs = buildQuestions(a, limit: 2);
    await t.pumpWidget(MaterialApp(home: CurriculumQuizScreen(title: 'T', questions: qs, mode: QuizMode.exam)));
    for (var i = 0; i < 2; i++) {
      await t.tap(find.text(qs[i].choices[qs[i].answer]));
      await t.pump();
      await t.tap(find.byType(FilledButton).last);
      await t.pump();
    }
    expect(find.textContaining('100'), findsOneWidget);
  });

  testWidgets('커리큘럼 화면: 레벨 → 추천으로 채우기, 좁은 칸에서도 넘치지 않음', (t) async {
    await t.runAsync(() => CurriculumService.instance.ensureLoaded());
    CurriculumService.instance.state = CurriculumState(); // 앞 테스트가 남긴 레벨·코스를 비움
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(300, 900);
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const CurriculumScreen()));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump();
    }
    expect(find.text('회화 레벨을 골라요'), findsOneWidget);
    await t.tap(find.text('1단계').first);
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump();
    }
    await t.tap(find.text('추천으로 채우기'));
    await t.pump();
    expect(find.text('5/5편으로 코스 시작'), findsOneWidget);
    for (final w in [300.0, 390.0, 744.0]) {
      t.view.physicalSize = Size(w, 900);
      await t.pump();
      expect(t.takeException(), isNull);
    }
  });
  group('단계 설정(§12)', () {
    test('옛 회화 레벨 → 단계 번호, JSON 해석', () {
      expect(CurriculumService.stageOfR('R0'), '1');
      expect(CurriculumService.stageOfR('R1'), '1');
      expect(CurriculumService.stageOfR('R3'), '3');
      expect(CurriculumService.stageOfR('3'), isNull);
      expect(CurriculumService.parseCfg('{"rev":1,"stages":[]}'), isNull);
      expect(CurriculumService.parseCfg('깨짐'), isNull);
      expect(CurriculumService.parseCfg('{"rev":2,"stages":[{"n":1,"dialogueIds":[]}]}')?['rev'], 2);
    });

    testWidgets('단계 목록·편은 JSON 대로 — 없는 편 건너뜀, 빈 단계 숨김, JSON 없으면 옛 레벨', (t) async {
      await t.runAsync(() => CurriculumService.instance.ensureLoaded());
      final svc = CurriculumService.instance;
      final keep = svc.cfg;
      addTearDown(() => svc.cfg = keep);
      expect(keep, isNotNull); // 앱에 묶은 assets/curriculum_fa.json
      expect(svc.levels(), ['1', '2', '3']);
      Access.premiumOverride = false;
      expect(svc.levelList('1').length, 14); // 무료 사용자는 열 수 있는 편만(무료 범위 12-03)
      Access.premiumOverride = true; // 아래는 단계 구성 검사 — 이용권이 있으면 전편
      addTearDown(() => Access.premiumOverride = null);
      expect(svc.levelList('1').length, 28);
      svc.cfg = {
        'rev': 9,
        'stages': [
          {'n': 2, 'title': '2단계', 'dialogueIds': ['없는편', 'r1_love_a3']},
          {'n': 1, 'title': '1단계', 'dialogueIds': ['r1_friends_b1']},
          {'n': 4, 'title': '4단계', 'dialogueIds': ['없는편']},
        ],
      };
      expect(svc.levels(), ['1', '2']);
      expect(svc.levelList('2').map((d) => d.id), ['r1_love_a3']);
      expect(svc.levelTitle('2'), '2단계');
      expect(svc.nextLevel('1'), '2');
      expect(svc.nextLevel('2'), isNull);
      svc.cfg = null;
      expect(svc.levels(), ['R1', 'R2', 'R3']);
    });
  });
  test('단계 값 pick·pass·daily 는 JSON 에서, 없으면 기본값 · 시험 판정도 pass 로', () {
    final svc = CurriculumService.instance;
    final keep = svc.cfg;
    svc.cfg = {
      'rev': 9,
      'stages': [
        {'n': 1, 'dialogueIds': [], 'pick': [2, 4], 'pass': 70, 'daily': {'light': 1, 'normal': 3, 'focus': 5}},
        {'n': 2, 'dialogueIds': []},
      ],
    };
    expect(svc.pickOptions('1'), [2, 4]);
    expect(svc.passFor('1'), 70);
    expect(svc.dailyFor('1'), (1, 3, 5));
    expect(svc.pickOptions('2'), [3, 5, 10]);
    expect(svc.passFor('2'), 80);
    expect(svc.dailyFor('2'), (1, 2, 3));
    svc.cfg = keep;
    final st = CurriculumState()..course = Course('c', ['a']);
    expect(st.recordExam(7, 10, {}, '2026-11-23', pass: 70), isTrue);
    final st2 = CurriculumState()..course = Course('c', ['a']);
    expect(st2.recordExam(7, 10, {}, '2026-11-23'), isFalse);
  });
}
