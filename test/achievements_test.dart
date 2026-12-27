import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/screens/progress_screen.dart';
import 'package:persian_universe/services/achievement_service.dart';
import 'package:persian_universe/services/achievements.dart';
import 'package:persian_universe/widgets/achievement_desk.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('연속 일수: 오늘 또는 어제까지 이어진 날', () {
    final now = DateTime(2026, 12, 3);
    expect(Achieve.streakOf({'2026-12-03', '2026-12-02', '2026-12-01'}, now), 3);
    expect(Achieve.streakOf({'2026-12-02', '2026-12-01'}, now), 2); // 오늘은 아직
    expect(Achieve.streakOf({'2026-12-01'}, now), 0);
    expect(Achieve.streakOf({}, now), 0);
  });

  test('전체 달성률은 갈래마다 같은 무게 · 배지 수', () {
    const s = AchSnapshot([AchArea('a', '', 'A', 1, 2, ''), AchArea('b', '', 'B', 4, 4, '')], [AchBadge('x', '', '', '', true), AchBadge('y', '', '', '', false)], 0, 0);
    expect(s.overall, 75);
    expect(s.earned, 1);
    expect(s.areas[1].complete, isTrue);
  });

  final now = DateTime(2026, 12, 27);
  AchArea of(AchSnapshot s, String k) => s.areas.firstWhere((a) => a.key == k);
  Set<String> got(AchSnapshot s) => {for (final b in s.badges) if (b.earned) b.id};

  test('갈래: 자료가 없는 것은 빠지고, 외운 낱말은 단어표와 단어 카드에 따로 센다', () {
    expect(Achieve.build(const AchInput(), now).areas, isEmpty);
    expect(got(Achieve.build(const AchInput(), now)), isEmpty, reason: '빈 앱에서 「모두 채움」 배지가 나오지 않는다');
    final s = Achieve.build(
        const AchInput(
          glyphDone: 200, glyphTotal: 114, turnsLearned: 3, turnsTotal: 143, speakDone: 1, speakAll: 10,
          dialogues: {'R1': (2, 2), 'R2': (0, 3)},
          cliffWords: [('آب', 1), ('نان', 50)], cardWords: {'آب', 'چای'}, memorized: {'آب', 'چای'},
          days: {'2026-12-27', '2026-12-26', '2026-12-25'},
        ),
        now);
    expect([for (final a in s.areas) a.key], ['glyph', 'dlg_R1', 'dlg_R2', 'turns', 'speak', 'cliff', 'words']);
    expect((of(s, 'glyph').done, of(s, 'glyph').complete), (114, true));
    expect((of(s, 'turns').done, of(s, 'speak').done, of(s, 'speak').total), (3, 1, 143));
    expect((of(s, 'cliff').done, of(s, 'words').done), (1, 2));
    expect(got(s), {'glyph1', 'glyph', 'dlg1', 'dlgL1', 'speak1', 'speak10', 'wordL0', 'streak3'});
    expect({for (final b in s.badges) b.id}.length, s.badges.length);
  });

  test('단어 카드 낱말을 센다', () {
    expect(Achieve.cardWordsOf(File('assets/data/vocab/travel_words.json').readAsStringSync()).length, 40);
  });

  test('갈래·배지 글은 21개 언어 묶음에 모두 있다', () {
    final s = Achieve.build(
        const AchInput(glyphTotal: 1, l0Days: 1, senseTotal: 1, dialogues: {'R1': (0, 1), 'R2': (0, 1), 'R3': (0, 1)}, turnsTotal: 1, cliffWords: [('آب', 1)], cardWords: {'آب'}), now);
    expect(s.areas.length, 10);
    final keys = {
      for (final a in s.areas) ...[a.title, if (a.unit.isNotEmpty) a.unit],
      for (final b in s.badges) ...[b.title, b.how],
      '학습 자료를 준비하지 못했어요', '저장 공간이 부족하지 않은지 확인한 뒤 다시 시도해 주세요. 계속 안 되면 앱을 지웠다가 다시 설치해 주세요.', '다시 시도',
    };
    final files = Directory('assets/data/i18n').listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList();
    expect(files.length, 21);
    expect([
      for (final f in files)
        for (final k in keys)
          if (((json.decode(f.readAsStringSync()) as Map)['s'] as Map)[k] == null) '${f.path} $k',
    ], isEmpty);
  });

  testWidgets('달성률 탭: 늘 「전체/전체」이던 카드와 열 수 없는 동사 카드가 없고, 예전 기록의 날도 공부한 날로 센다', (t) async {
    final d = DateTime.now();
    final today = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({'fa_achievements_v1': '{"episodes":{"r1_life_a1":"$today"},"cards":{},"daily":{"$today":{"episodes":1}},"glyphs":[]}', 'fa__migrated_v1': true});
    t.view.physicalSize = const Size(390, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: ProgressScreen()));
    for (var i = 0; i < 100 && find.byKey(const ValueKey('achieve-overall')).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump();
    }
    expect(find.byKey(const ValueKey('ach-area-glyph')), findsOneWidget);
    expect(find.text('🔥 1일 연속 · 공부한 날 1일'), findsOneWidget);
    expect(find.byType(AchievementDesk), findsOneWidget);
    expect(find.text('빈도 단어 (DB)'), findsNothing);
    expect(find.text('핵심 동사'), findsNothing);
    expect(AchievementService.instance.activeDays, {today});
    expect(await t.runAsync(Achieve.currentStreak), 1);
    expect(t.takeException(), isNull);
  });
}
