import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/services/dialogue_service.dart';

/// 필수 회화(12-14): 원고의 series 가 있으면 필수, 서버 원고에서 빼면 일반 편으로 내려간다.
void main() {
  Map<String, dynamic> ep([String? series]) => {
        'id': 'tv_01',
        'title': 't',
        'turns': [
          {'num': 1, 'speaker': 'A', 'tl': 'سلام', 'tl_col': 'سلام', 'rd': '살럼', 'ko': '안녕'}
        ],
        'series': ?series,
      };
  test('series 로만 필수 판정', () {
    expect(Dialogue.fromJson(ep('토크버스 필수 회화')).essential, isTrue);
    expect(Dialogue.fromJson(ep()).essential, isFalse);
    expect(Dialogue.fromJson(ep('')).essential, isFalse);
  });
}
