import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../core/embed_env.dart';
import '../../core/prefs.dart';
import 'app_database.dart';

class SeedLoader {
  /// 번들 `assets/data/version.json` 의 `db`(업데이트 번호)와 저장된 번호가 다르면 DB 를 다시 채운다(사용자 지시 2026-11-04, 일본어앱과 같음).
  /// 데이터를 바꿀 때 version.json 번호만 올린다. 옛 키 `db_seeded_v2`(독음 + 회화 초안)가 있으면 1번으로 본다 — 이미 깔린 앱의 학습 기록을 지우지 않게.
  static const _kDbVersion = 'db_version';
  static const _kLegacySeeded = 'db_seeded_v2';

  final AppDatabase db;
  SeedLoader(this.db);

  Future<void> seedIfNeeded() async {
    final prefs = await Prefs.getInstance();
    await _moveSpeakKeys(prefs); // 턴을 다시 넣기 전에(옛 턴 id 를 아직 찾을 수 있을 때)
    final bundled = await bundledVersion();
    final stored = prefs.getInt(_kDbVersion) ?? (prefs.getBool(_kLegacySeeded) == true ? 1 : 0);
    if (stored == bundled) {
      if (prefs.getInt(_kDbVersion) == null) await prefs.setInt(_kDbVersion, stored);
      return;
    }

    await _seedWords();
    await _seedVerbs();
    await _seedTurns(); // 학습 기록은 새 턴 id 에 되붙는다(12-26) — 번호가 바뀌면 늘 다시 채운다

    await prefs.setInt(_kDbVersion, bundled);
  }

  static Future<int> bundledVersion() async {
    try {
      final j = json.decode(await rootBundle.loadString(assetPath('assets/data/version.json'))) as Map<String, dynamic>;
      return (j['db'] as num).toInt();
    } catch (_) {
      return 1;
    }
  }

  static String? _s(dynamic v) {
    final t = '$v'.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _seedWords() async {
    final String raw;
    try {
      raw = await rootBundle.loadString(assetPath('assets/data/freq/lang_es_top.csv'));
    } catch (_) {
      return;
    }
    final rows = const CsvToListConverter(eol: '\n').convert(raw);
    final batch = <Insertable<WordRow>>[];
    // header: rank,word,pos,gender,ko,freq,cum_pct,region,cefr
    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.length < 9) continue;
      batch.add(WordsCompanion.insert(
        rank: Value(int.tryParse('${row[0]}') ?? 0),
        word: '${row[1]}',
        pos: Value(_s(row[2])),
        gender: Value(_s(row[3])),
        meaningKo: Value(_s(row[4])),
        freq: Value(double.tryParse('${row[5]}')),
        cumPct: Value(double.tryParse('${row[6]}')),
        region: Value(_s(row[7])),
        cefr: Value(_s(row[8])),
      ));
    }
    await db.transaction(() async {
      await db.delete(db.words).go(); // 순위표를 바꾸면 옛 순위 행이 남지 않게(학습 기록은 이 표를 가리키지 않음 — 외운 낱말은 글자로 적는다)
      await db.batch((b) => b.insertAllOnConflictUpdate(db.words, batch));
    });
  }

  Future<void> _seedVerbs() async {
    final Map<String, dynamic> data;
    try {
      final raw = await rootBundle.loadString(assetPath('assets/data/grammar/verbs_core.json'));
      data = json.decode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final verbs = (data['verbs'] as List?) ?? [];
    final batch = <Insertable<VerbRow>>[];
    for (final v in verbs.whereType<Map>()) {
      batch.add(VerbsCompanion.insert(
        infinitive: v['inf'] as String,
        group: v['group'] as String,
        meaningKo: Value(v['ko'] as String?),
        rank: Value(v['rank'] as int?),
        presentJson: Value(v['present'] != null ? json.encode(v['present']) : null),
        preteriteJson: Value(v['preterite'] != null ? json.encode(v['preterite']) : null),
      ));
    }
    await db.batch((b) => b.insertAllOnConflictUpdate(db.verbs, batch));
  }

  /// L1~L3 전체 턴 시딩. 'episodes' 또는 'dialogues' 키 사용.
  Future<void> _seedTurns() async {
    final batch = <Insertable<TurnRow>>[];
    for (final level in ['L1', 'L2', 'L3']) {
      final Map<String, dynamic> data;
      try {
        final raw = await rootBundle.loadString(assetPath('assets/data/dialogues/$level.json'));
        data = json.decode(raw) as Map<String, dynamic>;
      } catch (_) {
        continue;
      }
      final variety = (data['variety'] as String?) ?? 'es_ES';
      final units = (data['episodes'] as List?) ?? (data['dialogues'] as List?) ?? [];
      for (final ep in units) {
        final epMap = ep as Map<String, dynamic>;
        final epId = epMap['id'] as String?;
        final turns = (epMap['turns'] as List?) ?? [];
        for (final t in turns) {
          final m = t as Map<String, dynamic>;
          batch.add(TurnsCompanion.insert(
            level: level,
            variety: Value(variety),
            episodeId: Value(epId),
            num: m['num'] as int,
            speaker: m['speaker'] as String,
            es: m['es'] as String,
            rd: Value(m['rd'] as String?),
            ko: Value(m['ko'] as String?),
            note: Value(m['note'] as String?),
            tagsJson: Value(m['tags'] != null ? json.encode(m['tags']) : null),
          ));
        }
      }
    }
    if (batch.isNotEmpty) {
      // 턴 id 가 새로 매겨지므로 학습 기록을 (단계·편·턴 번호)로 기억했다가 새 id 에 되붙인다. 없어진 턴의 기록만 버린다.
      // 한 트랜잭션 — 중간에 앱이 꺼져도 옛 턴과 기록이 그대로 남는다(사용자 결정 12-26).
      await db.transaction(() async {
        final saved = await _snapshotProgress();
        await db.delete(db.userProgress).go();
        await db.delete(db.turns).go();
        await db.batch((b) => b.insertAll(db.turns, batch));
        await _restoreProgress(saved);
      });
    }
  }

  static String _turnKey(TurnRow t) => '${t.level}/${t.episodeId}/${t.num}';

  /// 말하기 통과 기록의 키 — 턴 id 는 자료를 다시 넣으면 바뀌므로 (단계·편·턴 번호)로 적는다.
  static String speakKey(TurnRow t) => 'speak_best_${_turnKey(t)}';

  /// 옛 키 `speak_best_<턴 id>` 를 [speakKey] 로 한 번 옮긴다. 이미 없어진 턴의 것은 그대로 둔다(통과한 문장 수에는 계속 들어감).
  Future<void> _moveSpeakKeys(Prefs prefs) async {
    const moved = 'speak_keys_v2';
    if (prefs.getBool(moved) == true) return;
    final old = {
      for (final k in prefs.getKeys())
        if (k.startsWith('speak_best_') && int.tryParse(k.substring('speak_best_'.length)) != null) int.parse(k.substring('speak_best_'.length)): k,
    };
    if (old.isNotEmpty) {
      for (final t in await db.select(db.turns).get()) {
        final k = old[t.id];
        if (k == null) continue;
        final best = prefs.getInt(k) ?? 0;
        if (best > (prefs.getInt(speakKey(t)) ?? 0)) await prefs.setInt(speakKey(t), best);
        await prefs.remove(k);
      }
    }
    await prefs.setBool(moved, true);
  }

  Future<Map<String, UserProgressRow>> _snapshotProgress() async {
    final byId = {for (final t in await db.select(db.turns).get()) t.id: t};
    return {
      for (final p in await db.select(db.userProgress).get())
        if (byId[p.turnId] case final t?) _turnKey(t): p,
    };
  }

  Future<void> _restoreProgress(Map<String, UserProgressRow> saved) async {
    if (saved.isEmpty) return;
    final rows = [
      for (final t in await db.select(db.turns).get())
        if (saved[_turnKey(t)] case final p?) p.copyWith(turnId: t.id),
    ];
    await db.batch((b) => b.insertAll(db.userProgress, rows));
  }

  Future<int> turnCount() => db.turns.count().getSingle();
  Future<int> verbCount() => db.verbs.count().getSingle();
  Future<int> wordCount() => db.words.count().getSingle();
}
