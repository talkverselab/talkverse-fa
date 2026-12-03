import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/services/achievements.dart';

void main() {
  test('연속 일수: 오늘 또는 어제까지 이어진 날', () {
    final now = DateTime(2026, 12, 3);
    expect(Achieve.streakOf({'2026-12-03', '2026-12-02', '2026-12-01'}, now), 3);
    expect(Achieve.streakOf({'2026-12-02', '2026-12-01'}, now), 2); // 오늘은 아직
    expect(Achieve.streakOf({'2026-12-01'}, now), 0);
    expect(Achieve.streakOf({}, now), 0);
  });

  test('전체 달성률은 갈래마다 같은 무게 · 배지 수', () {
    const s = AchSnapshot([AchArea('a', '', 'A', 1, 2, ''), AchArea('b', '', 'B', 4, 4, '')], [AchBadge('x', '', '', '', true), AchBadge('y', '', '', '', false)], 0, 0);
    expect(s.overall, 75);
    expect(s.earned, 1);
    expect(s.areas[1].complete, isTrue);
  });
}
