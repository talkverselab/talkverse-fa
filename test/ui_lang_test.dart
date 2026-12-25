import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:persian_universe/core/tr_text.dart' as tt;
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/core/l10n.dart';
import 'package:persian_universe/core/theme.dart';
import 'package:persian_universe/screens/ui_lang_select_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 화면 언어 고르기(사용자 12-03) — 22개(한국어 + 번역 21개, 페르시아어는 가르치는 말이라 없음), 묶음에 없는 문장은 한국어.
void main() {
  tearDown(() {
    UiLang.code = 'ko';
    UiLang.chosen = false;
  });

  test('목록: 22개, 겹침 없음, 페르시아어 없음·베트남어 있음', () {
    final codes = [for (final l in UiLang.langs) l.$1];
    expect(codes.length, 22);
    expect(codes.toSet().length, 22);
    expect(codes.contains('fa'), isFalse);
    expect(codes, containsAll(['ko', 'en', 'zh-Hant', 'vi', 'nl']));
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

  test('뜻으로 찾기: 한국어 뜻과 화면에 보이는 뜻 모두에서', () {
    expect(UiLang.meaningHas('회사 · 기업', '기업'), isTrue);
    UiLang.code = 'en';
    UiLang.apply('{"s":{"회사 · 기업":"Company · firm"}}');
    expect(UiLang.meaningHas('회사 · 기업', 'company'), isTrue);
    expect(UiLang.meaningHas('회사 · 기업', 'FIRM'), isTrue);
    expect(UiLang.meaningHas('회사 · 기업', 'office'), isFalse);
    UiLang.apply('{"s":{}}');
  });

  test('앞에 기호·그림 글자를 붙인 회화 메모와 제목도 옮겨진다', () {
    UiLang.code = 'en';
    final notes = <String>{}, titles = <String>{};
    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => RegExp(r'/R\d/[a-z]+/[^/]+\.json$').hasMatch(f.path))) {
      final d = json.decode(f.readAsStringSync()) as Map<String, dynamic>;
      titles.add('${d['emoji']} |${d['title']}');
      for (final t in d['turns'] as List) {
        if ('${t['note'] ?? ''}'.isNotEmpty) notes.add('${t['note']}');
      }
    }
    UiLang.apply(json.encode({'s': {for (final n in notes) n: 'T:${n.hashCode}', for (final t in titles) t.split('|')[1]: 'T:${t.split('|')[1].hashCode}'}}));
    final bad = [
      for (final n in notes) for (final p in ['💡 ', '✎ ']) if (tr('$p$n') != '$p${tr(n)}') '$p$n',
      for (final t in titles) if (tr(t.replaceFirst('|', '')) != '${t.split('|')[0]}${tr(t.split('|')[1])}') t,
    ];
    expect(notes.length, greaterThan(500));
    expect(bad, isEmpty);
    UiLang.apply('{"s":{}}');
  });

  test('실제 번역 묶음 21개로: 💡·✎ 를 붙인 회화 메모가 모두 옮겨진다', () {
    final content = Directory('build/i18n_content');
    final notes = <String>{
      for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => RegExp(r'/R\d/[a-z]+/[^/]+\.json$').hasMatch(f.path)))
        for (final t in (json.decode(f.readAsStringSync()) as Map)['turns'] as List)
          if ('${t['note'] ?? ''}'.isNotEmpty) '${t['note']}',
    };
    final bad = <String>[];
    for (final l in UiLang.langs.where((l) => l.$1 != 'ko')) {
      final c = File('${content.path}/${l.$1}.json').readAsStringSync(), s = (json.decode(c) as Map)['s'] as Map;
      final ui = (json.decode(File('assets/data/i18n/${l.$1}.json').readAsStringSync()) as Map)['s'] as Map, hangul = RegExp('[가-힣]');
      UiLang.code = l.$1;
      UiLang.apply(File('assets/data/i18n/${l.$1}.json').readAsStringSync());
      UiLang.apply(c, add: true);
      for (final n in notes) {
        for (final p in ['', '💡 ', '✎ ']) {
          if (tr('$p$n') != '$p${ui[n] ?? s[n] ?? n}' || hangul.hasMatch(tr('$p$n'))) bad.add('${l.$1} $p$n → ${tr('$p$n')}');
        }
      }
    }
    expect(notes.length, greaterThan(1000));
    expect(bad, isEmpty);
    UiLang.apply('{"s":{}}');
  }, skip: Directory('build/i18n_content').existsSync() ? false : 'tools/i18n/pack_content.py 를 먼저 돌릴 것');
}
