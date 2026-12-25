import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/core/ui_lang.dart';
import 'package:persian_universe/services/dialogue_service.dart';

/// 이름표(12-25): 화면 언어로 보이고, 번역이 없으면 페르시아어 이름, 옛 원고(speakers_ko 없음)도 그대로 읽는다.
void main() {
  Dialogue ep({bool ko = true}) => Dialogue.fromJson({
        'id': 'x',
        'speakers': {'A': '{name}', 'B': 'مریم'},
        if (ko) 'speakers_ko': {'B': '마리암'},
        'turns': const [],
      });
  tearDown(() {
    UiLang.code = 'ko';
    UiLang.apply('{"s":{}}');
  });
  test('이름표가 화면 언어를 따른다', () {
    UiLang.code = 'ko';
    expect(ep().speakerName('B'), '마리암');
    UiLang.code = 'en';
    UiLang.apply('{"s":{"마리암":"Maryam"}}');
    expect(ep().speakerName('B'), 'Maryam');
    UiLang.apply('{"s":{}}');
    expect(ep().speakerName('B'), 'مریم');
    expect(ep(ko: false).speakerName('B'), 'مریم');
  });
}
