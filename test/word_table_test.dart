import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/core/cliff.dart';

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

  test('홈 메뉴의 절벽 단어 수 = 단어표의 L0~L4 줄 수', () {
    final n = rows.where((r) => int.parse('${r[0]}') <= kWordCap).length;
    expect(kCliffWordCount.replaceAll(',', ''), '$n');
    expect(File('lib/screens/word_freq_screen.dart').readAsStringSync(), contains("['${'$kWordCap'.replaceFirst('1', '1,')}', kUnit]"), reason: '머리글의 순위 끝 = 표의 끝');
    expect(rows.where((r) => int.parse('${r[0]}') <= kWordCap).every((r) => cliffLabel('${r[7]}').startsWith('L')), isTrue);
  });

  test('글자 이름과 뜻이 겹치지 않는다', () {
    final en = (json.decode(File('assets/data/i18n/en.json').readAsStringSync()) as Map)['s'] as Map;
    expect((en['신'], en['눈']), ('Sin', 'Nun'), reason: '글자 이름');
    expect([for (final r in rows) if (r[4] == '신' || r[4] == '눈') r[1]], isEmpty);
  });

  Map<String, dynamic> read(String p) => json.decode(File(p).readAsStringSync()) as Map<String, dynamic>;

  /// 낱말 → 뜻(단어표 → 여행 낱말 → 회화 낱말) — 단어 창(VocabService)과 같은 차례.
  Map<String, String> glosses() {
    final out = <String, String>{for (final r in rows) '${r[1]}': '${r[4]}'};
    for (final t in read('assets/data/vocab/travel_words.json')['themes'] as List) {
      for (final s in t['sections'] as List) {
        for (final w in s['words'] as List) {
          out.putIfAbsent('${w['tx']}', () => '${w['ko']}');
        }
      }
    }
    (read('assets/data/vocab/episode_words.json')['words'] as Map).forEach((k, v) => out.putIfAbsent('$k', () => '${v['ko']}'));
    return out;
  }

  test('낱말 뜻이 화면 문구 번역에 가려지지 않는다', () {
    // 화면 문구와 글자가 같아도 되는 것 — 21개 언어에서 같은 뜻임을 확인한 이름씨뿐(12-26). 새로 겹치면 뜻을 갈라 적는다.
    const same = {'공원', '병원', '비밀번호', '속도', '식당', '영어', '정보', '카페', '학교'};
    final ui = (read('data/i18n/ui_src.json')['s'] as List).toSet();
    expect({for (final g in glosses().values) if (ui.contains(g)) g}.difference(same), isEmpty);
  });

  test('회화 낱말 칩: 줄에 있는 낱말만, 모두 뜻이 있고, 새 낱말은 그 편에 나온다', () {
    final table = read('assets/data/vocab/turn_lemmas.json')['turns'] as Map, known = glosses();
    final bad = <String>[];
    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => RegExp(r'/R\d/[a-z]+/[^/]+\.json$').hasMatch(f.path))) {
      final d = read(f.path), m = table[d['id']] as Map, bases = <String>{};
      for (final t in d['turns'] as List) {
        for (final p in (m['${t['num']}'] as List? ?? const [])) {
          bases.add('${p[1]}');
          if (!'${t['tl_col'] ?? t['tl']}'.contains('${p[0]}')) bad.add('${d['id']} ${t['num']} ${p[0]}: 줄에 없음');
          if (known[p[1]] == null) bad.add('${d['id']} ${t['num']} ${p[1]}: 뜻 없음');
        }
      }
      for (final t in d['turns'] as List) {
        for (final w in (t['new'] as List? ?? const [])) {
          if (!bases.contains(w)) bad.add('${d['id']} $w: 편에 없는 새 낱말');
        }
      }
    }
    expect(bad, isEmpty);
    expect(((table['r1_love_a1'] as Map)['4'] as List).any((p) => p[0] == 'بدون' && p[1] == 'بدون'), isTrue, reason: '~없이 가 「알다」로 뜨지 않는다');
  });
}
