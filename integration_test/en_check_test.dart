// 영어 화면 네 곳 확인(uk 12-10 EN_SCREEN_CHECK) — 화면 언어를 영어로 두고 언어감각·접사(절벽 단어)·커리큘럼·글자와 발음을 찍는다.
// 실행: SHOT_DISPLAY=1 /usr/bin/python3 tools/pane_shots.py <아이폰 UDID> <출력폴더> integration_test/en_check_test.dart
// 컷마다 화면에 남은 한글을 `HANGUL:<컷>:<글>` 로 찍는다(로그에서 grep). 본보기 = ~/talkverse/english 같은 이름 파일.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:persian_universe/core/ui_lang.dart';
import 'package:persian_universe/embed.dart';
import 'package:persian_universe/screens/alphabet_screen.dart';
import 'package:persian_universe/screens/curriculum_screen.dart';
import 'package:persian_universe/screens/sense_course_screen.dart';
import 'package:persian_universe/screens/sync_screen.dart';
import 'package:persian_universe/screens/word_freq_screen.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final hangul = RegExp(r'[가-힣]');

  Future<void> wait(WidgetTester t, int ms) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  void scan(WidgetTester t, String name) {
    final seen = <String>{};
    for (final e in find.byType(RichText).evaluate()) {
      final s = (e.widget as RichText).text.toPlainText();
      if (hangul.hasMatch(s) && seen.add(s)) {
        // ignore: avoid_print
        print('HANGUL:$name:${s.replaceAll('\n', ' ')}');
      }
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 1800);
    scan(t, name);
    // ignore: avoid_print
    print('SHOT:$name');
    await wait(t, 2500);
  }

  Future<void> step(String name, Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      // ignore: avoid_print
      print('SKIP:$name $e');
    }
  }

  NavigatorState nav(WidgetTester t) =>
      t.state<NavigatorState>(find.byType(Navigator).first);

  Future<void> back(WidgetTester t) async {
    while (nav(t).canPop()) {
      nav(t).pop();
      await wait(t, 500);
    }
  }

  Future<void> push(WidgetTester t, Widget w, {int ms = 3000}) async {
    nav(t).push(MaterialPageRoute<void>(builder: (_) => w));
    await wait(t, ms);
  }

  Future<void> down(WidgetTester t, [double dy = 700]) async {
    await t.drag(find.byType(Scrollable).first, Offset(0, -dy));
    await wait(t, 800);
  }

  testWidgets('en check', timeout: const Timeout(Duration(minutes: 15)), (
    t,
  ) async {
    await embedInit(standalone: true);
    await t.pumpWidget(embedApp());
    await wait(t, 3000);
    await step('download', () async {
      if (find.byType(SyncScreen).evaluate().isNotEmpty) {
        await t.tap(
          find.descendant(
            of: find.byType(SyncScreen),
            matching: find.byType(OutlinedButton),
          ),
        );
        await wait(t, 1500);
      }
    });
    await step('pick-en', () async {
      if (find.byKey(const ValueKey('ui-lang-en')).evaluate().isEmpty) return;
      await t.tap(find.byKey(const ValueKey('ui-lang-en')));
      await wait(t, 500);
      await t.tap(find.byKey(const ValueKey('ui-lang-ok')));
      await wait(t, 3000);
    });
    await UiLang.set('en');
    await wait(t, 12000); // 서버 뜻풀이 묶음(i18n_content/en) 받기

    // 1) 언어감각: 목록 + 회차 본문(위 · 아래)
    await step('sense', () async {
      await push(t, const SenseCourseScreen(), ms: 4000);
      await shot(t, '01_sense_list_en');
      await back(t);
      await push(t, const SenseLessonScreen(index: 0), ms: 5000);
      await shot(t, '02_sense_lesson_en');
      await down(t);
      await shot(t, '03_sense_lesson_lower_en');
      await back(t);
    });
    // 2) 접사·어근 = 절벽 단어(어미·접사 칸) + 낱말 하나
    await step('affix', () async {
      await push(t, const WordFreqScreen(), ms: 4000);
      await shot(t, '04_cliff_affix_en');
      await t.tap(
        find
            .byWidgetPredicate((w) => w.runtimeType.toString() == '_WordTile')
            .first,
      );
      await wait(t, 2000);
      await shot(t, '05_cliff_affix_sheet_en');
      await back(t);
    });
    // 3) 커리큘럼
    await step('curriculum', () async {
      await push(t, const CurriculumScreen(), ms: 4000);
      await shot(t, '06_curriculum_en');
      await down(t, 500);
      await shot(t, '06b_curriculum_lower_en');
      await back(t);
    });
    // 4) 글자·소리: 글자 띠 + 한 장(아래 설명까지)
    await step('alphabet', () async {
      await push(t, const AlphabetScreen(), ms: 3000);
      await shot(t, '07_alphabet_en');
      await down(t);
      await shot(t, '08_alphabet_lower_en');
      await back(t);
    });
  });
}
