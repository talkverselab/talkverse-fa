import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/screens/sense_course_screen.dart';
import 'package:persian_universe/core/cliff.dart';
import 'package:persian_universe/services/usage.dart';

/// 열람 기록 화면 ID 규칙(USAGE_LOG.md) — tools/usage_catalog_fa.py 가 내보내는 목록과 같은 모양이어야 센다.
void main() {
  test('결제 화면 한 줄·환불 기준 문구', () {
    expect(Usage.storeRefundLine, '환불 심사 때 이용 기록이 스토어에 제공될 수 있습니다.');
    expect(Usage.refundLine(30), contains('30%'));
    expect(Usage.lang, 'fa');
  });

  test('화면 이름: 절벽 L0~L4, 언어감각 S1~S10(내부 키는 그대로)', () {
    expect([for (final r in ['R1', 'R2', 'R3', 'R4', 'EXT']) cliffLabel(r)], ['L0', 'L1', 'L2', 'L3', 'L4']);
    expect([senseName('L1'), senseName('L10')], ['S1', 'S10']);
  });
}
