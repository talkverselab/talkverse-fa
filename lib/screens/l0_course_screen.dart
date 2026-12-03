import 'dart:convert';

import 'package:flutter/material.dart';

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
import '../services/usage.dart';

/// 토크버스 커리큘럼 L0 — 자주 쓰는 문장. 하루 20문장, 2일차부터 맨 위에 누적 복습(베트남어앱 과정을 본뜸, 사용자 2026-12-02).
/// 누적 복습 = 한국어 뜻을 보고 말해 본 뒤 카드를 뒤집고 아는 문장만 체크. 달성률은 낮아도 그대로 보이고 칭찬만 한다.
/// 자료 `assets/data/sentences/fa_l0_sentences.json`(fa = 테헤란 입말, rd = 한글 독음, ko = 뜻). 무료. 소리는 기기 음성.
class L0Item {
  final String id, fa, rd, ko;
  const L0Item(this.id, this.fa, this.rd, this.ko);
}

class L0Data {
  static const perDay = 20;
  static const asset = 'sentences/fa_l0_sentences.json';
  static Future<List<L0Item>>? _f;
  static Future<List<L0Item>> load() => _f ??= ScriptSync.instance.load(asset).then(parse);

  static List<L0Item> parse(String raw) => [
        for (final s in (jsonDecode(raw) as Map<String, dynamic>)['sets'] as List)
          for (final x in (s as Map<String, dynamic>)['sentences'] as List)
            L0Item(x['id'] as String, x['fa'] as String, x['rd'] as String? ?? '', x['ko'] as String? ?? ''),
      ];

  static int dayCount(List<L0Item> all) => (all.length / perDay).ceil();

  /// [day] = 1부터. 그날 새로 배우는 문장.
  static List<L0Item> ofDay(List<L0Item> all, int day) {
    final a = (day - 1) * perDay;
    if (a < 0 || a >= all.length) return const [];
    return all.sublist(a, a + perDay > all.length ? all.length : a + perDay);
  }

  /// [day] 의 누적 복습 = 앞날까지 배운 문장 전부.
  static List<L0Item> reviewOf(List<L0Item> all, int day) {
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
  static const _done = 'l0_days_done_v1', _rev = 'l0_review_v1', _known = 'l0_known_v1';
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
              Text(tr('이란 사람들이 정말 많이 쓰는 문장이에요. 하루 20문장, 둘째 날부터는 앞에서 배운 문장을 먼저 복습해요.'), style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.45)),
              const SizedBox(height: 4),
              Text(trf('{0}/{1}일 마침 · 말할 수 있는 문장 {2}개', [p.done.length, L0Data.dayCount(all), p.known.length]), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 12),
              for (var d = 1; d <= L0Data.dayCount(all); d++) _dayTile(all, p, d),
            ]),
    );
  }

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
          onTap: () async {
            await openFull(context, (_) => L0DayScreen(day: d));
            _load();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(children: [
              SizedBox(width: 56, child: Text(trf('{0}일차', [d]), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ai))),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(items.first.ko, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.sumi)),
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

/// 하루치 — (2일차부터) 누적 복습 → 새 문장 20개 → 「오늘 문장 마침」.
class L0DayScreen extends StatefulWidget {
  final int day;
  const L0DayScreen({super.key, required this.day});
  @override
  State<L0DayScreen> createState() => _L0DayScreenState();
}

class _L0DayScreenState extends State<L0DayScreen> {
  List<L0Item>? _all;
  L0Progress? _p;

  @override
  void initState() {
    super.initState();
    Usage.l0(widget.day);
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
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  Future<void> _review() async {
    await openFull(context, (_) => L0ReviewScreen(day: widget.day));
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
    final items = L0Data.ofDay(all, widget.day);
    final rev = L0Data.reviewOf(all, widget.day);
    final pct = p.review[widget.day];
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(trf('{0}일차', [widget.day])), actions: const [KoReadingToggleAction()]),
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
        Text(trf('오늘의 새 문장 {0}개', [items.length]), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.sumiLight)),
        const SizedBox(height: 4),
        for (final s in items) _SentenceTile(item: s),
      ]),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottomInset(context)),
        child: FilledButton(
          key: const ValueKey('l0-finish'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.ai, minimumSize: const Size.fromHeight(48)),
          onPressed: _finish,
          child: Text(tr('오늘 문장 마침')),
        ),
      ),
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
  const L0ReviewScreen({super.key, required this.day});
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
        _cards = L0Data.reviewOf(r[0] as List<L0Item>, widget.day);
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
    if (_seen > 0) p.review[widget.day] = L0Data.pct(_known, _seen);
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
        appBar: AppBar(title: Text(tr('누적 복습'))),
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
              FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.ai, minimumSize: const Size(200, 46)), onPressed: () => Navigator.of(context).pop(), child: Text(tr('새 문장 보러 가기'))),
            ]),
          ),
        ),
      );
    }
    final c = cards[_i];
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Text('${tr('누적 복습')} ${_i + 1}/${cards.length}'),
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
