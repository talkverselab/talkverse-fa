// 심사용 화면 모음(uk 공지 12-08) — 화면마다 'SHOT:<이름>' 을 찍는다.
// 실행: python3 tools/pane_shots.py <아이폰 UDID> <출력폴더> integration_test/review_shots_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:persian_universe/core/ui_lang.dart';
import 'package:persian_universe/embed.dart';
import 'package:persian_universe/screens/alphabet_screen.dart';
import 'package:persian_universe/screens/chunk_search_screen.dart';
import 'package:persian_universe/screens/custom_script_screen.dart';
import 'package:persian_universe/screens/dialogue_screen.dart';
import 'package:persian_universe/screens/grammar_lesson_screen.dart';
import 'package:persian_universe/screens/keyboard_screen.dart';
import 'package:persian_universe/screens/l0_course_screen.dart';
import 'package:persian_universe/screens/login_screen.dart';
import 'package:persian_universe/screens/paywall_screen.dart';
import 'package:persian_universe/screens/sense_course_screen.dart';
import 'package:persian_universe/screens/sentence_flashcard_screen.dart';
import 'package:persian_universe/screens/speaking_practice_screen.dart';
import 'package:persian_universe/screens/sync_screen.dart';
import 'package:persian_universe/screens/topic_vocab_screen.dart';
import 'package:persian_universe/screens/ui_lang_select_screen.dart';
import 'package:persian_universe/screens/word_flashcard_screen.dart';
import 'package:persian_universe/screens/word_freq_screen.dart';
import 'package:persian_universe/widgets/episode_intro.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> wait(WidgetTester t, int ms) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 1500);
    // ignore: avoid_print
    print('SHOT:$name');
    await wait(t, 2500);
  }

  Future<void> step(String what, Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      // ignore: avoid_print
      print('STEPFAIL:$what $e');
    }
  }

  NavigatorState nav(WidgetTester t) => t.state<NavigatorState>(find.byType(Navigator).first);

  Future<void> open(WidgetTester t, Widget w, String name, {int ms = 3000}) async {
    await step(name, () async {
      nav(t).push(MaterialPageRoute(builder: (_) => w));
      await wait(t, ms);
      await shot(t, name);
      nav(t).pop();
      await wait(t, 1200);
    });
  }

  Future<void> paywall(WidgetTester t, String name) async {
    await step(name, () async {
      PaywallScreen.show(t.element(find.byType(Scaffold).first));
      await wait(t, 5000);
      await shot(t, '${name}_top');
      // 시트 아래쪽(가격·구매·해지 안내·복원)
      final sc = find.descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable)).first;
      await t.drag(sc, const Offset(0, -2000));
      await wait(t, 1500);
      await shot(t, '${name}_bottom');
      while (nav(t).canPop()) {
        nav(t).pop();
        await wait(t, 800);
      }
    });
  }

  Future<void> tab(WidgetTester t, String label) async =>
      step('tab $label', () async {
        final bar = find.byType(NavigationBar).evaluate().isNotEmpty ? find.byType(NavigationBar) : find.byType(NavigationRail);
        await t.tap(find.descendant(of: bar, matching: find.text(label)).first);
        await wait(t, 2000);
      });

  // 회화 목록 → 생활 → 녹음·그림 있는 편 → 뒤로 → 잠긴 편
  Future<void> dialogues(WidgetTester t, String lang, String n, {bool locked = true}) async {
    await step('dialogue $lang', () async {
      nav(t).push(MaterialPageRoute(builder: (_) => const DialogueHomeScreen()));
      await wait(t, 3000);
      await shot(t, '${n}a_dialogue_home_$lang');
      await t.tap(find.textContaining(lang == 'ko' ? '생활' : 'Daily life').last);
      await wait(t, 2000);
      await shot(t, '${n}b_dialogue_list_$lang');
      await t.tap(find.textContaining(lang == 'ko' ? '비결은 티백' : 'tea bag').first, warnIfMissed: false);
      await wait(t, 5000);
      await shot(t, '${n}c_dialogue_episode_$lang');
      // 새 단어 카드를 끝까지 넘김 → 문법 한 장 → 대사(뜻·듣기 단추)
      for (var i = 0; i < 14 && find.byType(EpisodeWordIntro).evaluate().isNotEmpty; i++) {
        await t.tap(find.descendant(of: find.byType(EpisodeWordIntro), matching: find.byType(FilledButton)).last, warnIfMissed: false);
        await wait(t, 700);
      }
      if (find.byType(EpisodeGrammarIntro).evaluate().isNotEmpty) {
        await shot(t, '${n}d2_dialogue_grammar_$lang');
        await t.tap(find.descendant(of: find.byType(EpisodeGrammarIntro), matching: find.byType(FilledButton)).last, warnIfMissed: false);
        await wait(t, 2000);
      }
      await shot(t, '${n}e_dialogue_lines_$lang');
      // 그림·녹음으로 듣는 화면
      if (find.byIcon(Icons.play_circle_outline).evaluate().isNotEmpty) {
        await t.tap(find.byIcon(Icons.play_circle_outline).first, warnIfMissed: false);
        await wait(t, 5000);
        await shot(t, '${n}f_dialogue_play_$lang');
        await t.pageBack();
        await wait(t, 1500);
      }
      await t.pageBack();
      await wait(t, 1500);
      if (locked) {
        await t.tap(find.textContaining(lang == 'ko' ? '배불러요' : 'really full').first, warnIfMissed: false);
        await wait(t, 3000);
        await shot(t, '${n}d_dialogue_locked_$lang');
        await t.pageBack();
        await wait(t, 1500);
      }
    });
    // 남은 경로를 첫 화면까지 되돌림
    await step('back', () async {
      while (nav(t).canPop()) {
        nav(t).pop();
        await wait(t, 600);
      }
    });
  }

  testWidgets('review shots', timeout: const Timeout(Duration(minutes: 25)), (t) async {
    // 첫 실행 그대로(앱을 지우고 깐 상태): 내려받기 → 화면 언어 고르기 → 홈
    await embedInit(standalone: true);
    await t.pumpWidget(embedApp());
    await wait(t, 4000);
    await step('first download', () async {
      if (find.byType(SyncScreen).evaluate().isNotEmpty) {
        await shot(t, '00a_first_download');
        await t.tap(find.descendant(of: find.byType(SyncScreen), matching: find.byType(OutlinedButton)).last, warnIfMissed: false);
        await wait(t, 3000);
      }
    });
    await step('first lang', () async {
      if (find.byType(UiLangSelectScreen).evaluate().isNotEmpty) {
        await shot(t, '00b_first_ui_lang');
        await t.ensureVisible(find.text('한국어').first);
        await t.tap(find.text('한국어').first, warnIfMissed: false);
        await wait(t, 1000);
        await t.tap(find.descendant(of: find.byType(UiLangSelectScreen), matching: find.byType(FilledButton)).last, warnIfMissed: false);
        await wait(t, 4000);
      }
    });
    if (!UiLang.chosen || UiLang.code != 'ko') await UiLang.set('ko');
    await wait(t, 3000);
    await shot(t, '01_home_ko');
    await tab(t, '학습');
    await shot(t, '02_tab_learn_ko');
    await tab(t, '달성률');
    await shot(t, '03_tab_progress_ko');
    await tab(t, '프로필');
    await shot(t, '04_tab_profile_ko');
    await tab(t, '홈');

    await open(t, const L0CourseScreen(), '05_l0_sentences_ko');
    await dialogues(t, 'ko', '06');
    await open(t, const WordFreqScreen(), '07_cliff_words_ko');
    await open(t, const TopicVocabScreen(), '08_words_ko');
    await open(t, const WordFlashcardScreen(), '09_word_card_ko');
    await open(t, const AlphabetScreen(), '10_alphabet_ko');
    await open(t, const SenseCourseScreen(), '11_sense_ko');
    await open(t, const GrammarHubScreen(), '12_grammar_ko');
    await open(t, const SpeakingPracticeScreen(), '13_speaking_ko');
    await open(t, const SentenceFlashcardScreen(), '14_sentence_card_ko');
    await open(t, const CustomScriptScreen(), '15_custom_dialogue_ko');
    await open(t, const KeyboardScreen(), '16_keyboard_ko');
    await open(t, const ChunkSearchScreen(), '18_chunk_search_ko');
    await open(t, const UiLangSelectScreen(), '19_ui_lang_select_ko');
    await paywall(t, '20_paywall_ko');
    await open(t, const LoginScreen(), '21_login_ko');

    // 영어 화면
    await step('to en', () async {
      await UiLang.set('en');
      await wait(t, 6000);
    });
    await shot(t, '31_home_en');
    await tab(t, 'Study');
    await shot(t, '31b_tab_learn_en');
    await tab(t, 'Home');
    await dialogues(t, 'en', '32');
    await open(t, const WordFreqScreen(), '33_cliff_words_en');
    await open(t, const TopicVocabScreen(), '34_words_en');
    await open(t, const WordFlashcardScreen(), '35_word_card_en');
    await paywall(t, '36_paywall_en');
    await step('back ko', () => UiLang.set('ko'));
  });
}
