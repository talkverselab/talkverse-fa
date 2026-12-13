import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/services/speak_match.dart';

void main() {
  test('반칸·می 띄어쓰기·아랍식 글자·숫자를 같게 본다', () {
    expect(SpeakMatch.pass('می‌خوام برم.', 'میخوام برم'), isTrue);
    expect(SpeakMatch.pass('می‌خوام برم.', 'می خوام برم'), isTrue);
    expect(SpeakMatch.pass('کیلویی ۵۰ تومن', 'كيلويي 50 تومن'), isTrue);
    expect(SpeakMatch.pass('نمی‌دونم', 'نمی دونم'), isTrue);
    expect(SpeakMatch.pass('سلام خوبی؟', 'سلام'), isFalse);
  });
}
