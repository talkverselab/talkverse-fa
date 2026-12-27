import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/core/ui_lang.dart';
import 'package:persian_universe/core/prefs.dart';
import 'package:persian_universe/data/db/seed_loader.dart';
import 'package:persian_universe/embed.dart';
import 'package:persian_universe/screens/ui_lang_select_screen.dart';
import 'package:persian_universe/services/achievements.dart';
import 'package:persian_universe/services/script_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 답이 끝내 오지 않는 서버(끊긴 망).
class _DeadNet extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _DeadClient();
}

class _DeadClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation i) => i.memberName == #getUrl || i.memberName == #openUrl ? Completer<HttpClientRequest>().future : null;
}

/// 켤 때 로고만 오래 보이던 문제(12-25): 서버 확인·그림 목록·자료 넣기를 기다리지 않고 시작 화면부터 그린다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() {
    UiLang.code = 'ko';
    UiLang.chosen = false;
  });

  testWidgets('할 일이 끝나기 전에는 시작 화면, 끝나면 다음 화면', (t) async {
    final st = ValueNotifier<bool?>(null);
    await t.pumpWidget(PersianUniverseApp(startup: st));
    expect(find.byType(StartingScreen), findsOneWidget);
    expect(find.text('فارسی'), findsOneWidget);
    st.value = false;
    await t.pump();
    expect(find.byType(StartingScreen), findsNothing);
    expect(find.byType(UiLangSelectScreen), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('기본 자료를 못 넣었으면 안내 화면 — 「다시 시도」가 또 실패하면 그대로 남는다', (t) async {
    addTearDown(() => startupError.value = null);
    final st = ValueNotifier<bool?>(null);
    startupError.value = 'disk full';
    await t.pumpWidget(PersianUniverseApp(startup: st));
    expect(find.byType(StartingScreen), findsOneWidget); // 다른 일이 끝나기 전에는 시작 화면
    st.value = true; // 그림을 받을 차례여도 안내가 먼저
    await t.pump();
    expect(find.byType(StartupErrorScreen), findsOneWidget);
    expect(find.text('학습 자료를 준비하지 못했어요'), findsOneWidget);
    await t.tap(find.text('다시 시도')); // 이 시험에서는 DB 가 아직 없어 또 실패한다
    await t.pump();
    await t.pump();
    expect(find.byType(StartupErrorScreen), findsOneWidget);
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNotNull);
    expect(t.takeException(), isNull);
  });

  test('서버 원고는 3초까지만 기다린다', () => expect(ScriptSync.startupWait, const Duration(seconds: 3)));

  // 통합 앱이 부르는 그대로(embedInit() → embedApp()) — 서버가 답하지 않아도 바로 돌아오고, 시간이 지나면 앱이 열린다.
  testWidgets('통합 앱: 서버가 답하지 않아도 시작 화면이 바로 뜨고 앱이 열린다', (t) async {
    final dir = Directory.systemTemp.createTempSync('fa_startup');
    addTearDown(() => dir.deleteSync(recursive: true));
    SharedPreferences.setMockInitialValues({});
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    final old = HttpOverrides.current;
    HttpOverrides.global = _DeadNet();
    addTearDown(() => HttpOverrides.global = old);
    await t.runAsync(() async {
      final w = Stopwatch()..start();
      await embedInit();
      expect(w.elapsed, lessThan(const Duration(seconds: 5))); // 보통 0.1초 — 서버를 기다리던 때는 8초(3 + 5)
    });
    expect(embedded, isTrue);
    await t.pumpWidget(embedApp(onSwitchLanguage: () {}));
    expect(find.byType(StartingScreen), findsOneWidget);
    for (var i = 0; i < 80 && find.byType(StartingScreen).evaluate().isNotEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump();
    }
    expect(find.byType(StartingScreen), findsNothing);
    expect(find.byType(UiLangSelectScreen), findsOneWidget);
    expect(startupError.value, isNull);

    // 달성률: 실제로 들어간 자료에서 갈래마다 전체 수를 센다(빈 갈래는 없음)
    final s = (await t.runAsync(() => Achieve.snapshot()))!;
    final total = {for (final a in s.areas) a.key: a.total};
    expect(total.keys, containsAll(['glyph', 'l0', 'sense', 'dlg_R1', 'dlg_R2', 'dlg_R3', 'turns', 'speak', 'cliff', 'words']));
    expect(total['turns'], greaterThan(100));
    expect(total['speak'], total['turns']);
    expect(total['words'], 40);

    // 안내 화면에서 다시 시도해 성공하면 다음 화면으로
    startupError.value = 'disk full';
    await t.pump();
    expect(find.byType(StartupErrorScreen), findsOneWidget);
    await t.tap(find.byType(FilledButton));
    for (var i = 0; i < 50 && startupError.value != null; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump();
    }
    await t.pump();
    expect(find.byType(UiLangSelectScreen), findsOneWidget);

    // 자료 넣기가 실패해도 앞서 넣은 자료가 있으면 막지 않는다
    await t.runAsync(() async {
      await (await Prefs.getInstance()).setInt('db_version', 1); // 다시 넣게 하고
      await appDb.customStatement("CREATE TRIGGER no_words BEFORE INSERT ON words BEGIN SELECT RAISE(ABORT, 'full'); END"); // 넣기를 막는다
    });
    startupError.value = 'disk full';
    await t.pump();
    await t.tap(find.byType(FilledButton));
    for (var i = 0; i < 50 && startupError.value != null; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump();
    }
    expect(startupError.value, isNull);
    expect(await t.runAsync(() => SeedLoader(appDb).wordCount()), greaterThan(1000));
    expect((await t.runAsync(() => Prefs.getInstance()))!.getInt('db_version'), 1, reason: '다음 실행 때 다시 넣는다');
  });
}
