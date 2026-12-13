import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import '../core/l10n.dart';
import '../data/account.dart';
import '../usage_log.dart';

/// 화면 열람 기록(~/talkverse/_shared/talkverse_usage/USAGE_LOG.md, 2026-11-28 — 독일어앱 71076b4 를 옮김, 2026-12-01).
/// 학습 화면 한 단위를 열 때 한 줄. 화면 ID 는 `tools/usage_catalog_fa.py` 가 내보내는 목록(tool/usage_catalog.json)과 글자까지 같아야 한다.
///   회화 편 = 편 id(r1_culture_a1) · 언어감각 = sense/<회 id> · 문법 스텝 = grammar/lesson<번호> · 자주 쓰는 문장 = l0/day<일차>
class Usage {
  Usage._();

  static const lang = 'fa';

  /// 환불 규정의 열람률 기준(%) — 서버가 rule 을 주면 그 값을 쓴다.
  static const refundCutPct = 30;
  static const refundUrl = 'https://talkverse.uk/refund/';
  static String refundLine([int? pct]) => trf('유료 화면의 {0}% 이상을 열람하면 환불되지 않습니다', ['${pct ?? refundCutPct}']);

  /// 이용권 사는 화면(앱 안 결제)에 쓰는 한 줄 — 30% 문구는 쓰지 않는다(앱 안 결제 환불은 스토어가 정함, 사용자 확정 2026-11-28).
  /// 외부 리뷰 12-13: 앱이 「N% 열람하면 환불 안 됨」을 못 박지 않는다 — 스토어 정책을 따른다고만 적는다.
  static String get storeRefundLine => tr('환불은 구입한 스토어의 정책에 따릅니다.');

  static bool _on = false;

  /// 앱 시작 때 한 번. 실패해도 앱에는 영향이 없다.
  static Future<void> init() async {
    if (_on) return;
    _on = true;
    int? build;
    try {
      build = int.tryParse((await PackageInfo.fromPlatform()).buildNumber);
    } catch (_) {}
    UsageLog.init(lang: lang, token: () async => Account.signedIn ? await Account.accessToken() : null, appBuild: build);
    WidgetsBinding.instance.addObserver(_Flush());
  }

  static void dialogue(String id) => UsageLog.view(id);
  static void sense(String lessonId) => UsageLog.view('sense/$lessonId');
  static void grammar(int number) => UsageLog.view('grammar/lesson$number');
  static void l0(int day) => UsageLog.view('l0/day$day');

  /// 유료 화면 중 연 수·전체(로그인했고 서버가 답할 때만). 못 받으면 null.
  static Future<({int viewed, int total, int cut})?> summary() async {
    try {
      if (!Account.signedIn) return null;
      final at = await Account.accessToken();
      if (at == null || at.isEmpty) return null;
      await UsageLog.flush();
      final r = await http.get(Uri.parse('${Account.base}/v1/usage/summary?lang=$lang'), headers: {'Authorization': 'Bearer $at'}).timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return null;
      final j = json.decode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      var viewed = 0, total = 0;
      for (final t in (j['tiers'] as List? ?? const [])) {
        if (t is! Map || t['tier'] == 'free') continue;
        viewed += (t['viewed'] as num?)?.toInt() ?? 0;
        total += (t['total'] as num?)?.toInt() ?? 0;
      }
      if (total <= 0) return null;
      final rule = j['rule'];
      final cut = rule is Map ? rule['none_from'] : null; // 비율(0~1)
      return (viewed: viewed, total: total, cut: cut is num && cut > 0 && cut <= 1 ? (cut * 100).round() : refundCutPct);
    } catch (_) {
      return null;
    }
  }
}

class _Flush with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) UsageLog.flush();
  }
}
