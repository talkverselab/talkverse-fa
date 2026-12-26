import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/services/art_service.dart';

List<int?> cuts(int lines, Iterable<int> have) => [for (var n = 1; n <= lines; n++) ArtService.cutNo(have, n, lines)];

void main() {
  test('회화 그림은 대사를 컷 수로 고르게 나눠 넘어간다', () {
    const four = [1, 2, 3, 4];
    expect(cuts(8, four), [1, 1, 2, 2, 3, 3, 4, 4]);
    expect(cuts(10, four), [1, 1, 1, 2, 2, 3, 3, 3, 4, 4]);
    expect(cuts(12, four), [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4]);
    expect(cuts(14, four), [1, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4]);
    expect(cuts(6, four), [1, 1, 2, 3, 3, 4]); // 짧은 편도 마지막 컷까지 간다
    expect(cuts(14, [for (var c = 1; c <= 7; c++) c]), [for (var c = 1; c <= 7; c++) ...[c, c]]); // 컷이 줄 수의 반 = 두 줄에 한 컷
  });

  test('빠진 컷은 가장 가까운 컷, 컷이 없으면 그림 없음', () {
    expect(cuts(8, [1, 2, 4]), [1, 1, 2, 2, 2, 2, 4, 4]);
    expect(cuts(8, const []), everyElement(isNull));
  });
}
