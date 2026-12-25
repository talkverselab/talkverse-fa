import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/embed_env.dart';
import 'script_sync.dart';

/// 앱 단어장(`assets/data/vocab/travel_words.json` + 빈도 단어 `assets/data/freq/lang_es_top.csv`) 조회 — 문장 레마 칩용(일본어앱 WordService.byLemmas 자리, 2026-11-04).
class VocabEntry {
  final String tx; // 페르시아어
  final String rd; // 한글 독음
  final String ko; // 뜻
  final String icon;
  const VocabEntry(this.tx, this.rd, this.ko, this.icon);
  String get gloss => ko;
}

class VocabService {
  VocabService._();
  static final VocabService instance = VocabService._();
  Future<Map<String, VocabEntry>>? _loading;

  Future<Map<String, VocabEntry>> _load() async {
    final out = <String, VocabEntry>{};
    try {
      final j = json.decode(await rootBundle.loadString(assetPath('assets/data/vocab/travel_words.json'))) as Map<String, dynamic>;
      for (final t in (j['themes'] as List? ?? const [])) {
        for (final sec in ((t as Map)['sections'] as List? ?? const [])) {
          for (final w in ((sec as Map)['words'] as List? ?? const [])) {
            final m = w as Map;
            final tx = (m['tx'] ?? '').toString().trim();
            if (tx.isEmpty) continue;
            out.putIfAbsent(tx, () => VocabEntry(tx, '${m['rd'] ?? ''}', '${m['ko'] ?? ''}', '${m['ic'] ?? ''}'));
          }
        }
      }
    } catch (_) {}
    // 빈도 단어(머리글 rank,word,pos,gender,ko,freq,cum_pct,region,cefr,rd — 회화 레마 보충분, uk 세션 2026-11-04)
    try {
      final rows = const CsvToListConverter(eol: '\n').convert(await rootBundle.loadString(assetPath('assets/data/freq/lang_es_top.csv')));
      final seen = <String>{};
      for (final r in rows.skip(1)) {
        if (r.length < 5) continue;
        final tx = '${r[1]}'.trim();
        if (tx.isEmpty) continue;
        // 여행 낱말과 겹치면 단어표의 뜻이 이긴다(뜻이 여럿인 낱말을 단어표에서 함께 적어 둠, 12-26). 그림 글자는 여행 낱말 것을 쓴다.
        if (!seen.add(tx)) continue;
        out[tx] = VocabEntry(tx, r.length > 9 ? '${r[9]}' : '', '${r[4]}', out[tx]?.icon ?? '');
      }
    } catch (_) {}
    // 회화 새 낱말 표(뜻·독음) — 절벽 단어 밖의 낱말도 단어 창이 뜨게(12-03)
    try {
      final w = (json.decode(await ScriptSync.instance.load('vocab/episode_words.json')) as Map<String, dynamic>)['words'] as Map<String, dynamic>;
      for (final e in w.entries) {
        final m = e.value as Map;
        if ('${m['ko'] ?? ''}'.isEmpty) continue;
        out.putIfAbsent(e.key, () => VocabEntry(e.key, '${m['rd'] ?? ''}', '${m['ko']}', ''));
      }
    } catch (_) {}
    return out;
  }

  /// 기본형 → 단어장 항목(없으면 빠짐).
  Future<Map<String, VocabEntry>> byLemmas(Iterable<String> bases) async {
    final all = await (_loading ??= _load());
    return {for (final b in bases) if (all[b] != null) b: all[b]!};
  }
}
