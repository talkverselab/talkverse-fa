import 'package:flutter/material.dart';
import 'package:persian_universe/core/tr_text.dart' as tt;
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/core/l10n.dart';
import 'package:persian_universe/core/theme.dart';
import 'package:persian_universe/screens/ui_lang_select_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 화면 언어 고르기(사용자 12-03) — 29개(한국어 + 번역 28개, 12-13 7개 더함 · 페르시아어는 가르치는 말이라 없음), 묶음에 없는 문장은 한국어.
void main() {
  tearDown(() {
    UiLang.code = 'ko';
    UiLang.chosen = false;
  });

  test('목록: 29개, 겹침 없음, 페르시아어 없음·베트남어 있음, 12-13 7개는 뒤에, 아랍어만 RTL', () {
    final codes = [for (final l in UiLang.langs) l.$1];
    expect(codes.length, 29);
    expect(codes.toSet().length, 29);
    expect(codes.contains('fa'), isFalse);
    expect(codes, containsAll(['ko', 'en', 'zh-Hant', 'vi', 'nl']));
    expect(codes.sublist(22), ['zh-Hans', 'ru', 'tr', 'pl', 'hu', 'el', 'ar']);
    expect(codes.where(UiLang.isRtl).toList(), ['ar']);
    UiLang.code = 'ar';
    expect(UiLang.rtl, isTrue);
    expect(UiLang.arrowFwd, '←');
    UiLang.code = 'en';
    expect(UiLang.rtl, isFalse);
    expect(UiLang.arrowFwd, '→');
  });

  test('옮기기: 묶음에 있으면 번역, 없으면 한국어, 자리표 채움, 한글 없는 글은 그대로', () {
    UiLang.code = 'en';
    UiLang.apply('{"s":{"저장":"Save","{0}묶음":"Set {0}","빈":""}}');
    expect(tr('저장'), 'Save');
    expect(tr(' 저장 '), ' Save ');
    expect(trf('{0}묶음', [3]), 'Set 3');
    expect(tr('없는 문장'), '없는 문장');
    expect(tr('빈'), '빈');
    expect(tr('سلام'), 'سلام');
    UiLang.code = 'ko';
    expect(tr('저장'), '저장');
  });

  testWidgets('뜻풀이 묶음: 화면 문구 뒤에 얹고(화면 문구가 이김), 이름 틀과 Text 가 따라간다', (t) async {
    UiLang.code = 'en';
    UiLang.apply('{"s":{"저장":"Save"}}');
    UiLang.apply('{"s":{"저장":"Store","안녕하세요":"Hello"},"t":[["{0} 씨, 반가워요","Nice to meet you, {0}"]]}', add: true);
    expect(tr('저장'), 'Save');
    expect(tr('안녕하세요'), 'Hello');
    expect(tr('Alex 씨, 반가워요'), 'Nice to meet you, Alex');
    await t.pumpWidget(const MaterialApp(home: tt.Text('안녕하세요')));
    expect(find.text('Hello'), findsOneWidget);
    UiLang.code = 'ko';
    UiLang.apply('{"s":{}}');
  });

  testWidgets('고르기 화면: 언어를 누르고 OK → 저장되고 onDone', (t) async {
    SharedPreferences.setMockInitialValues({});
    var done = false;
    await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: UiLangSelectScreen(onDone: () => done = true)));
    await t.tap(find.byKey(const ValueKey('ui-lang-ja')));
    await t.pump();
    expect(find.text('OK · 日本語'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('ui-lang-ok')));
    for (var i = 0; i < 10 && !done; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump();
    }
    expect(done, isTrue);
    expect(UiLang.code, 'ja');
    expect(UiLang.chosen, isTrue);
    expect(t.takeException(), isNull);
  });
}
