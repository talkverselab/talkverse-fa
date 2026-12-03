import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/prefs.dart';
import 'dialogue_service.dart';
import 'script_sync.dart';

/// 회화 줄의 낱말 → 기본형(`assets/data/vocab/turn_lemmas.json`, 만들기 tools/freq/build_turn_lemmas_fa.py).
/// 화면은 이 편의 새 낱말에 줄을 긋고, 「누적 단어 포함」을 켜면 앞 단계에서 배운 것으로 치는 낱말(절벽 단어)에도 노란 줄을 긋는다 — 누르면 단어 창.
/// 베트남어앱의 같은 단추를 옮김(2026-12-03).
class TurnLemmas {
  TurnLemmas._();
  static const _pref = 'dialogue_cum_words';
  static Map<String, dynamic> _table = const {};
  static Future<void>? _loading;

  /// 「누적 단어 포함」 켜짐.
  static final ValueNotifier<bool> cumulative = ValueNotifier(false);

  static Future<void> init() => _loading ??= _load();

  static Future<void> _load() async {
    try {
      cumulative.value = (await Prefs.getInstance()).getBool(_pref) ?? false;
    } catch (_) {}
    try {
      apply(await ScriptSync.instance.load('vocab/turn_lemmas.json'));
    } catch (_) {}
  }

  @visibleForTesting
  static void apply(String raw) => _table = (jsonDecode(raw) as Map<String, dynamic>)['turns'] as Map<String, dynamic>;

  static Future<void> toggle() async {
    cumulative.value = !cumulative.value;
    try {
      await (await Prefs.getInstance()).setBool(_pref, cumulative.value);
    } catch (_) {}
  }

  /// 편의 새 낱말(턴의 `new` 를 모두 모음).
  static Set<String> newOf(Dialogue d) => {for (final t in d.turns) ...t.newWords};

  /// 줄의 모든 낱말(표면형 → 기본형).
  static List<Lemma> all(Dialogue d, DialogueTurn t) => [
        for (final p in ((_table[d.id] as Map?)?['${t.num}'] as List? ?? const [])) if (p is List && p.length >= 2) Lemma('${p[0]}', '${p[1]}', ''),
      ];

  /// 화면에 줄을 그을 낱말 — 새 낱말, 「누적 단어 포함」이 켜져 있으면 전부. 원고에 lemmas 가 있으면 그것도.
  static List<Lemma> of(Dialogue d, DialogueTurn t) {
    final fresh = newOf(d);
    return [...t.lemmas, for (final l in all(d, t)) if (cumulative.value || fresh.contains(l.base)) l];
  }

  /// 노란 줄(누적 단어)로 그릴 기본형 — 새 낱말이 아닌 것.
  static Set<String> weakOf(Dialogue d, DialogueTurn t) {
    if (!cumulative.value) return const {};
    final fresh = newOf(d);
    return {for (final l in all(d, t)) if (!fresh.contains(l.base)) l.base};
  }
}
