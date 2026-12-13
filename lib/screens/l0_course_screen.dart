import 'dart:convert';

import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../services/ko_reading.dart';
import '../services/learner_prefs.dart';
import '../services/script_sync.dart';
import '../services/achievements.dart';
import '../services/dialogue_audio.dart';
import '../services/tts_service.dart';
import '../services/speak_match.dart';
import '../services/speech_service.dart';
import '../services/usage.dart';
import '../widgets/episode_intro.dart';
import '../widgets/l0_map.dart';

/// 토크버스 커리큘럼 L0 — 자주 쓰는 문장. 하루 20문장, 2일차부터 맨 위에 누적 복습(베트남어앱 과정을 본뜸, 사용자 2026-12-02).
/// 누적 복습 = 한국어 뜻을 보고 말해 본 뒤 카드를 뒤집고 아는 문장만 체크. 달성률은 낮아도 그대로 보이고 칭찬만 한다.
/// 자료 `assets/data/sentences/fa_l0_sentences.json`(fa = 테헤란 입말, rd = 한글 독음, ko = 뜻). 무료. 소리는 기기 음성.
class L0Item {
  final String id, fa, rd, ko;
  const L0Item(this.id, this.fa, this.rd, this.ko);
}

/// 상황 묶음 하나 — 12문장 안팎, 동네 지도의 장소(map_places.json id)에 걸린다(12-13 L0_MAP_GUIDE, 한국어앱 L0Bundle).
class L0Bundle {
  final String id, title, place;
  final int part; // 한 상황을 둘로 나눴으면 1·2, 아니면 0
  final List<String> ids;
  const L0Bundle(this.id, this.title, this.place, this.part, this.ids);
}

class L0Data {
  static const perDay = 12; // 옛 「12문장 묶음」 — 묶음 표가 없을 때와 옛 기록 옮기기에만 쓴다.
  static const asset = 'sentences/fa_l0_sentences.json';
  static const bundleAsset = 'sentences/fa_l0_bundles.json';
  static List<L0Bundle> bundles = const [];
  static Future<List<L0Item>>? _f;
  static Future<List<L0Item>> load() => _f ??= () async {
        final all = parse(await ScriptSync.instance.load(asset));
        try {
          final raw = jsonDecode(await ScriptSync.instance.load(bundleAsset)) as Map<String, dynamic>;
          final known = {for (final x in all) x.id};
          bundles = [
            for (final b in (raw['sets'] as List).cast<Map<String, dynamic>>())
              L0Bundle(b['id'] as String, b['title'] as String, b['place'] as String? ?? '', (b['part'] as num?)?.toInt() ?? 0,
                  [for (final id in (b['ids'] as List).cast<String>()) if (known.contains(id)) id]),
          ];
          // 묶음 표에 없는 문장(서버에서 새로 더해진 것)은 마지막 묶음 뒤에 옛 방식으로 붙는다
          final inB = {for (final b in bundles) ...b.ids};
          final rest = [for (final x in all) if (!inB.contains(x.id)) x.id];
          for (var i = 0; i < rest.length; i += perDay) {
            bundles = [...bundles, L0Bundle('more${i ~/ perDay + 1}', '', '', 0, rest.sublist(i, i + perDay > rest.length ? rest.length : i + perDay))];
          }
        } catch (_) {
          bundles = const [];
        }
        await L0Progress.migrate(all);
        return all;
      }();

  /// 묶음 이름(화면 언어로). 표가 없으면 「N묶음」.
  static String title(int day) {
    if (bundles.isEmpty || day < 1 || day > bundles.length || bundles[day - 1].title.isEmpty) return trf('{0}묶음', [day]);
    final b = bundles[day - 1];
    return b.part > 0 ? '${tr(b.title)} ${b.part}' : tr(b.title);
  }

  static List<L0Item> parse(String raw) => [
        for (final s in (jsonDecode(raw) as Map<String, dynamic>)['sets'] as List)
          for (final x in (s as Map<String, dynamic>)['sentences'] as List)
            L0Item(x['id'] as String, x['fa'] as String, x['rd'] as String? ?? '', x['ko'] as String? ?? ''),
      ];

  static int dayCount(List<L0Item> all) => bundles.isNotEmpty ? bundles.length : (all.length / perDay).ceil();

  /// [day] = 1부터. 그 묶음에서 새로 배우는 문장.
  static List<L0Item> ofDay(List<L0Item> all, int day) {
    if (bundles.isNotEmpty) {
      if (day < 1 || day > bundles.length) return const [];
      final by = {for (final x in all) x.id: x};
      return [for (final id in bundles[day - 1].ids) if (by[id] != null) by[id]!];
    }
    final a = (day - 1) * perDay;
    if (a < 0 || a >= all.length) return const [];
    return all.sublist(a, a + perDay > all.length ? all.length : a + perDay);
  }

  /// [day] 의 누적 복습 = 앞날까지 배운 문장 전부.
  static List<L0Item> reviewOf(List<L0Item> all, int day) {
    if (bundles.isNotEmpty) return [for (var d = 1; d < day && d <= bundles.length; d++) ...ofDay(all, d)];
    final n = (day - 1) * perDay;
    return n <= 0 ? const [] : all.sublist(0, n > all.length ? all.length : n);
  }

  /// 달성률(%) — 본 카드 가운데 아는 문장.
  static int pct(int known, int seen) => seen <= 0 ? 0 : (known * 100 / seen).round();

  /// 달성률에 붙는 한 줄 — 칭찬만.
  static String praise(int pct) => pct >= 90
      ? tr('거의 다 말할 수 있어요. 대단해요!')
      : pct >= 60
          ? tr('절반을 훌쩍 넘었어요. 잘하고 있어요!')
          : tr('오늘도 복습했어요. 그게 제일 중요해요!');
}

/// 기록 — 새 문장을 마친 날, 누적 복습을 마친 날과 그 달성률, 말할 수 있는 문장.
class L0Progress {
  // 상황 묶음(12-13 지도)으로 바꾸며 완료·복습 기록은 새 키(v3). 옛 12문장 묶음 기록(v2)은 migrate 가 한 번 옮긴다. known 은 그대로.
  static const _done = 'l0_sets_done_v3', _rev = 'l0_review_v3', _known = 'l0_known_v1';

  /// 옛 「12문장 묶음」 완료 기록 → 상황 묶음. 문장을 모두 이미 마친 묶음을 「마침」으로 옮긴다.
  static Future<void> migrate(List<L0Item> all) async {
    final p = await Prefs.getInstance();
    if (L0Data.bundles.isEmpty || p.getBool('l0_migrated_v3') == true) return;
    final old = (p.getStringList('l0_sets_done_v2') ?? const <String>[]).map(int.tryParse).whereType<int>();
    final seen = <String>{for (final d in old) ...all.skip((d - 1) * L0Data.perDay).take(L0Data.perDay).map((x) => x.id)};
    final done = <String>{...?p.getStringList(_done)};
    for (var n = 1; n <= L0Data.bundles.length; n++) {
      if (L0Data.bundles[n - 1].ids.isNotEmpty && L0Data.bundles[n - 1].ids.every(seen.contains)) done.add('$n');
    }
    await p.setStringList(_done, done.toList());
    await p.setBool('l0_migrated_v3', true);
  }
  final Set<int> done;
  final Map<int, int> review; // 일차 → 달성률
  final Set<String> known;
  L0Progress(this.done, this.review, this.known);

  static Future<L0Progress> load() async {
    final p = await Prefs.getInstance();
    final rev = <int, int>{};
    for (final s in p.getStringList(_rev) ?? const <String>[]) {
      final x = s.split(':');
      if (x.length == 2) rev[int.tryParse(x[0]) ?? 0] = int.tryParse(x[1]) ?? 0;
    }
    return L0Progress({for (final s in p.getStringList(_done) ?? const <String>[]) int.tryParse(s) ?? 0}, rev, (p.getStringList(_known) ?? const <String>[]).toSet());
  }

  Future<void> save() async {
    final p = await Prefs.getInstance();
    await p.setStringList(_done, [for (final d in done) '$d']);
    await p.setStringList(_rev, [for (final e in review.entries) '${e.key}:${e.value}']);
    await p.setStringList(_known, known.toList());
    await Achieve.touch(); // 달성률·연속 일수
  }
}

/// 문장마다 나오는 낱말·문법 조각(`fa_l0_words.json`, 만들기 tools/review/l0_words_fa.py) — 묶음 앞의 「새 단어」·「문법 한 장」.
class L0Words {
  final Map<String, dynamic> gloss, sentences;
  const L0Words(this.gloss, this.sentences);
  static const asset = 'sentences/fa_l0_words.json';
  static L0Words parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return L0Words(j['gloss'] as Map<String, dynamic>, j['sentences'] as Map<String, dynamic>);
  }

  static Future<L0Words> load() async {
    try {
      return parse(await ScriptSync.instance.load(asset));
    } catch (_) {
      return const L0Words({}, {});
    }
  }

  /// [day] 묶음에서 처음 나오는 (낱말, 문법 조각) — 앞 묶음에 나온 것은 뺀다.
  (List<IntroWord>, List<IntroWord>) newOf(List<L0Item> all, int day) {
    final seen = <String>{for (final s in L0Data.reviewOf(all, day)) ...[for (final w in sentences[s.id] as List? ?? const []) '$w']};
    final words = <IntroWord>[], grammar = <IntroWord>[];
    for (final s in L0Data.ofDay(all, day)) {
      for (final w in sentences[s.id] as List? ?? const []) {
        final g = gloss['$w'] as Map<String, dynamic>?;
        if (g == null || !seen.add('$w')) continue;
        (g['kind'] == 'g' ? grammar : words).add(IntroWord('$w', '${g['ko'] ?? ''}', '${g['rd'] ?? ''}'));
      }
    }
    return (words, grammar);
  }
}

void _say(String fa) => speakPhrase(fa, gender: LearnerPrefs.voiceGender('A')); // 서버에 L0 녹음이 올라오면 그것, 없으면 기기 음성

class L0CourseScreen extends StatefulWidget {
  const L0CourseScreen({super.key});
  @override
  State<L0CourseScreen> createState() => _L0CourseScreenState();
}

class _L0CourseScreenState extends State<L0CourseScreen> {
  List<L0Item>? _all;
  L0Progress? _p;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await L0Data.load();
    final p = await L0Progress.load();
    if (mounted) {
      setState(() {
        _all = all;
        _p = p;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _all, p = _p;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr('L0 자주 쓰는 문장'))),
      body: all == null || p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
              Text(tr('페르시아어 화자들이 정말 많이 쓰는 문장이에요. 한 묶음 12문장 안팎 — 새 단어, 문법 한 장, 문장, 플래시카드, 말하기 차례로 해요.'), style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.45)),
              const SizedBox(height: 4),
              Text(trf('{0}/{1}묶음 마침 · 말할 수 있는 문장 {2}개', [p.done.length, L0Data.dayCount(all), p.known.length]), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const ValueKey('l0-situations'),
                onPressed: () => openFull(context, (_) => const L0SituationScreen()),
                icon: const Icon(Icons.place_outlined, size: 18, color: AppColors.ai),
                label: Text(tr('상황별로 보기'), style: const TextStyle(color: AppColors.ai, fontWeight: FontWeight.w800)),
              ),
              if (L0Data.bundles.any((b) => b.place.isNotEmpty)) ...[
                const SizedBox(height: 12),
                _map(all, p),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                  child: Text(tr('장소를 누르면 그곳의 상황이 펼쳐져요'), style: const TextStyle(fontSize: 12, color: AppColors.gualdaDeep)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                  child: Text(tr('상황 목록 · 위에서부터 차례로'), style: const TextStyle(color: AppColors.gualdaDeep, fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
              ] else
                const SizedBox(height: 8),
              for (var d = 1; d <= L0Data.dayCount(all); d++) _dayTile(all, p, d),
            ]),
    );
  }

  Future<void> _open(int d) async {
    await openFull(context, (_) => L0DayScreen(day: d));
    _load();
  }

  /// 동네 지도 — 핀 = 그 장소의 상황 묶음들, 핀 위 숫자 = 마친 묶음 / 묶음 수(12-13 L0_MAP_GUIDE).
  Widget _map(List<L0Item> all, L0Progress p) => FutureBuilder<List<L0Place>>(
        future: L0Place.load(),
        builder: (context, snap) {
          final at = <String, List<int>>{};
          for (var n = 1; n <= L0Data.bundles.length; n++) {
            if (L0Data.bundles[n - 1].place.isNotEmpty) (at[L0Data.bundles[n - 1].place] ??= []).add(n);
          }
          final places = [for (final pl in snap.data ?? const <L0Place>[]) if (at.containsKey(pl.id)) pl];
          return L0PlaceMap(
            key: const ValueKey('l0-map'),
            places: places,
            total: {for (final pl in places) pl.id: at[pl.id]!.length},
            done: {for (final pl in places) pl.id: at[pl.id]!.where(p.done.contains).length},
            onTap: (pl) => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              backgroundColor: AppColors.washi,
              builder: (sheet) => SafeArea(
                child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(children: [
                      Text(pl.emoji, style: const TextStyle(fontSize: 26)),
                      const SizedBox(width: 10),
                      Expanded(child: Text(pl.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi))),
                    ]),
                  ),
                  for (final n in at[pl.id]!)
                    ListTile(
                      key: ValueKey('l0-sheet-$n'),
                      contentPadding: EdgeInsets.zero,
                      leading: p.done.contains(n)
                          ? const Icon(Icons.check_circle, color: AppColors.matcha)
                          : CircleAvatar(radius: 14, backgroundColor: AppColors.washiDeep, child: Text('$n', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.sumi))),
                      title: Text(L0Data.title(n), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.sumi)),
                      subtitle: Text(trf('문장 {0}개', [L0Data.ofDay(all, n).length])),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.pop(sheet);
                        _open(n);
                      },
                    ),
                ]),
              ),
            ),
          );
        },
      );

  Widget _dayTile(List<L0Item> all, L0Progress p, int d) {
    final items = L0Data.ofDay(all, d);
    final done = p.done.contains(d);
    final next = !done && !p.done.any((x) => x > d) && (d == 1 || p.done.contains(d - 1));
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: next ? AppColors.washiDeep : AppColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: next ? AppColors.ai : AppColors.line, width: next ? 1.4 : 1)),
        child: InkWell(
          key: ValueKey('l0-day-$d'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => _open(d),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(children: [
              SizedBox(width: 56, child: Text(trf('{0}묶음', [d]), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ai))),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(L0Data.bundles.isEmpty ? items.first.ko : L0Data.title(d), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.sumi)),
                  Text(
                    p.review[d] == null ? trf('문장 {0}개', [items.length]) : trf('문장 {0}개 · 복습 달성률 {1}%', [items.length, p.review[d]!]),
                    style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                  ),
                ]),
              ),
              if (done) const Icon(Icons.check_circle, color: AppColors.matcha, size: 20) else if (next) Text(tr('다음'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.ai)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 묶음 하나 — 새 단어 → 문법 한 장 → 문장(2묶음부터 맨 위에 누적 복습) → 플래시카드 → 말하기 → 「이 묶음 마침」.
class L0DayScreen extends StatefulWidget {
  final int day;
  final bool intro; // false = 새 단어·문법 한 장을 건너뛰고 문장부터(테스트·다시 보기)
  const L0DayScreen({super.key, required this.day, this.intro = true});
  @override
  State<L0DayScreen> createState() => _L0DayScreenState();
}

class _L0DayScreenState extends State<L0DayScreen> {
  List<L0Item>? _all;
  L0Progress? _p;
  List<IntroWord> _words = const [], _grammar = const [];
  late int _stage = widget.intro ? 0 : 2; // 0 새 단어 · 1 문법 한 장 · 2 문장

  @override
  void initState() {
    super.initState();
    Usage.l0(widget.day);
    _load();
  }

  Future<void> _load() async {
    final all = await L0Data.load();
    final p = await L0Progress.load();
    final w = await L0Words.load();
    if (!mounted) return;
    final (words, grammar) = w.newOf(all, widget.day);
    setState(() {
      _all = all;
      _p = p;
      _words = words;
      _grammar = grammar;
      if (_stage == 0 && words.isEmpty) _stage = 1;
      if (_stage == 1 && grammar.isEmpty) _stage = 2;
    });
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _review() async {
    await openFull(context, (_) => L0ReviewScreen(day: widget.day));
    _load();
  }

  Future<void> _cards() async {
    await openFull(context, (_) => L0ReviewScreen(day: widget.day, own: true));
    _load();
  }

  Future<void> _finish() async {
    final p = _p!;
    p.done.add(widget.day);
    await p.save();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final all = _all, p = _p;
    if (all == null || p == null) return const Scaffold(backgroundColor: AppColors.washi, body: Center(child: CircularProgressIndicator()));
    final title = trf('{0}묶음', [widget.day]);
    if (_stage == 0) {
      return Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text(title)),
        body: EpisodeWordIntro(words: _words, onDone: () => setState(() => _stage = _grammar.isEmpty ? 2 : 1)),
      );
    }
    if (_stage == 1) {
      return Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text(title)),
        body: L0GrammarSheet(items: _grammar, onDone: () => setState(() => _stage = 2)),
      );
    }
    final items = L0Data.ofDay(all, widget.day);
    final rev = L0Data.reviewOf(all, widget.day);
    final pct = p.review[widget.day];
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(title), actions: const [KoReadingToggleAction()]),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 16), children: [
        if (rev.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.ai)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(tr('누적 복습 — 먼저 해요'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.ai)),
              const SizedBox(height: 4),
              Text(
                pct == null ? trf('앞에서 배운 문장 {0}개를 뜻만 보고 말해 봐요.', [rev.length]) : '${trf('달성률 {0}%', [pct])} · ${L0Data.praise(pct)}',
                style: const TextStyle(fontSize: 13, color: AppColors.sumi, height: 1.45),
              ),
              const SizedBox(height: 10),
              FilledButton(
                key: const ValueKey('l0-review'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.ai, minimumSize: const Size.fromHeight(44)),
                onPressed: _review,
                child: Text(pct == null ? tr('복습 시작') : tr('다시 복습')),
              ),
            ]),
          ),
        Text(trf('이 묶음의 새 문장 {0}개', [items.length]), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.sumiLight)),
        const SizedBox(height: 4),
        for (final s in items) _SentenceTile(item: s),
      ]),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottomInset(context)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('l0-cards'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44), side: const BorderSide(color: AppColors.ai)),
                onPressed: _cards,
                icon: const Icon(Icons.style_outlined, size: 18, color: AppColors.ai),
                label: Text(tr('플래시카드'), style: const TextStyle(color: AppColors.ai, fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('l0-speak'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44), side: const BorderSide(color: AppColors.beni)),
                onPressed: () => openFull(context, (_) => L0SpeakScreen(items: items)),
                icon: const Icon(Icons.mic_none, size: 18, color: AppColors.beni),
                label: Text(tr('말하기'), style: const TextStyle(color: AppColors.beni, fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          FilledButton(
            key: const ValueKey('l0-finish'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.ai, minimumSize: const Size.fromHeight(48)),
            onPressed: _finish,
            child: Text(tr('이 묶음 마침')),
          ),
        ]),
      ),
    );
  }
}

/// 묶음 앞의 「문법 한 장」 — 이 묶음에서 처음 나오는 문법 조각(어미·접두사·조사). 외우는 것이 아니라 한 번 훑어보는 장.
class L0GrammarSheet extends StatelessWidget {
  final List<IntroWord> items;
  final VoidCallback onDone;
  const L0GrammarSheet({super.key, required this.items, required this.onDone});

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 12), children: [
            Text(tr('이 묶음의 문법'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.sumi)),
            const SizedBox(height: 6),
            Text(tr('외우지 마세요. 문장에서 계속 만나면서 저절로 익숙해집니다.'), style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.sumiLight)),
            const SizedBox(height: 12),
            for (final g in items)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  Text(g.word, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.beniDeep)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(g.ko, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.sumi)),
                      if (g.rd.isNotEmpty) KoReadingText(g.rd, style: const TextStyle(fontSize: 11.5, color: AppColors.sumiLight)),
                    ]),
                  ),
                ]),
              ),
          ]),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(18, 0, 18, 16 + bottomInset(context)),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              key: const ValueKey('l0-grammar-next'),
              onPressed: onDone,
              style: FilledButton.styleFrom(backgroundColor: AppColors.sumi, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: Text(tr('문장 보기'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
      ]);
}

/// 묶음의 말하기 — 뜻을 보고 페르시아어로 말한다. 맞으면 다음 문장, 「건너뛰기」로 언제든 넘어간다(꾸짖지 않음).
class L0SpeakScreen extends StatefulWidget {
  final List<L0Item> items;
  const L0SpeakScreen({super.key, required this.items});
  @override
  State<L0SpeakScreen> createState() => _L0SpeakScreenState();
}

class _L0SpeakScreenState extends State<L0SpeakScreen> {
  int _i = 0, _ok = 0;
  String _heard = '';
  String? _error;
  bool _listening = false, _passed = false, _end = false, _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    SpeechService.instance.cancel();
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _listen() async {
    final target = widget.items[_i].fa;
    setState(() {
      _heard = '';
      _error = null;
      _passed = false;
    });
    final started = await SpeechService.instance.listen(
      maxFor: const Duration(seconds: 8),
      onResult: (words, isFinal) {
        if (_disposed || !_listening) return;
        setState(() => _heard = words);
        if (SpeakMatch.pass(target, words)) {
          SpeechService.instance.cancel();
          setState(() {
            _listening = false;
            _passed = true;
            _ok++;
          });
        } else if (isFinal) {
          setState(() => _listening = false);
        }
      },
    );
    if (_disposed) return;
    setState(() {
      _listening = started;
      if (!started) _error = SpeechService.instance.lastError ?? tr('음성 인식을 쓸 수 없습니다. 마이크 권한과 Google 음성 인식 설치를 확인해 주세요.');
    });
  }

  void _next() {
    SpeechService.instance.cancel();
    setState(() {
      _listening = false;
      _passed = false;
      _heard = '';
      if (_i + 1 >= widget.items.length) {
        _end = true;
      } else {
        _i++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_end || widget.items.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text(tr('말하기'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(trf('{0}문장 가운데 {1}문장을 말했어요', [widget.items.length, _ok]), key: const ValueKey('l0-speak-end'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ai)),
              const SizedBox(height: 10),
              Text(tr('소리 내어 말해 본 것만으로 충분해요. 잘했어요!'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.sumi)),
              const SizedBox(height: 20),
              FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.ai, minimumSize: const Size(200, 46)), onPressed: () => Navigator.of(context).pop(), child: Text(tr('돌아가기'))),
            ]),
          ),
        ),
      );
    }
    final c = widget.items[_i];
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text('${tr('말하기')} ${_i + 1}/${widget.items.length}')),
      body: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset(context)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(c.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ai)),
                  const SizedBox(height: 18),
                  if (_passed) ...[
                    Text(c.fa, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.5)),
                    if (c.rd.isNotEmpty) KoReadingText(c.rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.sumiLight)),
                    const SizedBox(height: 8),
                    Text(tr('잘했어요!'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.matcha)),
                  ] else ...[
                    Text(_listening ? tr('듣고 있어요…') : tr('마이크를 누르고 페르시아어로 말해 보세요'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                    if (_heard.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_heard, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 18, color: AppColors.sumiLight))),
                    if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.beni))),
                    TextButton.icon(onPressed: () => _say(c.fa), icon: const Icon(Icons.volume_up, size: 18, color: AppColors.beni), label: Text(tr('듣기'), style: const TextStyle(color: AppColors.beni))),
                  ],
                ]),
              ),
            ),
          ),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                key: const ValueKey('l0-speak-skip'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), side: const BorderSide(color: AppColors.line)),
                onPressed: _next,
                child: Text(_passed ? tr('다음') : tr('건너뛰기'), style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w700)),
              ),
            ),
            if (!_passed) ...[
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('l0-speak-mic'),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(48)),
                  onPressed: _listening ? null : _listen,
                  icon: const Icon(Icons.mic, size: 20),
                  label: Text(tr('말하기')),
                ),
              ),
            ],
          ]),
        ]),
      ),
    );
  }
}

/// 상황별로 보기 — 문장을 상황(인사·가게·먹고 마시기…)으로 나눈 목록. 지도 그림은 아직 없다(사용자 12-03 「상황 목록만 먼저」).
class L0Situation {
  final String id, emoji, title;
  final List<String> ids;
  const L0Situation(this.id, this.emoji, this.title, this.ids);
  static const asset = 'sentences/fa_l0_situations.json';
  static List<L0Situation> parse(String raw) => [
        for (final x in (jsonDecode(raw) as Map<String, dynamic>)['situations'] as List)
          L0Situation('${x['id']}', '${x['emoji']}', '${x['title']}', [for (final i in x['ids'] as List) '$i']),
      ];
  static Future<List<L0Situation>> load() async {
    try {
      return parse(await ScriptSync.instance.load(asset));
    } catch (_) {
      return const [];
    }
  }
}

class L0SituationScreen extends StatefulWidget {
  const L0SituationScreen({super.key});
  @override
  State<L0SituationScreen> createState() => _L0SituationScreenState();
}

class _L0SituationScreenState extends State<L0SituationScreen> {
  List<L0Situation>? _sits;
  Map<String, L0Item> _by = const {};

  @override
  void initState() {
    super.initState();
    Future.wait([L0Situation.load(), L0Data.load()]).then((r) {
      if (!mounted) return;
      setState(() {
        _sits = r[0] as List<L0Situation>;
        _by = {for (final s in r[1] as List<L0Item>) s.id: s};
      });
    });
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sits = _sits;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr('상황별 문장')), actions: const [KoReadingToggleAction()]),
      body: sits == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)), children: [
              for (final s in sits)
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    key: ValueKey('l0-sit-${s.id}'),
                    tilePadding: EdgeInsets.zero,
                    leading: Text(s.emoji, style: const TextStyle(fontSize: 24)),
                    title: Text(tr(s.title), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                    subtitle: Text(trf('문장 {0}개', [s.ids.length]), style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                    children: [for (final id in s.ids) if (_by[id] != null) _SentenceTile(item: _by[id]!), const SizedBox(height: 8)],
                  ),
                ),
            ]),
    );
  }
}

class _SentenceTile extends StatelessWidget {
  final L0Item item;
  const _SentenceTile({required this.item});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
        decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: double.infinity,
                child: Text(item.fa, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.45)),
              ),
              if (item.rd.isNotEmpty) KoReadingText(item.rd, style: const TextStyle(fontSize: 11.5, color: AppColors.sumiLight)),
              Text(item.ko, style: const TextStyle(fontSize: 13.5, color: AppColors.ai, fontWeight: FontWeight.w600)),
            ]),
          ),
          IconButton(tooltip: tr('듣기'), icon: const Icon(Icons.volume_up, color: AppColors.beni, size: 22), onPressed: () => _say(item.fa)),
        ]),
      );
}

/// 누적 복습 — 뜻을 보고 말해 본 뒤 뒤집고, 아는 문장만 체크. 「달성률 보기」로 언제든 끝낸다.
class L0ReviewScreen extends StatefulWidget {
  final int day;
  final bool own; // true = 이 묶음의 문장만(플래시카드), false = 앞 묶음까지의 누적 복습
  const L0ReviewScreen({super.key, required this.day, this.own = false});
  @override
  State<L0ReviewScreen> createState() => _L0ReviewScreenState();
}

class _L0ReviewScreenState extends State<L0ReviewScreen> {
  List<L0Item>? _cards;
  L0Progress? _p;
  int _i = 0, _seen = 0, _known = 0;
  bool _flipped = false, _result = false;

  @override
  void initState() {
    super.initState();
    Future.wait([L0Data.load(), L0Progress.load()]).then((r) {
      if (!mounted) return;
      setState(() {
        _cards = widget.own ? L0Data.ofDay(r[0] as List<L0Item>, widget.day) : L0Data.reviewOf(r[0] as List<L0Item>, widget.day);
        _p = r[1] as L0Progress;
      });
    });
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _mark(bool know) async {
    final c = _cards![_i], p = _p!;
    _seen++;
    if (know) {
      _known++;
      p.known.add(c.id);
    } else {
      p.known.remove(c.id);
    }
    if (_i + 1 >= _cards!.length) return _end();
    setState(() {
      _i++;
      _flipped = false;
    });
  }

  Future<void> _end() async {
    final p = _p!;
    if (_seen > 0 && !widget.own) p.review[widget.day] = L0Data.pct(_known, _seen);
    await p.save();
    if (mounted) setState(() => _result = true);
  }

  @override
  Widget build(BuildContext context) {
    final cards = _cards;
    if (cards == null) return const Scaffold(backgroundColor: AppColors.washi, body: Center(child: CircularProgressIndicator()));
    if (_result || cards.isEmpty) {
      final pct = L0Data.pct(_known, _seen);
      return Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text(widget.own ? tr('플래시카드') : tr('누적 복습'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(trf('달성률 {0}%', [pct]), key: const ValueKey('l0-pct'), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: AppColors.ai)),
              const SizedBox(height: 6),
              Text(trf('{0}문장 가운데 {1}문장을 말할 수 있어요', [_seen, _known]), style: const TextStyle(fontSize: 14, color: AppColors.sumi)),
              const SizedBox(height: 10),
              Text(L0Data.praise(pct), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.sumi)),
              const SizedBox(height: 20),
              FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.ai, minimumSize: const Size(200, 46)), onPressed: () => Navigator.of(context).pop(), child: Text(widget.own ? tr('돌아가기') : tr('새 문장 보러 가기'))),
            ]),
          ),
        ),
      );
    }
    final c = cards[_i];
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Text('${widget.own ? tr('플래시카드') : tr('누적 복습')} ${_i + 1}/${cards.length}'),
        actions: [TextButton(key: const ValueKey('l0-see-pct'), onPressed: _end, child: Text(tr('달성률 보기')))],
      ),
      body: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset(context)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: InkWell(
              key: const ValueKey('l0-card'),
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                setState(() => _flipped = !_flipped);
                if (_flipped) _say(c.fa);
              },
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line), boxShadow: kCardShadow),
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(c.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ai)),
                      const SizedBox(height: 18),
                      if (_flipped) ...[
                        Text(c.fa, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.5)),
                        if (c.rd.isNotEmpty) KoReadingText(c.rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.sumiLight)),
                      ] else
                        Text(tr('페르시아어로 말해 보고 카드를 눌러 확인해요'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                key: const ValueKey('l0-notyet'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), side: const BorderSide(color: AppColors.line)),
                onPressed: () => _mark(false),
                child: Text(tr('다음에 다시'), style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                key: const ValueKey('l0-know'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.ai, minimumSize: const Size.fromHeight(48)),
                onPressed: () => _mark(true),
                child: Text(tr('말할 수 있어요')),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
