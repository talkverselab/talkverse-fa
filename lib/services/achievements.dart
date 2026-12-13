import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/cliff.dart';
import '../core/embed_env.dart';
import '../core/prefs.dart';
import '../screens/l0_course_screen.dart';
import '../screens/sense_course_screen.dart';
import 'achievement_service.dart';
import 'dialogue_service.dart';
import 'memorized_store.dart';

/// 한 갈래의 달성률 — 한 것 / 전체.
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

/// 달성률과 배지 20개(베트남어앱 `achievements.dart` 를 옮김, 2026-12-03). 기록은 저마다의 저장소를 그대로 읽는다:
/// L0 문장([L0Progress]) · 언어감각([SenseCourse.done]) · 회화 완주([AchievementService]) · 외운 낱말([MemorizedStore]) · 문장 말하기(`speak_best_<턴>`).
/// 공부한 날은 여기 [touch] 로 적는다(연속 일수).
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

  /// 지금 연속 학습 날 수(홈 칩, 외부 리뷰 12-13 「늘 1」 고침).
  static Future<int> currentStreak() async {
    try {
      final p = await Prefs.getInstance();
      return streakOf({...?p.getStringList(_kDays)}, DateTime.now());
    } catch (_) {
      return 0;
    }
  }

  /// 오늘(또는 어제)까지 이어진 날 수.
  static int streakOf(Set<String> days, DateTime now) {
    var d = DateTime(now.year, now.month, now.day);
    if (!days.contains(_day(d))) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(_day(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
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

  static Future<AchSnapshot> snapshot({DateTime? now}) async {
    final p = await Prefs.getInstance();

    // L0 — 마친 날, 말할 수 있는 문장
    final l0 = await _safe(() => L0Data.load(), const <L0Item>[]);
    final l0Days = l0.isEmpty ? 12 : L0Data.dayCount(l0);
    final lp = await _safe(() => L0Progress.load(), L0Progress({}, {}, {}));
    final l0Done = lp.done.length.clamp(0, l0Days);

    // 언어감각 — 마친 회(참고 회는 빼고)
    final senseIds = await _safe(() async => [for (final x in SenseCourse.flat(await SenseCourse.load())) if (x.$2['kind'] != 'ref') '${x.$2['id']}'], const <String>[]);
    final senseDone = (await _safe(() => SenseCourse.done(), <String>{})).intersection(senseIds.toSet()).length;

    // 회화 — 끝까지 들은 편(단계별)
    await _safe(() => DialogueService.instance.ensureLoaded(), null);
    await _safe(() => AchievementService.instance.load(), null);
    final byLv = <String, List<bool>>{};
    for (final d in DialogueService.instance.all) {
      if (!RegExp(r'^R\d$').hasMatch(d.region)) continue;
      byLv.putIfAbsent(d.region, () => []).add(AchievementService.instance.isDone(d.id));
    }
    int dn(String lv) => byLv[lv]?.where((x) => x).length ?? 0;
    int tt(String lv) => byLv[lv]?.length ?? 0;
    final dlgDone = byLv.values.fold<int>(0, (s, l) => s + l.where((x) => x).length);
    final dlgAll = byLv.values.fold<int>(0, (s, l) => s + l.length);

    // 절벽 단어 — 외웠다고 표시한 낱말(L0~L3)
    final words = await _safe(_cliffWords, const <(String, int)>[]);
    await _safe(() => MemorizedStore.load(), null);
    final known = [for (final w in words) if (MemorizedStore.contains(w.$1)) w.$2];
    int upTo(int rank) => known.where((r) => r <= rank).length;
    int cnt(int rank) => words.where((w) => w.$2 <= rank).length;

    // 문장 말하기 — 통과한 문장 수
    final spoken = p.getKeys().where((k) => k.startsWith('speak_best_') && (p.getInt(k) ?? 0) >= 1).length;

    final days = {...?p.getStringList(_kDays)};
    final streak = streakOf(days, now ?? DateTime.now());
    const lvName = {'R1': '회화 L1', 'R2': '회화 L2', 'R3': '회화 L3'};

    final areas = [
      AchArea('l0', '🗣️', 'L0 자주 쓰는 문장', l0Done, l0Days, '날수@일'),
      AchArea('sense', '🧠', '언어감각 익히기', senseDone, senseIds.length, '횟수@회'),
      for (final lv in ['R1', 'R2', 'R3'])
        if (tt(lv) > 0) AchArea('dlg_$lv', '💬', lvName[lv]!, dn(lv), tt(lv), '편수@편'),
      AchArea('cliff', '⛰️', '절벽 단어(L0~L3)', known.length, words.length, '낱말'),
    ];
    bool has(String k) => areas.any((a) => a.key == k && a.complete);
    final badges = [
      AchBadge('l0d1', '🌱', 'L0 첫날', 'L0 첫날 문장 마치기', l0Done >= 1),
      AchBadge('l0half', '🌿', 'L0 절반', 'L0 를 절반 마치기', l0Days > 0 && l0Done * 2 >= l0Days),
      AchBadge('l0', '🌳', 'L0 완주', 'L0 문장을 끝까지 마치기', has('l0')),
      AchBadge('l0k100', '💯', '문장 100개', '말할 수 있는 L0 문장 100개', lp.known.length >= 100),
      AchBadge('sense1', '🧠', '감각의 시작', '언어감각 한 회 마치기', senseDone >= 1),
      AchBadge('sense', '🎓', '언어감각 완주', '언어감각을 모두 마치기', has('sense')),
      AchBadge('dlg1', '💬', '첫 회화', '회화 한 편 끝까지 듣기', dlgDone >= 1),
      AchBadge('dlg10', '🗨️', '회화 10편', '회화 10편 끝까지 듣기', dlgDone >= 10),
      AchBadge('dlg30', '📚', '회화 30편', '회화 30편 끝까지 듣기', dlgDone >= 30),
      AchBadge('dlgL1', '🥉', 'L1 정복', '회화 L1을 모두 듣기', has('dlg_R1')),
      AchBadge('dlgAll', '🏆', '회화 정복', '회화를 모두 듣기', dlgAll > 0 && dlgDone >= dlgAll),
      AchBadge('speak1', '🎉', '첫 말하기', '문장 말하기에서 한 문장 통과', spoken >= 1),
      AchBadge('speak10', '🏅', '말하기 10문장', '문장 말하기 10문장 통과', spoken >= 10),
      AchBadge('speak30', '🎖️', '말하기 30문장', '문장 말하기 30문장 통과', spoken >= 30),
      AchBadge('wordL0', '⛰️', 'L0 낱말', 'L0 낱말을 모두 외움으로 표시', cnt(kCliffs[0]) > 0 && upTo(kCliffs[0]) >= cnt(kCliffs[0])),
      AchBadge('word100', '🏔️', '낱말 100개', '절벽 단어 100개 외움으로 표시', known.length >= 100),
      AchBadge('streak3', '✨', '3일 연속', '3일 이어서 공부하기', streak >= 3),
      AchBadge('streak7', '🔥', '7일 연속', '7일 이어서 공부하기', streak >= 7),
      AchBadge('streak30', '🌟', '30일 연속', '30일 이어서 공부하기', streak >= 30),
      AchBadge('all', '👑', '페르시아어 유니버스', '모든 갈래를 100% 채우기', areas.every((a) => a.complete)),
    ];
    return AchSnapshot(areas, badges, streak, days.length);
  }
}
