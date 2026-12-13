import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart' show rootBundle;

import '../core/embed_env.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../core/tr_text.dart';

/// 동네 지도의 장소 하나 — `assets/data/map_places.json`(한국어앱과 같은 id·자리, 12-13 L0_MAP_GUIDE).
class L0Place {
  final String id, emoji;
  final double x, y;
  const L0Place(this.id, this.emoji, this.x, this.y);

  /// 장소 이름(화면 언어로) — 번역 원본에 뽑히게 글자 그대로 둔다.
  String get name => switch (id) {
        'home' => tr('우리 집'),
        'store' => tr('가게'),
        'cafe' => tr('카페'),
        'office' => tr('회사'),
        'school' => tr('학교'),
        'subway' => tr('지하철역'),
        'restaurant' => tr('식당'),
        'hospital' => tr('병원'),
        'park' => tr('공원'),
        'bus' => tr('버스 정류장'),
        _ => id,
      };

  static Future<List<L0Place>>? _f;
  static Future<List<L0Place>> load() => _f ??= rootBundle
      .loadString(assetPath('assets/data/map_places.json'))
      .then((raw) => [
            for (final p in ((jsonDecode(raw) as Map<String, dynamic>)['places'] as List).cast<Map<String, dynamic>>())
              L0Place(p['id'] as String, p['emoji'] as String? ?? '📍', (p['ix'] as num).toDouble(), (p['iy'] as num).toDouble()),
          ])
      .catchError((Object _) => const <L0Place>[]);
}

/// L0 상황 지도 — 서버의 이란 동네 그림(assets/images/map/l0_town.jpg, 3:2) 위에 장소 핀.
/// 핀은 44pt 이상. 좁은 화면에서는 지도를 520pt 아래로 줄이지 않고 옆으로 밀어 보게 해 이름표가 겹치지 않는다(외부 리뷰 12-13).
class L0PlaceMap extends StatelessWidget {
  final List<L0Place> places;
  final Map<String, int> done, total;
  final void Function(L0Place) onTap;
  const L0PlaceMap({super.key, required this.places, required this.done, required this.total, required this.onTap});

  static const _minW = 520.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth < _minW ? _minW : c.maxWidth;
        final map = SizedBox(width: w, height: w / 1.5, child: _map(w, w / 1.5));
        return ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: c.maxWidth < _minW
              ? Stack(children: [
                  SingleChildScrollView(scrollDirection: Axis.horizontal, child: map),
                  // 옆으로 밀면 나머지 장소가 보인다는 표시(글자 없이)
                  Positioned(
                    right: 6,
                    top: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), shape: BoxShape.circle),
                          child: const Icon(Icons.chevron_right_rounded, color: AppColors.tinta, size: 22),
                        ),
                      ),
                    ),
                  ),
                ])
              : map,
        );
      });

  Widget _map(double w, double h) {
    final pin = (w / 10).clamp(44.0, 58.0);
    final labelW = w * 0.19;
    return Stack(children: [
      Positioned.fill(child: Image.asset(assetPath('assets/images/map/l0_town.jpg'), fit: BoxFit.cover, errorBuilder: (_, _, _) => Container(color: const Color(0xFFEAF4E4)))),
      for (final p in places)
        Positioned(
          left: p.x * w - labelW / 2,
          top: p.y * h - pin * 0.9,
          width: labelW,
          child: _Pin(place: p, size: pin, done: done[p.id] ?? 0, total: total[p.id] ?? 0, onTap: () => onTap(p)),
        ),
    ]);
  }
}

class _Pin extends StatelessWidget {
  final L0Place place;
  final double size;
  final int done, total;
  final VoidCallback onTap;
  const _Pin({required this.place, required this.size, required this.done, required this.total, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final all = total > 0 && done >= total;
    return Semantics(
      button: true,
      label: place.name,
      child: GestureDetector(
        key: ValueKey('l0-pin-${place.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: all ? const Color(0xFF2A9D74) : AppColors.tinta, width: 2),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 6, offset: const Offset(0, 2))],
              ),
              child: Text(place.emoji, style: TextStyle(fontSize: size * 0.46)),
            ),
            if (total > 0)
              Positioned(
                right: -8,
                top: -5,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: done > 0 ? const Color(0xFF2A9D74) : AppColors.gualdaDeep, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 1.5)),
                  child: Text('$done/$total', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white)),
                ),
              ),
          ]),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(8)),
            child: Text(place.name, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, height: 1.15, fontWeight: FontWeight.w800, color: AppColors.tinta)),
          ),
        ]),
      ),
    );
  }
}
