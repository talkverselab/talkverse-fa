import 'dart:convert';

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
}
