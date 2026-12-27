import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/cliff.dart';
import '../core/embed_env.dart';
import '../core/prefs.dart';
import '../data/db/seed_loader.dart';
import '../embed.dart' show appDb;
import '../screens/l0_course_screen.dart';
import '../screens/sense_course_screen.dart';
import 'achievement_service.dart';
import 'dialogue_service.dart';
import 'memorized_store.dart';
import 'persian_script.dart' show totalGlyphForms;

/// 한 갈래의 달성률 — 한 것 / 전체. [unit] 이 비면 단위 없이 수만 보인다.
class AchArea {
  final String key, emoji, title, unit;
  final int done, total;
  const AchArea(this.key, this.emoji, this.title, this.done, this.total, this.unit);
  double get rate => total <= 0 ? 0 : (done / total).clamp(0, 1).toDouble();
  int get pct => (rate * 100).round();
  bool get complete => total > 0 && done >= total;
}

class AchBadge {
  final String id, emoji, title, how;
  final bool earned;
  const AchBadge(this.id, this.emoji, this.title, this.how, this.earned);
}

class AchSnapshot {
  final List<AchArea> areas;
  final List<AchBadge> badges;
  final int streak, studyDays;
  const AchSnapshot(this.areas, this.badges, this.streak, this.studyDays);
  int get earned => badges.where((b) => b.earned).length;

  /// 전체 달성률 — 갈래마다 같은 무게.
  int get overall => areas.isEmpty ? 0 : (areas.fold<double>(0, (s, a) => s + a.rate) / areas.length * 100).round();
}

/// 달성률 계산에 들어가는 기록 — 저장소에서 읽어 온 값만 담는다(계산은 [Achieve.build], 시험하기 쉽게 나눔 — 아랍어앱과 같은 틀).
class AchInput {
  final int glyphDone, glyphTotal; // 글자 시트에서 본 글자 모양
  final int l0Done, l0Days, l0Known; // 마친 묶음 · 말할 수 있는 문장
  final int senseDone, senseTotal; // 언어감각 마친 회
  final Map<String, (int, int)> dialogues; // 단계 키 → (끝까지 들은 편, 전체 편)
  final int turnsLearned, turnsTotal; // 문장 카드 「알아요」
  final int speakDone, speakAll; // 문장 말하기 통과 — 지금 있는 문장 · 없어진 문장까지(배지)
  final List<(String, int)> cliffWords; // 절벽 단어 (낱말, 순위)
  final Set<String> cardWords; // 단어 카드 묶음의 낱말
  final Set<String> memorized; // 그 가운데 외웠다고 표시한 낱말(둘 다)
  final Set<String> days; // 공부한 날(yyyy-mm-dd)
  const AchInput({
    this.glyphDone = 0,
    this.glyphTotal = 0,
    this.l0Done = 0,
    this.l0Days = 0,
    this.l0Known = 0,
    this.senseDone = 0,
    this.senseTotal = 0,
    this.dialogues = const {},
    this.turnsLearned = 0,
    this.turnsTotal = 0,
    this.speakDone = 0,
    this.speakAll = 0,
    this.cliffWords = const [],
    this.cardWords = const {},
    this.memorized = const {},
    this.days = const {},
  });
}

/// 달성률과 배지(베트남어앱 `achievements.dart` 를 옮김, 2026-12-03 · 글자 모양·문장·단어 카드 갈래는 아랍어앱에서, 12-27). 기록은 저마다의 저장소를 그대로 읽는다:
/// L0 문장([L0Progress]) · 언어감각([SenseCourse.done]) · 회화 완주·글자 모양([AchievementService]) · 외운 낱말([MemorizedStore]) ·
/// 문장 카드(DB userProgress) · 문장 말하기([SeedLoader.speakKey]). 공부한 날은 여기 [touch] 로 적는다(연속 일수).
class Achieve {
  Achieve._();

  /// 기록이 바뀔 때마다 오른다 — 화면이 이걸 듣고 다시 그린다.
  static final ValueNotifier<int> tick = ValueNotifier<int>(0);
  static const _kDays = 'ach_days';

  static String _day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// 오늘 공부했음을 적는다 — 어떤 연습이든 한 번 하면 부른다.
  static Future<void> touch({DateTime? now}) async {
    try {
      final p = await Prefs.getInstance();
      final s = {...?p.getStringList(_kDays)};
      if (s.add(_day(now ?? DateTime.now()))) await p.setStringList(_kDays, s.toList());
    } catch (_) {}
    tick.value++;
  }

  /// 공부한 날 = 여기 적은 날 + 이 기록이 생기기 전부터 성과 기록에 남은 날(편 완주·그림 카드·글자 모양).
  static Future<Set<String>> _days() async {
    await _safe<void>(AchievementService.instance.load, null);
    return {...?(await Prefs.getInstance()).getStringList(_kDays), ...AchievementService.instance.activeDays};
  }

  /// 지금 연속 학습 날 수(홈 칩, 외부 리뷰 12-13 「늘 1」 고침).
  static Future<int> currentStreak() async {
    try {
      return streakOf(await _days(), DateTime.now());
    } catch (_) {
      return 0;
    }
  }

  /// 오늘(또는 어제)까지 이어진 날 수. 달력 날짜로 하루씩 거슬러 간다(24시간을 빼면 서머타임 날에 어긋난다).
  static int streakOf(Set<String> days, DateTime now) {
    var d = DateTime(now.year, now.month, now.day);
    if (!days.contains(_day(d))) d = DateTime(d.year, d.month, d.day - 1);
    var n = 0;
    while (days.contains(_day(d))) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  static Future<T> _safe<T>(Future<T> Function() f, T fallback) async {
    try {
      return await f();
    } catch (_) {
      return fallback;
    }
  }

  /// 학습 범위(L0~L3) 낱말 — 「제외」 표시는 뺀다.
  static Future<List<(String, int)>> _cliffWords() async {
    final rows = const CsvToListConverter(eol: '\n').convert(await rootBundle.loadString(assetPath('assets/data/freq/lang_es_top.csv')));
    return [
      for (final r in rows.skip(1))
        if (r.length > 4 && (int.tryParse('${r[0]}') ?? 99999) <= kCliffs.last && '${r[2]}' != 'x') ('${r[1]}', int.parse('${r[0]}')),
    ];
  }

  /// 단어 카드 묶음(travel_words.json)의 낱말.
  static Set<String> cardWordsOf(String raw) => {
        for (final t in (json.decode(raw) as Map)['themes'] as List? ?? const [])
          for (final s in (t as Map)['sections'] as List? ?? const [])
            for (final w in (s as Map)['words'] as List? ?? const [])
              if ('${(w as Map)['tx'] ?? ''}'.isNotEmpty) '${w['tx']}',
      };

  /// 저장소들을 읽어 [AchInput] 으로 모은다. 못 읽는 곳은 0 으로 두고 넘어간다.
  static Future<AchInput> gather() async {
    final p = await Prefs.getInstance();
    final svc = AchievementService.instance;
    final days = await _days();

    // L0 — 마친 묶음, 말할 수 있는 문장
    final l0 = await _safe(() => L0Data.load(), const <L0Item>[]);
    final l0Days = l0.isEmpty ? 0 : L0Data.dayCount(l0);
    final lp = await _safe(() => L0Progress.load(), L0Progress({}, {}, {}));

    // 언어감각 — 마친 회(참고 회는 빼고)
    final senseIds = await _safe(() async => {for (final x in SenseCourse.flat(await SenseCourse.load())) if (x.$2['kind'] != 'ref') '${x.$2['id']}'}, const <String>{});
    final senseDone = (await _safe(() => SenseCourse.done(), <String>{})).intersection(senseIds).length;

    // 회화 — 끝까지 들은 편(단계별)
    await _safe<void>(() => DialogueService.instance.ensureLoaded(), null);
    final dialogues = <String, (int, int)>{};
    for (final d in DialogueService.instance.all) {
      if (!RegExp(r'^R\d$').hasMatch(d.region)) continue;
      final (done, total) = dialogues[d.region] ?? (0, 0);
      dialogues[d.region] = (done + (svc.isDone(d.id) ? 1 : 0), total + 1);
    }

    // 문장 연습 묶음(턴 DB) — 문장 카드에서 안다고 한 문장, 문장 말하기에서 통과한 문장
    final turns = await _safe(() => appDb.select(appDb.turns).get(), const []);
    final ids = {for (final t in turns) t.id};
    final learned = await _safe(() async => (await appDb.select(appDb.userProgress).get()).where((x) => x.learned && ids.contains(x.turnId)).length, 0);
    final spoken = {for (final k in p.getKeys()) if (k.startsWith('speak_best_') && (p.getInt(k) ?? 0) >= 1) k};

    // 낱말 — 외웠다고 표시한 낱말(절벽 단어 L0~L3 · 단어 카드)
    final cliff = await _safe(_cliffWords, const <(String, int)>[]);
    final cards = await _safe(() async => cardWordsOf(await rootBundle.loadString(assetPath('assets/data/vocab/travel_words.json'))), const <String>{});
    await _safe<void>(() => MemorizedStore.load(), null);

    return AchInput(
      glyphDone: svc.glyphCount,
      glyphTotal: totalGlyphForms,
      l0Done: lp.done.length,
      l0Days: l0Days,
      l0Known: lp.known.length,
      senseDone: senseDone,
      senseTotal: senseIds.length,
      dialogues: dialogues,
      turnsLearned: learned,
      turnsTotal: turns.length,
      speakDone: turns.where((t) => spoken.contains(SeedLoader.speakKey(t))).length,
      speakAll: spoken.length,
      cliffWords: cliff,
      cardWords: cards,
      memorized: {for (final w in {...cliff.map((w) => w.$1), ...cards}) if (MemorizedStore.contains(w)) w},
      days: days,
    );
  }

  /// 기록 → 갈래별 달성률 · 배지 · 연속 일수. 전체가 0 인 갈래(자료를 못 읽음)는 뺀다.
  static AchSnapshot build(AchInput i, DateTime now) {
    final streak = streakOf(i.days, now);
    const lvName = {'R1': '회화 L1', 'R2': '회화 L2', 'R3': '회화 L3'};
    final dlgDone = i.dialogues.values.fold<int>(0, (s, d) => s + d.$1);
    final dlgAll = i.dialogues.values.fold<int>(0, (s, d) => s + d.$2);
    final known = [for (final w in i.cliffWords) if (i.memorized.contains(w.$1)) w.$2];
    int upTo(int rank) => known.where((r) => r <= rank).length;
    int cnt(int rank) => i.cliffWords.where((w) => w.$2 <= rank).length;

    AchArea area(String key, String emoji, String title, int done, int total, String unit) => AchArea(key, emoji, title, done.clamp(0, total), total, unit);
    final areas = [
      area('glyph', '🔤', '글자 모양', i.glyphDone, i.glyphTotal, ''),
      area('l0', '🗣️', 'L0 자주 쓰는 문장', i.l0Done, i.l0Days, '날수@일'),
      area('sense', '🧠', '언어감각 익히기', i.senseDone, i.senseTotal, '횟수@회'),
      for (final e in lvName.entries)
        if (i.dialogues[e.key] case (final done, final total)) area('dlg_${e.key}', '💬', e.value, done, total, '편수@편'),
      area('turns', '📖', '문장 카드', i.turnsLearned, i.turnsTotal, ''),
      area('speak', '🎙️', '문장 말하기', i.speakDone, i.turnsTotal, ''),
      area('cliff', '⛰️', '절벽 단어(L0~L3)', known.length, i.cliffWords.length, '낱말'),
      area('words', '🃏', '단어 카드', i.cardWords.intersection(i.memorized).length, i.cardWords.length, '낱말'),
    ].where((a) => a.total > 0).toList();
    bool has(String k) => areas.any((a) => a.key == k && a.complete);
    final badges = [
      AchBadge('glyph1', '🔡', '첫 글자 모양', '낱말을 눌러 글자 모양 하나 보기', i.glyphDone >= 1),
      AchBadge('glyph', '🔤', '글자 박사', '글자 모양을 모두 보기', has('glyph')),
      AchBadge('l0d1', '🌱', 'L0 첫날', 'L0 첫날 문장 마치기', i.l0Done >= 1),
      AchBadge('l0half', '🌿', 'L0 절반', 'L0 를 절반 마치기', i.l0Days > 0 && i.l0Done * 2 >= i.l0Days),
      AchBadge('l0', '🌳', 'L0 완주', 'L0 문장을 끝까지 마치기', has('l0')),
      AchBadge('l0k100', '💯', '문장 100개', '말할 수 있는 L0 문장 100개', i.l0Known >= 100),
      AchBadge('sense1', '🧠', '감각의 시작', '언어감각 한 회 마치기', i.senseDone >= 1),
      AchBadge('sense', '🎓', '언어감각 완주', '언어감각을 모두 마치기', has('sense')),
      AchBadge('dlg1', '💬', '첫 회화', '회화 한 편 끝까지 듣기', dlgDone >= 1),
      AchBadge('dlg10', '🗨️', '회화 10편', '회화 10편 끝까지 듣기', dlgDone >= 10),
      AchBadge('dlg30', '📚', '회화 30편', '회화 30편 끝까지 듣기', dlgDone >= 30),
      AchBadge('dlgL1', '🥉', 'L1 정복', '회화 L1을 모두 듣기', has('dlg_R1')),
      AchBadge('dlgAll', '🏆', '회화 정복', '회화를 모두 듣기', dlgAll > 0 && dlgDone >= dlgAll),
      AchBadge('speak1', '🎉', '첫 말하기', '문장 말하기에서 한 문장 통과', i.speakAll >= 1),
      AchBadge('speak10', '🏅', '말하기 10문장', '문장 말하기 10문장 통과', i.speakAll >= 10),
      AchBadge('speak30', '🎖️', '말하기 30문장', '문장 말하기 30문장 통과', i.speakAll >= 30),
      AchBadge('wordL0', '⛰️', 'L0 낱말', 'L0 낱말을 모두 외움으로 표시', cnt(kCliffs[0]) > 0 && upTo(kCliffs[0]) >= cnt(kCliffs[0])),
      AchBadge('word100', '🏔️', '낱말 100개', '절벽 단어 100개 외움으로 표시', known.length >= 100),
      AchBadge('streak3', '✨', '3일 연속', '3일 이어서 공부하기', streak >= 3),
      AchBadge('streak7', '🔥', '7일 연속', '7일 이어서 공부하기', streak >= 7),
      AchBadge('streak30', '🌟', '30일 연속', '30일 이어서 공부하기', streak >= 30),
      AchBadge('all', '👑', '페르시아어 유니버스', '모든 갈래를 100% 채우기', areas.isNotEmpty && areas.every((a) => a.complete)),
    ];
    return AchSnapshot(areas, badges, streak, i.days.length);
  }

  static Future<AchSnapshot> snapshot({DateTime? now}) async => build(await gather(), now ?? DateTime.now());

  /// 달성률을 다시 읽게 하는 신호들 — 여기 기록 · 성과 기록 · 회화 원고 갱신 · 외운 낱말.
  static final Listenable signals =
      Listenable.merge([tick, AchievementService.instance.changes, DialogueService.instance.revision, MemorizedStore.version]);

  static (String, Future<AchSnapshot>)? _cache;

  /// 같은 기록에서는 한 번만 계산한다(홈의 요약 띠와 달성률 탭이 같은 것을 읽는다).
  static Future<AchSnapshot> cached() {
    final k = '${tick.value}:${AchievementService.instance.changes.value}:${DialogueService.instance.revision.value}:${MemorizedStore.version.value}:${_day(DateTime.now())}';
    if (_cache case (final key, final f) when key == k) return f;
    final f = snapshot();
    _cache = (k, f);
    return f;
  }
}
