import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../services/script_sync.dart';
import 'prefs.dart';

/// 화면 언어(설명 언어) — 출시 43개국에서 쓰는 말 가운데 고른다(사용자 지시 2026-12-03, 베트남어앱 d0b2495 를 옮김).
/// 처음 켤 때 고르고 프로필에서 바꾼다. 원문은 한국어이고, 번역 묶음 `i18n/<코드>.json` 이
/// 「한국어 문장 → 그 언어 문장」 표다(`{"s": {한국어: 번역}}`, 틀은 `{0}` 자리표가 든 문장 그대로가 키).
/// 묶음은 서버 원고(ScriptSync)로도 받아 빌드 없이 고칠 수 있다. 묶음에 없는 문장은 한국어 그대로 나온다.
class UiLang {
  UiLang._();

  /// (코드, 그 언어로 쓴 이름, 한국어 이름) — 페르시아어는 가르치는 말이라 없다.
  static const langs = <(String, String, String)>[
    ('ko', '한국어', '한국어'),
    ('en', 'English', '영어'),
    ('ja', '日本語', '일본어'),
    ('zh-Hant', '繁體中文', '중국어 번체'),
    ('vi', 'Tiếng Việt', '베트남어'),
    ('th', 'ไทย', '태국어'),
    ('id', 'Bahasa Indonesia', '인도네시아어'),
    ('ms', 'Bahasa Melayu', '말레이어'),
    ('fil', 'Filipino', '필리핀어'),
    ('my', 'မြန်မာ', '미얀마어'),
    ('km', 'ខ្មែរ', '크메르어'),
    ('lo', 'ລາວ', '라오어'),
    ('hi', 'हिन्दी', '힌디어'),
    ('uz', 'Oʻzbekcha', '우즈베크어'),
    ('kk', 'Қазақша', '카자흐어'),
    ('mn', 'Монгол', '몽골어'),
    ('es', 'Español', '스페인어'),
    ('pt', 'Português', '포르투갈어'),
    ('de', 'Deutsch', '독일어'),
    ('fr', 'Français', '프랑스어'),
    ('it', 'Italiano', '이탈리아어'),
    ('nl', 'Nederlands', '네덜란드어'),
  ];

  static String code = 'ko';
  static bool chosen = false;

  /// 바뀌면 앱 전체를 다시 그린다(embed.dart 가 듣는다).
  static final ValueNotifier<String> notifier = ValueNotifier<String>('ko');

  static const _key = 'ui_lang', _oldKey = 'app_lang';
  static Map<String, String> _s = const {};
  static final _hangul = RegExp('[가-힣]');

  static String nameOf(String c) => langs.firstWhere((l) => l.$1 == c, orElse: () => langs.first).$2;

  static Future<void> init() async {
    final p = await Prefs.getInstance();
    var c = p.getString(_key);
    if (c == null) {
      // 옛 설정(한국어 → English → 日本語 → 中文 돌려 누르기)을 이어받는다. 中文(간체)은 번체로.
      final old = p.getString(_oldKey);
      if (old != null) c = old == 'zh' ? 'zh-Hant' : old;
    }
    chosen = c != null;
    if (c != null && langs.any((l) => l.$1 == c)) {
      code = c;
      await _load();
    }
    notifier.value = code;
  }

  /// 기기 언어에서 짐작한 첫 제안.
  static String guess() {
    final l = PlatformDispatcher.instance.locale;
    if (l.languageCode == 'zh') return 'zh-Hant';
    if (l.languageCode == 'tl') return 'fil';
    return langs.any((x) => x.$1 == l.languageCode) ? l.languageCode : 'en';
  }

  static Future<void> set(String c) async {
    code = c;
    chosen = true;
    await (await Prefs.getInstance()).setString(_key, c);
    await _load();
    notifier.value = c;
  }

  static Future<void> _load() async {
    _s = const {};
    if (code == 'ko') return;
    try {
      apply(await ScriptSync.instance.load('i18n/$code.json'));
    } catch (_) {/* 묶음이 없으면 한국어 그대로 */}
  }

  @visibleForTesting
  static void apply(String raw) {
    final s = <String, String>{};
    ((json.decode(raw) as Map<String, dynamic>)['s'] as Map<String, dynamic>? ?? const {}).forEach((k, v) {
      if (v is String && v.isNotEmpty) s[k] = v;
    });
    _s = s;
  }

  /// 「맥락@문구」 꼴 — 한 글자짜리처럼 뜻이 갈리는 문구에 번역 담당이 볼 맥락을 붙인 것(예: `요일@월`, `모음도@앞`).
  /// 화면에는 @ 뒤만 나온다.
  static final _ctx = RegExp(r'^[가-힣A-Za-z]{1,8}@');
  static String _plain(String ko) => ko.replaceFirst(_ctx, '');

  /// 한국어 문장을 고른 화면 언어로. 표에 없으면 그대로.
  static String tr(String ko) {
    if (ko.isEmpty || !_hangul.hasMatch(ko)) return ko;
    if (code == 'ko') return _plain(ko);
    final hit = _s[ko];
    if (hit != null) return hit;
    if (_ctx.hasMatch(ko)) return _plain(ko);
    final trimmed = ko.trim();
    final h2 = trimmed.length != ko.length ? _s[trimmed] : null;
    return h2 == null ? ko : ko.replaceFirst(trimmed, h2);
  }
}
