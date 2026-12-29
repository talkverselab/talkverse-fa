import '../embed.dart';
import '../screens/episode_screen.dart';
import '../screens/grammar_lesson_screen.dart';
import 'speak_match.dart';
import 'access.dart';
import 'dialogue_service.dart';
import 'learner_prefs.dart';
import '../core/l10n.dart';

/// 검색 대상 문장 — 회화 턴 + 문법 예문.
class IndexedSentence {
  final String tl; // 대상어
  final String rd; // 한글 독음
  final String ko; // 뜻
  final String source; // '회화 · 제목' | '문법 · 강의'
  final String gender; // TTS 음성
  final String? level, episodeId; // 회화 줄이면 그 편(문법 예문은 null) — 잠금 판정과 녹음 찾기에 쓴다
  final int num;
  final int? step; // 문법 예문이면 그 스텝
  const IndexedSentence(this.tl, this.rd, this.ko, this.source, this.gender, {this.level, this.episodeId, this.num = 0, this.step});
}

/// 청크 = 단어 1개 또는 이어진 단어 2~3개. 검색어가 들어간 청크별로 문장을 모은다.
class ChunkHit {
  final String chunk;
  final List<IndexedSentence> sentences;
  const ChunkHit(this.chunk, this.sentences);
}

/// 전 문장 청크 역인덱스 (언어 중립 — 띄어쓰기 단위).
class ChunkIndexService {
  ChunkIndexService._();
  static final ChunkIndexService instance = ChunkIndexService._();

  final List<IndexedSentence> _all = [];
  final Map<String, Set<int>> _index = {}; // 정규화 청크 → 문장 번호
  final Map<String, Map<String, int>> _surface = {}; // 정규화 청크 → 원형 빈도
  bool _loaded = false;

  List<IndexedSentence> get all => _all;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    await EpisodeCatalog.instance.ensureLoaded();
    final titles = {
      for (final m in EpisodeCatalog.instance.all) '${m.level}/${m.id}': m.title,
    };
    final turns = await appDb.select(appDb.turns).get();
    for (final t in turns) {
      _add(IndexedSentence(
        t.es,
        t.rd ?? '',
        t.ko ?? '',
        trf('회화 · {0}', [tr(titles['${t.level}/${t.episodeId}'] ?? t.level)]),
        EpisodeCatalog.instance.speaker(t.level, t.speaker).gender,
        level: t.level,
        episodeId: t.episodeId,
        num: t.num,
      ));
    }
    // 회화 메뉴의 원고(서버·앱의 새 회화 110편)도 색인한다 — 위 DB 는 문장 연습용 무료 L1 묶음뿐이라 새 회화가 검색되지 않았다(외부 리뷰 12-13).
    try {
      await DialogueService.instance.ensureLoaded();
      final seen = {for (final x in _all) x.tl};
      // 같은 문장이 두 편에 있으면 열린 편 것을 남긴다
      final all = DialogueService.instance.all;
      for (final d in [...all.where(Access.dialogueFree), ...all.where((d) => !Access.dialogueFree(d))]) {
        for (final t in d.turns) {
          final tl = LearnerPrefs.fill(t.tl);
          if (tl.isEmpty || !seen.add(tl)) continue;
          _add(IndexedSentence(tl, LearnerPrefs.fill(t.rd, ko: true), LearnerPrefs.fill(t.ko, ko: true), trf('회화 · {0}', [tr(d.title)]), d.voiceGender(t.speaker), level: d.region, episodeId: d.id, num: t.num));
        }
      }
    } catch (_) {}
    for (final l in await GrammarLesson.loadAll()) {
      for (final p in l.patterns) {
        for (final ex in (p['examples'] as List? ?? const []).whereType<Map>()) {
          final tl = '${ex['tl'] ?? ''}';
          if (tl.isEmpty) continue;
          _add(IndexedSentence(tl, '${ex['rd'] ?? ''}', '${ex['ko'] ?? ''}',
              trf('문법 · {0}', [tr(l.title)]), 'female', step: l.number));
        }
      }
    }
    _loaded = true;
  }

  static final _wordRe = RegExp(r"[\p{L}\p{M}\p{N}'’-]+", unicode: true);

  void _add(IndexedSentence s) {
    final idx = _all.length;
    _all.add(s);
    final raw = _wordRe.allMatches(s.tl).map((m) => m.group(0)!).toList();
    for (var n = 1; n <= 3; n++) {
      for (var i = 0; i + n <= raw.length; i++) {
        final surface = raw.sublist(i, i + n).join(' ');
        final key = _norm(surface);
        if (key.isEmpty) continue;
        _index.putIfAbsent(key, () => {}).add(idx);
        final sf = _surface.putIfAbsent(key, () => {});
        sf[surface] = (sf[surface] ?? 0) + 1;
      }
    }
  }

  static String _norm(String s) => SpeakMatch.words(s).join(' ');

  static final _persian = RegExp(r'[\u0600-\u06FF]');

  String _display(String key) {
    final sf = _surface[key];
    if (sf == null || sf.isEmpty) return key;
    return (sf.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
  }

  /// 추천 칩에서 빼는 등장인물 이름(12-08 uk 리뷰).
  static const _names = {'مینجون', 'سارا', 'نگار', 'آرش', 'الکس', 'استلا'};

  /// 지금 보여도 되는 문장인가 — 이용권이 없으면 잠긴 회화의 문장과 잠긴 문법 스텝의 예문은 뺀다(12-29). 이용권은 바뀌므로 찾을 때마다 새로 본다.
  bool Function(IndexedSentence) _openCheck() {
    final memo = <String, bool>{};
    return (s) => s.step != null ? Access.canStep(s.step!) : s.episodeId == null || (memo['${s.level}/${s.episodeId}'] ??= _canEpisode(s.episodeId!));
  }

  /// 지금 찾을 수 있는 문장 수.
  int get openCount => _all.where(_openCheck()).length;

  static bool _canEpisode(String id) {
    final d = DialogueService.instance.byId(id);
    return d == null ? Access.premium || EpisodeCatalog.instance.all.any((m) => m.id == id) : Access.canDialogue(d);
  }

  /// 자주 나오는 단어 (검색 전 추천 칩).
  List<String> topWords(int n) {
    final open = _openCheck();
    final singles = [
      for (final e in _index.entries)
        if (!e.key.contains(' ') && e.key.length > 1 && !_names.contains(_display(e.key))) (e.key, e.value.where((i) => open(_all[i])).length),
    ]..removeWhere((e) => e.$2 == 0);
    singles.sort((a, b) => b.$2.compareTo(a.$2));
    return [for (final e in singles.take(n)) _display(e.$1)];
  }

  List<ChunkHit> search(String query) {
    final q = query.trim();
    if (q.isEmpty) return const [];
    // 페르시아 글자가 아니면(한글·로마자 등 화면 언어) 뜻에서 찾는다. 한글은 독음에서도.
    final open = _openCheck();
    if (!_persian.hasMatch(q)) {
      final hits = [
        for (final s in _all)
          if ((UiLang.meaningHas(s.ko, q) || s.rd.contains(q)) && open(s)) s,
      ];
      return hits.isEmpty ? const [] : [ChunkHit(q, hits)];
    }
    final nq = _norm(q);
    if (nq.isEmpty) return const [];
    final keys = _index.keys.where((k) => k.contains(nq)).toList()
      ..sort((a, b) {
        final ea = a == nq ? 0 : (a.startsWith(nq) ? 1 : 2);
        final eb = b == nq ? 0 : (b.startsWith(nq) ? 1 : 2);
        if (ea != eb) return ea.compareTo(eb);
        final c = _index[b]!.length.compareTo(_index[a]!.length);
        return c != 0 ? c : a.length.compareTo(b.length);
      });
    final out = <ChunkHit>[];
    for (final k in keys) {
      final list = [for (final i in _index[k]!) if (open(_all[i])) _all[i]];
      if (list.isNotEmpty) out.add(ChunkHit(_display(k), list));
      if (out.length == 40) break;
    }
    return out;
  }
}
