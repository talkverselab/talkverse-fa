import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../services/script_sync.dart';
import 'prefs.dart';

/// 화면 언어(설명 언어) — 출시 43개국에서 쓰는 말 가운데 고른다(사용자 지시 2026-12-03, 베트남어앱 d0b2495 를 옮김).
/// 처음 켤 때 고르고 프로필에서 바꾼다. 원문은 한국어이고, 번역 묶음 `i18n/<코드>.json` 이
/// 「한국어 문장 → 그 언어 문장」 표다(`{"s": {한국어: 번역}}`, 틀은 `{0}` 자리표가 든 문장 그대로가 키).
/// 묶음은 서버 원고(ScriptSync)로도 받아 빌드 없이 고칠 수 있다. 묶음에 없는 문장은 한국어 그대로 나온다.
/// 사용자 12-13 추가 7개(간체 중국어·러시아어·튀르키예어·폴란드어·헝가리어·그리스어·아랍어) — 아랍어는 화면 전체를 오른쪽에서 왼쪽으로([rtl]).
/// 다른 앱에서 함께 더한 페르시아어는 이 앱이 가르치는 말이라 넣지 않는다.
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
    ('zh-Hans', '简体中文', '중국어 간체'),
    ('ru', 'Русский', '러시아어'),
    ('tr', 'Türkçe', '튀르키예어'),
    ('pl', 'Polski', '폴란드어'),
    ('hu', 'Magyar', '헝가리어'),
    ('el', 'Ελληνικά', '그리스어'),
    ('ar', 'العربية', '아랍어'),
  ];

  static String code = 'ko';
  static bool chosen = false;

  /// 바뀌면 앱 전체를 다시 그린다(embed.dart 가 듣는다).
  static final ValueNotifier<String> notifier = ValueNotifier<String>('ko');

  static const _key = 'ui_lang', _oldKey = 'app_lang';
  static Map<String, String> _s = const {};
  static List<(RegExp, String)> _t = const [];
  static final Map<String, String> _memo = {};
  static final _hangul = RegExp('[가-힣]');

  /// 오른쪽에서 왼쪽으로 쓰는 화면 언어(아랍어) — 앱 틀(embed.dart)이 화면 전체를 RTL 로 그린다(12-13).
  /// 페르시아어는 목록에 없지만 같은 쓰기 방향이라 함께 둔다.
  static bool isRtl(String c) => c == 'ar' || c == 'fa';
  static bool get rtl => isRtl(code);

  /// 「A → B」 화살표 — RTL 화면에서는 차례가 거꾸로 그려지므로 ←(12-13).
  static String get arrowFwd => rtl ? '←' : '→';

  static String nameOf(String c) => langs.firstWhere((l) => l.$1 == c, orElse: () => langs.first).$2;

  static Future<void> init() async {
    final p = await Prefs.getInstance();
    var c = p.getString(_key);
    if (c == null) {
      // 옛 설정(한국어 → English → 日本語 → 中文 돌려 누르기)을 이어받는다. 中文(간체)은 간체로(12-13 간체가 생김).
      final old = p.getString(_oldKey);
      if (old != null) c = old == 'zh' ? 'zh-Hans' : old;
    }
    chosen = c != null;
    if (c != null && langs.any((l) => l.$1 == c)) {
      code = c;
      await _load();
    } else if (c == null) {
      // 첫 실행: 내려받기 화면이 화면 언어 고르기보다 먼저 뜬다(12-08 첫 실행 흐름 통일) — 그 화면은 기기 언어로 보인다.
      // 묶음만 쓰고(서버에서 받지 않음) 저장하지 않는다 — 고르기 화면에서 정한다.
      code = guess();
      await _load(fetch: false);
    }
    notifier.value = code;
  }

  /// 기기 언어에서 짐작한 첫 제안.
  static String guess() {
    final l = PlatformDispatcher.instance.locale;
    // 중국어: 간체(글자 표시 Hans, 또는 표시가 없고 본토·싱가포르·말레이시아) / 그 밖은 번체(대만·홍콩·마카오)
    if (l.languageCode == 'zh') return (l.scriptCode == 'Hans' || (l.scriptCode == null && const {'CN', 'SG', 'MY'}.contains(l.countryCode))) ? 'zh-Hans' : 'zh-Hant';
    if (l.languageCode == 'tl') return 'fil';
    return langs.any((x) => x.$1 == l.languageCode) ? l.languageCode : 'en';
  }

  static Future<void> set(String c) async {
    code = c;
    chosen = true;
    await (await Prefs.getInstance()).setString(_key, c);
    await _load(wait: true);
    notifier.value = c;
  }

  static Future<void> _load({bool fetch = true, bool wait = false}) async {
    _memo.clear();
    _s = const {};
    _t = const [];
    if (code == 'ko') return;
    // 화면 문구 묶음(앱 안 + 서버 원고) → 학습 자료 뜻풀이 묶음(기기에 받아 둔 것, 고른 언어 것만)
    try {
      apply(await ScriptSync.instance.load('i18n/$code.json'));
    } catch (_) {/* 묶음이 없으면 한국어 그대로 */}
    try {
      final f = await _contentFile(code);
      if (f.existsSync()) apply(await f.readAsString(), add: true);
    } catch (_) {}
    if (!fetch) return;
    // 언어를 막 바꿨는데 뜻풀이 묶음이 기기에 없으면 받고 나서 화면을 그린다 — 바꾼 직후 화면의 편 제목이 한국어로 남지 않게.
    // 끊겨 있으면 오래 붙잡지 않는다(8초) — 그때는 다음에 그리는 화면부터.
    var have = true;
    try {
      have = (await _contentFile(code)).existsSync();
    } catch (_) {/* 저장 자리를 못 열면 기다리지 않는다 */}
    if (wait && !have) {
      await _fetchContent(code).timeout(const Duration(seconds: 8), onTimeout: () {});
    } else {
      _fetchContent(code).ignore();
    }
  }

  /// 묶음 한 개를 얹는다. `s` = {한국어: 번역}, `t` = [[틀, 번역 틀]] (`{0}` 자리에 학습자 이름 등이 들어간 문장).
  @visibleForTesting
  static void apply(String raw, {bool add = false}) {
    final j = json.decode(raw) as Map<String, dynamic>;
    final s = add ? Map<String, String>.of(_s) : <String, String>{};
    final t = add ? List<(RegExp, String)>.of(_t) : <(RegExp, String)>[];
    (j['s'] as Map<String, dynamic>? ?? const {}).forEach((k, v) {
      if (v is String && v.isNotEmpty) s.putIfAbsent(k, () => v);   // 먼저 얹은 화면 문구가 이긴다
    });
    for (final e in (j['t'] as List? ?? const [])) {
      final ko = e[0] as String, tr = e[1] as String;
      if (tr.isEmpty) continue;
      final parts = ko.split(RegExp(r'\{\d+\}'));
      final order = RegExp(r'\{(\d+)\}').allMatches(ko).map((m) => m[1]!).toList();
      var out = tr;
      for (var i = 0; i < order.length; i++) {
        out = out.replaceAll('{${order[i]}}', '\u0001$i\u0002');
      }
      t.add((RegExp('^${parts.map(RegExp.escape).join('(.+?)')}\$', dotAll: true), out));
    }
    _memo.clear();
    _s = s;
    _t = t;
  }

  /// 학습 자료 뜻풀이 묶음(회화 뜻·낱말 뜻·문법 설명) — 언어마다 크므로 고른 언어 것만, 서버 자리
  /// `script/fa/i18n_content/<코드>.json` 에서 받는다. 서버 파일이 바뀌면(ETag) 다시 받아 다음 화면부터 쓴다.
  static Future<File> _contentFile(String c) async => File('${(await getApplicationSupportDirectory()).path}/fa_i18n_content_$c.json');

  static Future<void> _fetchContent(String c) async {
    try {
      final p = await Prefs.getInstance();
      final tagKey = 'i18n_content_etag_$c';
      final f = await _contentFile(c);
      final r = await http.get(
        Uri.parse('${ScriptSync.root}/i18n_content/$c.json'),
        headers: {if (f.existsSync() && p.getString(tagKey) != null) 'If-None-Match': p.getString(tagKey)!},
      ).timeout(const Duration(seconds: 40));
      if (r.statusCode != 200) return;
      json.decode(utf8.decode(r.bodyBytes)); // 깨진 것은 쓰지 않는다
      await f.writeAsBytes(r.bodyBytes, flush: true);
      final tag = r.headers['etag'];
      if (tag != null) await p.setString(tagKey, tag);
      if (c == code) await _load(fetch: false);   // 다음에 그리는 화면부터 쓴다(지금 화면을 갈아엎지 않는다)
    } catch (_) {/* 없거나 끊기면 다음에 */}
  }

  /// 「맥락@문구」 꼴 — 한 글자짜리처럼 뜻이 갈리는 문구에 번역 담당이 볼 맥락을 붙인 것(예: `요일@월`, `모음도@앞`).
  /// 화면에는 @ 뒤만 나온다.
  static final _ctx = RegExp(r'^[가-힣A-Za-z]{1,8}@');
  static final _lead = RegExp(r'^([^\p{L}\p{N}"“]+)(.+)$', unicode: true, dotAll: true);
  static String _plain(String ko) => ko.replaceFirst(_ctx, '');

  /// 한국어 문장을 고른 화면 언어로. 표에 없으면 그대로.
  static String tr(String ko) {
    if (ko.isEmpty || !_hangul.hasMatch(ko)) return ko;
    if (code == 'ko') return _plain(ko);
    final hit = _s[ko];
    if (hit != null) return hit;
    if (_ctx.hasMatch(ko)) return _plain(ko);
    final m = _memo[ko];
    if (m != null) return m;
    var out = ko;
    final trimmed = ko.trim();
    final h2 = trimmed.length != ko.length ? _s[trimmed] : null;
    // 앞에 이모지·기호가 붙은 문구(「🍵 제목」「💡 메모」)는 기호를 떼고 찾는다
    final pm = h2 == null ? _lead.firstMatch(ko) : null;
    final h3 = pm == null ? null : _s[pm.group(2)!];
    if (h2 != null) {
      out = ko.replaceFirst(trimmed, h2);
    } else if (h3 != null) {
      out = '${pm!.group(1)}$h3';
    } else {
      for (final (re, tpl) in _t) {
        final mm = re.firstMatch(ko);
        if (mm == null) continue;
        out = tpl.replaceAllMapped(RegExp('\u0001(\\d+)\u0002'), (x) => tr(mm.group(int.parse(x[1]!) + 1) ?? ''));
        break;
      }
    }
    if (_memo.length > 4000) _memo.clear();
    return _memo[ko] = out;
  }
}
