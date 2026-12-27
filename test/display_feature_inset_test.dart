import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/core/display_feature_inset.dart';

/// 두 화면 기기 경첩·좌우 시스템 여백·카메라 구멍을 앱 틀에서 한 번만 비키는지(12-27).
void main() {
  const box = ValueKey('box');
  late MediaQueryData inner;

  Future<Rect> put(WidgetTester t, Size size, {List<Rect> hinge = const [], List<Rect> cutout = const [], EdgeInsets padding = EdgeInsets.zero, EdgeInsets insets = EdgeInsets.zero}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size, padding: padding, viewPadding: padding, viewInsets: insets, displayFeatures: [
          for (final r in hinge) DisplayFeature(bounds: r, type: DisplayFeatureType.hinge, state: DisplayFeatureState.postureFlat),
          for (final r in cutout) DisplayFeature(bounds: r, type: DisplayFeatureType.cutout, state: DisplayFeatureState.unknown),
        ]),
        child: DisplayFeatureInset(child: Builder(builder: (c) {
          inner = MediaQuery.of(c);
          return const SizedBox.expand(key: box);
        })),
      ),
    ));
    return t.getRect(find.byKey(box));
  }

  testWidgets('가릴 것이 없으면 그대로', (t) async {
    expect(await put(t, const Size(400, 800), padding: const EdgeInsets.only(top: 48, bottom: 20)), const Rect.fromLTRB(0, 0, 400, 800));
    expect(inner.padding, const EdgeInsets.only(top: 48, bottom: 20));
  });

  testWidgets('카메라 구멍이 상태 표시줄 안이면 줄이지 않고 여백도 그대로 넘긴다', (t) async {
    const p = EdgeInsets.only(top: 48);
    expect(await put(t, const Size(400, 800), cutout: const [Rect.fromLTWH(180, 0, 40, 36)], padding: p), const Rect.fromLTRB(0, 0, 400, 800));
    expect(inner.padding, p);
    expect(await put(t, const Size(400, 800), cutout: const [Rect.fromLTWH(0, 0, 40, 36)], padding: p), const Rect.fromLTRB(0, 0, 400, 800), reason: '왼쪽 위 모서리 구멍');
  });

  testWidgets('여백이 모자란 구멍은 그만큼 비키고 두 번 더하지 않는다', (t) async {
    expect(await put(t, const Size(400, 800), cutout: const [Rect.fromLTWH(180, 0, 40, 60)], padding: const EdgeInsets.only(top: 24)), const Rect.fromLTRB(0, 60, 400, 800));
    expect(inner.padding.top, 0);
  });

  testWidgets('좌우 시스템 여백은 앱 틀에서 비키고 안쪽에는 0', (t) async {
    expect(await put(t, const Size(800, 400), padding: const EdgeInsets.only(left: 40, right: 30, bottom: 20)), const Rect.fromLTRB(40, 0, 770, 400));
    expect(inner.padding, const EdgeInsets.only(bottom: 20));
    expect(inner.size, const Size(730, 400));
  });

  testWidgets('세로 경첩은 한쪽에만, 가로 경첩 아래를 비우면 자판 높이도 줄어든다', (t) async {
    final r = await put(t, const Size(1114, 720), hinge: const [Rect.fromLTWH(540, 0, 34, 720)]);
    expect(r.left >= 574 || r.right <= 540, isTrue);
    expect(inner.displayFeatures, isEmpty);
    expect(await put(t, const Size(720, 1114), hinge: const [Rect.fromLTWH(0, 560, 720, 34)], insets: const EdgeInsets.only(bottom: 300)), const Rect.fromLTRB(0, 0, 720, 560));
    expect(inner.viewInsets.bottom, 0);
  });
}
