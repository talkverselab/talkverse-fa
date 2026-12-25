import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/services/dialogue_service.dart';
import 'package:persian_universe/services/turn_lemmas.dart';

/// 회화 줄의 낱말 줄 — 기본은 이 편의 새 낱말만, 「누적 단어 포함」을 켜면 앞 단계 낱말도(노란 줄).
void main() {
  final raw = File('assets/data/vocab/turn_lemmas.json').readAsStringSync();
  final d = Dialogue.fromJson(jsonDecode(File('assets/data/dialogues/R1/travel/r1_travel_a3.json').readAsStringSync()) as Map<String, dynamic>);

  test('표: 회화 편마다 있음, 표면형은 그 줄 본문에 그대로 있음', () {
    TurnLemmas.apply(raw);
    final turns = (jsonDecode(raw) as Map)['turns'] as Map;
    final eps = Directory('assets/data/dialogues').listSync(recursive: true).where((f) => RegExp(r'/R\d/[a-z]+/[^/]+\.json$').hasMatch(f.path));
    expect(turns.length, eps.length);
    for (final t in d.turns) {
      for (final l in TurnLemmas.all(d, t)) {
        expect(t.tl.contains(l.surface), isTrue, reason: '${t.num} ${l.surface}');
      }
    }
  });

  test('기본은 새 낱말만 · 켜면 전부, 새 낱말이 아닌 것은 노란 줄', () {
    TurnLemmas.apply(raw);
    final fresh = TurnLemmas.newOf(d);
    expect(fresh, isNotEmpty);
    TurnLemmas.cumulative.value = false;
    final t = d.turns.first;
    expect(TurnLemmas.of(d, t).every((l) => fresh.contains(l.base)), isTrue);
    expect(TurnLemmas.weakOf(d, t), isEmpty);
    TurnLemmas.cumulative.value = true;
    expect(TurnLemmas.of(d, t).length, TurnLemmas.all(d, t).length);
    expect(TurnLemmas.weakOf(d, t).any(fresh.contains), isFalse);
    expect(TurnLemmas.weakOf(d, t), isNotEmpty);
    TurnLemmas.cumulative.value = false;
  });
}
