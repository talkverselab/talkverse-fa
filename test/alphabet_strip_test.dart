import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/core/theme.dart';
import 'package:persian_universe/screens/alphabet_screen.dart';
import 'package:persian_universe/services/persian_phonetics.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 글자와 발음 — 위쪽 글자 띠에서 고르면 아래 발음 판이 바뀐다. 좁은 화면에서도 넘치지 않음.
void main() {
  testWidgets('띠에서 글자를 고르면 아래가 그 글자로 바뀜', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const AlphabetScreen()));
    await t.pump();
    expect(find.byKey(const ValueKey('letter-0')), findsOneWidget);
    expect(find.textContaining(faLetters[0].ipa), findsWidgets);
    await t.tap(find.byKey(const ValueKey('letter-2')));
    await t.pump();
    expect(find.textContaining(faLetters[2].ipa), findsWidgets);
    await t.pump(const Duration(seconds: 2)); // 자동 재생 타이머
    expect(t.takeException(), isNull);
  });
}
