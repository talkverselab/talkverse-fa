import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/core/prefs.dart';
import 'package:persian_universe/data/db/app_database.dart';
import 'package:persian_universe/data/db/seed_loader.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 자료 번호가 바뀌어 다시 채워도 학습 기록은 같은 문장에 남아야 한다(사용자 결정 12-26).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('자료를 다시 채워도 문장·말하기·동사 기록이 남고, 없어진 문장의 기록만 빠진다', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final seed = SeedLoader(db);
    await seed.seedIfNeeded();
    final prefs = await Prefs.getInstance();

    final turns = await db.select(db.turns).get();
    final t = turns[20];
    final when = DateTime(2026, 12, 1);
    await db.into(db.userProgress).insert(UserProgressCompanion.insert(
        turnId: Value(t.id), learned: const Value(true), favorite: const Value(true), lastReviewed: Value(when), reviewCount: const Value(5)));
    // 새 자료에는 없는 문장
    final gone = await db.into(db.turns).insert(TurnsCompanion.insert(level: 'L1', episodeId: const Value('ep1'), num: 1, speaker: 'A', es: 'x'));
    await db.into(db.userProgress).insert(UserProgressCompanion.insert(turnId: Value(gone), learned: const Value(true)));
    const verb = 'رفتن';
    await db.into(db.verbs).insert(VerbsCompanion.insert(infinitive: verb, group: 'irregular'));
    await db.into(db.verbProgress).insert(VerbProgressCompanion.insert(infinitive: verb, known: const Value(true)));
    // 옛 앱이 턴 id 로 적어 둔 말하기 기록
    await prefs.remove('speak_keys_v2');
    await prefs.setInt('speak_best_${t.id}', 3);

    await prefs.setInt('db_version', 6);
    await seed.seedIfNeeded();
    expect(prefs.getInt('db_version'), await SeedLoader.bundledVersion());

    final after = await db.select(db.turns).get();
    expect(after.length, turns.length);
    final same = after.singleWhere((r) => r.level == t.level && r.episodeId == t.episodeId && r.num == t.num);
    expect(same.id, isNot(t.id), reason: '턴 id 는 새로 매겨진다');
    final p = (await db.select(db.userProgress).get()).single;
    expect((p.turnId, p.learned, p.favorite, p.reviewCount, p.lastReviewed), (same.id, true, true, 5, when));
    expect(prefs.getInt(SeedLoader.speakKey(same)), 3);
    expect(prefs.containsKey('speak_best_${t.id}'), isFalse);
    expect((await db.select(db.verbProgress).get()).single.known, isTrue);
  });

  test('다시 넣다가 실패하면 옛 문장과 기록이 그대로 남는다', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = await Prefs.getInstance();
    await prefs.remove('db_version');
    final seed = SeedLoader(db);
    await seed.seedIfNeeded();
    final t = (await db.select(db.turns).get())[3];
    await db.into(db.userProgress).insert(UserProgressCompanion.insert(turnId: Value(t.id), learned: const Value(true)));

    await db.customStatement("CREATE TRIGGER stop BEFORE INSERT ON user_progress BEGIN SELECT RAISE(ABORT, 'stop'); END");
    await prefs.setInt('db_version', 6);
    await expectLater(seed.seedIfNeeded(), throwsA(anything));

    expect((await db.select(db.userProgress).get()).single.turnId, t.id);
    expect((await db.select(db.turns).get())[3].id, t.id);
    expect(prefs.getInt('db_version'), 6, reason: '다음에 켤 때 다시 넣는다');
  });
}
