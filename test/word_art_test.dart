import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/services/art_service.dart';

void main() {
  test('그림이 없는 낱말에 순위가 같은 다른 낱말의 그림을 붙이지 않는다', () async {
    final art = ArtService.instance
      ..setForTest(json.encode({
        'base': 'https://x/art/',
        'items': [
          {'word': 'لوبیا پلو', 'rank': 19, 'key_512': 'a.webp'},
          {'word': 'میبینمت', 'rank': 20, 'key_512': 'b.webp'},
        ],
      }));
    expect(await art.urlFor('اون'), isNull);
    expect(await art.urlFor('لوبیا پلو'), 'https://x/art/a.webp');
    expect(await art.urlFor('می\u200cبینمت'), 'https://x/art/b.webp'); // 반띄움만 다른 같은 낱말
  });

  test('사람 이름은 외울 낱말로 나오지 않는다(단어표·회화 새 단어)', () {
    final names = File('tools/freq/hide_names_fa.txt').readAsLinesSync().where((l) => l.isNotEmpty && !l.startsWith('#')).toSet();
    expect(names, hasLength(27));
    final rows = File('assets/data/freq/lang_es_top.csv').readAsLinesSync();
    expect({for (final r in rows.skip(1)) if (r.isNotEmpty) r.split(',')[1]}.intersection(names), isEmpty);
    expect(rows.where((r) => r.contains('(이름)')), isEmpty);
    final words = (json.decode(File('assets/data/vocab/episode_words.json').readAsStringSync()) as Map)['words'] as Map;
    expect(words.keys.toSet().intersection(names), isEmpty);
  });
}
