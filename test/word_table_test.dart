import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';

/// 단어표 점검(12-26) — 뺀 낱말이 다시 들어오거나, 뜻이 화면 문구와 겹쳐 엉뚱한 말(신 → Sin)로 옮겨지지 않게.
void main() {
  final rows = const CsvToListConverter(eol: '\n').convert(File('assets/data/freq/lang_es_top.csv').readAsStringSync()).skip(1).toList();

  test('뺀 낱말은 단어표에 없고 모든 줄에 뜻과 독음이 있다', () {
    final hidden = {
      for (final f in ['hide_12plus_fa', 'hide_names_fa', 'hide_fragments_fa'])
        for (final l in File('tools/freq/$f.txt').readAsLinesSync())
          if (l.trim().isNotEmpty && !l.startsWith('#')) l.trim(),
    };
    expect([for (final r in rows) if (hidden.contains('${r[1]}')) r[1]], isEmpty);
    expect([for (final r in rows) if ('${r[4]}'.isEmpty || '${r[9]}'.isEmpty || '${r[4]}'.startsWith('제외')) r[1]], isEmpty);
    expect({for (final r in rows) r[1]}.length, rows.length, reason: '같은 낱말이 두 번 나오지 않는다');
  });

  test('글자 이름과 뜻이 겹치지 않는다', () {
    final en = (json.decode(File('assets/data/i18n/en.json').readAsStringSync()) as Map)['s'] as Map;
    expect((en['신'], en['눈']), ('Sin', 'Nun'), reason: '글자 이름');
    expect([for (final r in rows) if (r[4] == '신' || r[4] == '눈') r[1]], isEmpty);
  });
}
