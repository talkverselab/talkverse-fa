import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/core/theme.dart';
import 'package:persian_universe/screens/l0_course_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// L0 자주 쓰는 문장(사용자 12-02) — 하루 20문장, 2일차부터 누적 복습, 달성률은 그대로·칭찬만.
void main() {
  final raw = File('assets/data/sentences/fa_l0_sentences.json').readAsStringSync();
  final all = L0Data.parse(raw);

  test('원고: 문장마다 본문·독음·뜻, 번호 겹침 없음, 독음에 라틴·페르시아 글자 없음', () {
    expect(all.length, greaterThanOrEqualTo(200));
    expect(all.map((s) => s.id).toSet().length, all.length);
    for (final s in all) {
      expect(s.fa.trim(), isNotEmpty, reason: s.id);
      expect(s.ko.trim(), isNotEmpty, reason: s.id);
      expect(RegExp(r'^[가-힣 .,?!·]+$').hasMatch(s.rd), isTrue, reason: '${s.id} ${s.rd}');
    }
    expect((jsonDecode(raw) as Map)['sets'], hasLength(3));
  });

  test('한 묶음 12문장 · 누적 복습 범위 · 달성률', () {
    expect(L0Data.dayCount(all), (all.length / 12).ceil());
    expect(L0Data.ofDay(all, 1).length, 12);
    expect(L0Data.ofDay(all, L0Data.dayCount(all)).length, all.length - 12 * (L0Data.dayCount(all) - 1));
    expect(L0Data.reviewOf(all, 1), isEmpty);
    expect(L0Data.reviewOf(all, 3).length, 24);
    expect(L0Data.pct(3, 4), 75);
    expect(L0Data.pct(0, 0), 0);
    for (final p in [0, 40, 70, 100]) {
      expect(L0Data.praise(p), isNot(contains('못')));
    }
  });

  test('새 단어·문법 한 장: 묶음에서 처음 나오는 것만, 상황 목록은 문장을 빠짐·겹침 없이', () {
    final w = L0Words.parse(File('assets/data/sentences/fa_l0_words.json').readAsStringSync());
    final (w1, g1) = w.newOf(all, 1);
    expect(w1, isNotEmpty);
    expect(g1, isNotEmpty);
    final (w2, g2) = w.newOf(all, 2);
    final first = {for (final x in [...w1, ...g1]) x.word};
    expect([...w2, ...g2].any((x) => first.contains(x.word)), isFalse);
    for (final x in [...w1, ...g1, ...w2, ...g2]) {
      expect(x.ko.trim(), isNotEmpty, reason: x.word);
    }
    final sits = L0Situation.parse(File('assets/data/sentences/fa_l0_situations.json').readAsStringSync());
    final ids = [for (final s in sits) ...s.ids];
    expect(ids.length, all.length);
    expect(ids.toSet(), all.map((s) => s.id).toSet());
  });

  test('기록 저장·읽기(언어 접두 키)', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final p = await L0Progress.load();
    p.done.add(1);
    p.review[2] = 60;
    p.known.add('s001');
    await p.save();
    final q = await L0Progress.load();
    expect(q.done, {1});
    expect(q.review, {2: 60});
    expect(q.known, {'s001'});
    expect((await SharedPreferences.getInstance()).getKeys().any((k) => k.startsWith('fa_') && k.contains('l0_')), isTrue);
  });

  testWidgets('복습 화면: 뒤집고 체크 → 달성률, 좁은 화면에서도 넘치지 않음', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const L0ReviewScreen(day: 2)));
    for (var i = 0; i < 10 && find.byKey(const ValueKey('l0-card')).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump();
    }
    expect(find.byKey(const ValueKey('l0-card')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('l0-know')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('l0-notyet')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('l0-see-pct')));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    expect(find.text('달성률 50%'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
