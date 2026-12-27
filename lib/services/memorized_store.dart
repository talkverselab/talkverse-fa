import 'package:flutter/foundation.dart';

import '../core/prefs.dart';
import 'achievements.dart';

/// 외우기 모드: 전체 보기 / 스페인어·독음 가림 / 뜻 가림.
enum StudyMode { all, hideTx, hideKo }

/// 외운 단어·문장 저장소 (원문 키, Prefs 영구 저장).
class MemorizedStore {
  MemorizedStore._();
  static const _key = 'memorized_words';
  static final Set<String> _set = {};
  static final ValueNotifier<int> version = ValueNotifier(0);
  static bool _loaded = false;

  /// 단어표에서 철자를 고친 낱말(옛 글자 → 새 글자) — 외운 기록이 이어지게(12-26).
  static const _renamed = {'گدشتن': 'گذشتن', 'بزار': 'بذار'};

  static Future<void> load() async {
    if (_loaded) return;
    final p = await Prefs.getInstance();
    _set.addAll([for (final w in p.getStringList(_key) ?? const <String>[]) _renamed[w] ?? w]);
    _loaded = true;
    version.value++;
  }

  static bool contains(String key) => _set.contains(key);

  static Future<void> toggle(String key) async {
    if (!_set.remove(key)) _set.add(key);
    version.value++;
    final p = await Prefs.getInstance();
    await p.setStringList(_key, _set.toList());
    await Achieve.touch(); // 달성률(절벽 단어·단어 카드) 다시 그림 · 오늘 공부한 날
  }
}
