import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/data/db/app_database.dart';
import 'package:persian_universe/data/db/seed_loader.dart';
import 'package:persian_universe/embed.dart';
import 'package:persian_universe/screens/dialogue_screen.dart';
import 'package:persian_universe/screens/episode_screen.dart';
import 'package:persian_universe/screens/keyboard_screen.dart';
import 'package:persian_universe/services/access.dart';
import 'package:persian_universe/services/chunk_index_service.dart';
import 'package:persian_universe/services/curriculum_service.dart';
import 'package:persian_universe/services/dialogue_audio.dart';
import 'package:persian_universe/services/dialogue_service.dart';
import 'package:persian_universe/services/learner_prefs.dart';
import 'package:persian_universe/services/tts_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 잠긴 회화의 문장이 청크 검색·자판 연습으로 새지 않는지, 문장 듣기가 녹음을 먼저 쓰는지(12-29).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <String>[];

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final c in ['flutter_tts', 'xyz.luan/audioplayers', 'xyz.luan/audioplayers.global']) {
      m.setMockMethodCallHandler(MethodChannel(c), (call) async {
        calls.add('$c ${call.method}');
        return c == 'flutter_tts' ? 1 : null;
      });
    }
    m.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global/events'), (_) async => null);
    m.allMessagesHandler = (ch, h, msg) async => ch.startsWith('xyz.luan/audioplayers/events/') ? const StandardMethodCodec().encodeSuccessEnvelope(null) : h?.call(msg);
    appDb = AppDatabase.forTesting(NativeDatabase.memory());
    await SeedLoader(appDb).seedIfNeeded();
    await ChunkIndexService.instance.ensureLoaded();
  });
  tearDown(() => Access.premiumOverride = null);
  tearDownAll(() => appDb.close());

  test('문장 카드·문장 말하기가 읽는 옛 묶음은 모두 무료 편', () {
    Access.premiumOverride = false;
    for (final m in EpisodeCatalog.instance.all) {
      final d = DialogueService.instance.byId(m.id);
      expect(d == null || Access.canDialogue(d), isTrue, reason: m.id);
    }
  });

  test('청크 검색 — 잠긴 편의 문장은 이용권이 있을 때만', () {
    final s = ChunkIndexService.instance;
    final d = DialogueService.instance.all.firstWhere((d) => !Access.dialogueFree(d));
    final ko = LearnerPrefs.fill(d.turns.first.ko, ko: true);
    bool has() => s.search(ko).any((h) => h.sentences.any((x) => x.episodeId == d.id));
    Access.premiumOverride = true;
    expect(has(), isTrue);
    final all = s.openCount;
    Access.premiumOverride = false;
    expect(has(), isFalse);
    expect(s.openCount, lessThan(all));
    for (final w in s.topWords(24)) {
      final hits = s.search(w);
      expect(hits, isNotEmpty, reason: '추천 낱말을 눌렀는데 빈 화면 $w');
      for (final x in hits.expand((h) => h.sentences)) {
        final e = x.episodeId == null ? null : DialogueService.instance.byId(x.episodeId!);
        expect(e == null || Access.canDialogue(e), isTrue);
      }
    }
  });

  testWidgets('자판 연습 문장 — 이용권이 없으면 열린 편만', (t) async {
    Future<int> count() async {
      await t.runAsync(() async {
        await t.pumpWidget(MaterialApp(home: KeyboardScreen(key: UniqueKey(), items: KeyboardItems.sentences)));
        await Future<void>.delayed(const Duration(milliseconds: 800));
      });
      await t.pump();
      return t.widgetList<RichText>(find.byType(RichText)).map((x) => RegExp(r'\d+ ?/ ?(\d+)').firstMatch(x.text.toPlainText())).nonNulls.map((m) => int.parse(m[1]!)).first;
    }

    Set<String> lines(bool Function(Dialogue) f) => {for (final d in DialogueService.instance.all.where(f)) for (final x in d.turns) LearnerPrefs.fill(x.tl).trim()}..remove('');
    Access.premiumOverride = false;
    expect(await count(), lines(Access.dialogueFree).length);
    Access.premiumOverride = true;
    expect(await count(), lines((_) => true).length);
  });

  testWidgets('듣기 — 녹음이 있으면 녹음을 먼저, 없거나 글이 다르면 기기 음성', (t) async {
    final d = DialogueService.instance.all.firstWhere((d) => !d.turns.first.tl.contains('{'));
    final x = d.turns.first;
    DialogueAudio.instance.apply(json.encode({'items': [for (final v in ['m', 'f']) {'episode': d.id, 'turn': x.num, 'voice': v, 'key': 'a.mp4', 'ms': 1, 'text': x.tl}]}));
    Future<List<String>> run(String text) async {
      calls.clear();
      await t.runAsync(() async {
        speakSaved(d.id, x.num, text, gender: 'male').ignore();
        await Future<void>.delayed(const Duration(milliseconds: 600));
      });
      return [...calls];
    }

    final rec = await run(x.tl);
    expect(rec.any((c) => c.startsWith('xyz.luan/audioplayers ')), isTrue, reason: '$rec');
    expect(rec, isNot(contains('flutter_tts speak')));
    expect(await run('یک جمله دیگر'), contains('flutter_tts speak'));
    await t.runAsync(() => TtsService.instance.stop().timeout(const Duration(seconds: 1), onTimeout: () {}));
  });

  test('회화 첫 화면 카드 — 마지막으로 연 편이 잠겼으면 열린 첫 편', () {
    final all = DialogueService.instance.all;
    final shut = all.firstWhere((d) => !Access.dialogueFree(d)), free = all.lastWhere(Access.dialogueFree);
    Access.premiumOverride = false;
    expect(Access.cardDialogue(all, free.id), free);
    expect(Access.dialogueFree(Access.cardDialogue(all, shut.id)!), isTrue);
    expect(Access.dialogueFree(Access.cardDialogue(all, null)!), isTrue);
    Access.premiumOverride = true;
    expect(Access.cardDialogue(all, shut.id), shut);
  });

  testWidgets('잠긴 편은 눌러 봐도 「마지막으로 연 편」으로 남지 않는다', (t) async {
    final shut = DialogueService.instance.all.firstWhere((d) => !Access.dialogueFree(d));
    Access.premiumOverride = false;
    await t.pumpWidget(MaterialApp(home: DialogueScreen(dialogue: shut)));
    await t.pump();
    expect(DialogueService.instance.lastOpenedId, isNot(shut.id));
  });

  test('청크 검색 — 잠긴 문법 스텝의 예문은 빠진다', () {
    final cfg = CurriculumService.instance.cfg;
    addTearDown(() => CurriculumService.instance.cfg = cfg);
    int grammar() => {for (final h in ChunkIndexService.instance.search('من')) for (final x in h.sentences) if (x.step != null) x.tl}.length;
    Access.premiumOverride = false;
    expect(grammar(), greaterThan(0));
    CurriculumService.instance.cfg = {'freeSteps': 0};
    expect(grammar(), 0);
    Access.premiumOverride = true;
    expect(grammar(), greaterThan(0));
  });
}
