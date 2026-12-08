import 'dart:convert';

import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/cliff.dart';
import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../services/dialogue_audio.dart';
import '../services/dialogue_service.dart';
import '../services/ko_reading.dart';
import '../services/learner_prefs.dart';
import '../services/script_sync.dart';
import '../services/tts_service.dart';
import 'word_art_thumb.dart';

/// 새 낱말 한 개(뜻·독음).
class IntroWord {
  final String word, ko, rd;
  const IntroWord(this.word, this.ko, this.rd);
}

/// 회화 앞의 「새 단어」 — 이 편에 나오는 새 낱말을 한 칸씩 보여 주고 소리를 자동으로 들려준다(끄기·건너뛰기 가능).
/// 베트남어앱 `episode_word_intro.dart` 를 옮김(2026-12-03). 새 낱말 = 편 턴의 `new` 가운데 L0(1~[kCliffs] 첫 값 위)가 아닌 것.
/// 뜻·독음 표 `assets/data/vocab/episode_words.json`(서버 원고로 갱신, 만들기 tools/freq/build_episode_words_fa.py).
class EpisodeWordIntro extends StatefulWidget {
  final Dialogue? dialogue;
  final List<IntroWord>? words; // 편이 아닌 곳(L0 묶음)에서는 낱말을 바로 준다
  final VoidCallback onDone;
  const EpisodeWordIntro({super.key, this.dialogue, this.words, required this.onDone}) : assert(dialogue != null || words != null);

  static const _soundKey = 'word_intro_sound';
  static Future<Map<String, dynamic>>? _table;
  static Future<Map<String, dynamic>> _load() async {
    try {
      return (json.decode(await ScriptSync.instance.load('vocab/episode_words.json')) as Map<String, dynamic>)['words'] as Map<String, dynamic>;
    } catch (_) {
      return const {};
    }
  }

  @visibleForTesting
  static void resetForTest() => _table = null;

  /// 이 편의 새 낱말(나오는 차례, 겹침 없이). 뜻이 없는 낱말은 건너뛴다.
  static Future<List<IntroWord>> wordsOf(Dialogue d) async {
    final table = await (_table ??= _load());
    final seen = <String>{};
    final out = <IntroWord>[];
    for (final t in d.turns) {
      for (final w in t.newWords) {
        final m = table[w];
        if (m is! Map || !seen.add(w)) continue;
        final rank = (m['rank'] as num?)?.toInt() ?? 99999;
        final ko = '${m['ko'] ?? ''}';
        if (rank <= kCliffs[0] || ko.isEmpty) continue;
        out.add(IntroWord(w, ko, '${m['rd'] ?? ''}'));
      }
    }
    return out;
  }

  @override
  State<EpisodeWordIntro> createState() => _EpisodeWordIntroState();
}

class _EpisodeWordIntroState extends State<EpisodeWordIntro> {
  List<IntroWord>? _words;
  final _page = PageController();
  int _i = 0;
  bool _sound = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await Prefs.getInstance();
    final words = widget.words ?? await EpisodeWordIntro.wordsOf(widget.dialogue!);
    if (!mounted) return;
    if (words.isEmpty) {
      widget.onDone();
      return;
    }
    setState(() {
      _sound = p.getBool(EpisodeWordIntro._soundKey) ?? true;
      _words = words;
    });
    _say(0);
  }

  void _speak(String w) => speakPhrase(w, gender: LearnerPrefs.voiceGender('B'));

  void _say(int i) {
    final w = _words;
    if (_sound && w != null && i < w.length) _speak(w[i].word);
  }

  Future<void> _toggleSound() async {
    setState(() => _sound = !_sound);
    (await Prefs.getInstance()).setBool(EpisodeWordIntro._soundKey, _sound);
    if (_sound) {
      _say(_i);
    } else {
      TtsService.instance.stop();
    }
  }

  void _finish() {
    TtsService.instance.stop();
    widget.onDone();
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = _words;
    if (words == null) return const Center(child: CircularProgressIndicator(color: AppColors.beni));
    final last = _i >= words.length - 1;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 10, 0),
        child: Row(children: [
          Text(trf('새 단어 {0} / {1}', [_i + 1, words.length]), key: const ValueKey('word-intro-count'), style: const TextStyle(color: AppColors.sumi, fontSize: 14, fontWeight: FontWeight.w800)),
          const Spacer(),
          IconButton(
            key: const ValueKey('word-intro-sound'),
            tooltip: _sound ? tr('소리 끄기') : tr('소리 켜기'),
            onPressed: _toggleSound,
            icon: Icon(_sound ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: _sound ? AppColors.beni : AppColors.muted),
          ),
          TextButton(key: const ValueKey('word-intro-skip'), onPressed: _finish, child: Text(tr('건너뛰기'), style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700))),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 2, 18, 0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(value: (_i + 1) / words.length, minHeight: 5, backgroundColor: AppColors.line, color: AppColors.farsi),
        ),
      ),
      Expanded(
        child: PageView.builder(
          controller: _page,
          itemCount: words.length,
          onPageChanged: (i) {
            setState(() => _i = i);
            _say(i);
          },
          itemBuilder: (context, i) => _WordCard(words[i], onTap: () => _speak(words[i].word)),
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, 16 + bottomInset(context)),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            key: const ValueKey('word-intro-next'),
            onPressed: () => last ? _finish() : _page.nextPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut),
            style: FilledButton.styleFrom(backgroundColor: AppColors.sumi, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text(last ? tr('문법 한 장 보기') : tr('다음'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ),
        ),
      ),
    ]);
  }
}

class _WordCard extends StatelessWidget {
  final IntroWord w;
  final VoidCallback onTap;
  const _WordCard(this.w, {required this.onTap});

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(16), boxShadow: kCardShadow),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                WordArtThumb(word: w.word, size: 150),
                const SizedBox(height: 12),
                Text(w.word, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: const TextStyle(color: AppColors.sumi, fontSize: 34, fontWeight: FontWeight.w800, height: 1.3)),
                if (w.rd.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  KoReadingText(w.rd, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.beniDeep, fontSize: 16, fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 12),
                Text(w.ko, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.sumiLight, fontSize: 18, fontWeight: FontWeight.w700, height: 1.35)),
                const SizedBox(height: 14),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.touch_app_rounded, size: 14, color: AppColors.muted),
                  const SizedBox(width: 4),
                  Text(tr('누르면 다시 들려줘요'), style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                ]),
              ]),
            ),
          ),
        ),
      );
}

/// 회화 앞의 「문법 한 장」 — 이 편에 나오는 문법·표현을 짧게 보여 준다(베트남어앱 `episode_grammar_intro.dart` 자리, 2026-12-03).
/// 자료는 편 파일 그대로: `goal`(이 편에서 익힐 것) + 턴의 `note`(「표현 = 뜻」)와 그 줄. 많아도 [max]개.
class EpisodeGrammarIntro extends StatelessWidget {
  final Dialogue dialogue;
  final VoidCallback onDone;
  static const max = 6;
  const EpisodeGrammarIntro({super.key, required this.dialogue, required this.onDone});

  /// (표현, 뜻, 그 줄) — 같은 표현은 한 번만.
  static List<(String, String, DialogueTurn)> points(Dialogue d) {
    final seen = <String>{};
    final out = <(String, String, DialogueTurn)>[];
    for (final t in d.turns) {
      final note = tr(t.note); // 「표현 = 뜻」 메모를 화면 언어로 옮긴 뒤 나눈다
      final i = note.indexOf('=');
      if (i <= 0) continue;
      final a = note.substring(0, i).replaceAll('"', '').trim(), b = note.substring(i + 1).replaceAll('"', '').trim();
      if (a.isEmpty || b.isEmpty || !seen.add(a)) continue;
      out.add((a, b, t));
      if (out.length >= max) break;
    }
    return out;
  }

  static bool has(Dialogue d) => d.goal.isNotEmpty || points(d).isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final d = dialogue;
    final pts = points(d);
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 16, 18, 12), children: [
          Text(tr('이 회화의 문법'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.sumi)),
          if (d.goal.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(d.goal, style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.sumiLight)),
          ],
          const SizedBox(height: 12),
          for (final (a, b, t) in pts)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(12)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text.rich(TextSpan(children: [
                      TextSpan(text: a, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.beniDeep)),
                      TextSpan(text: '  =  $b', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.sumi)),
                    ])),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(LearnerPrefs.fill(t.tl), textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 15, height: 1.5, color: AppColors.sumi)),
                    ),
                    Text(LearnerPrefs.fill(t.ko, ko: true), style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                  ]),
                ),
                IconButton(icon: const Icon(Icons.volume_up, size: 20, color: AppColors.beni), onPressed: () => speakTurn(d, t)),
              ]),
            ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(12)),
            child: Text(tr('외우지 마세요. 이런 말이 있구나 하고 읽고 넘어가면 됩니다 — 회화에서 여러 번 만나면서 저절로 익습니다.'),
                style: const TextStyle(fontSize: 13.5, height: 1.55, fontWeight: FontWeight.w700, color: AppColors.sumi)),
          ),
        ]),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, 16 + bottomInset(context)),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            key: const ValueKey('grammar-next'),
            onPressed: onDone,
            style: FilledButton.styleFrom(backgroundColor: AppColors.sumi, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text(tr('회화 보기'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ),
      ),
    ]);
  }
}
