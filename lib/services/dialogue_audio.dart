import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../core/embed_env.dart';
import 'dialogue_service.dart';
import 'learner_prefs.dart';
import 'tts_service.dart';

/// 서버 음성 한 줄 — key = 파일 자리(`audio/fa/<편>/<턴>_<판>.mp4?v=<지문>`), text = 녹음한 글(입말).
class AudioLine {
  final String key;
  final int ms;
  final String text;
  const AudioLine(this.key, this.ms, this.text);
}

/// 회화 턴의 녹음(서버) — 베트남어앱 `dialogue_audio.dart` 를 옮김(2026-12-03).
/// 목록 `GET https://auth.talkverse.uk/art/fa/audio/manifest` → items[{episode,turn,voice(m|f = 학습자 성별 판),key,ms,text}], 파일 = base + key.
/// 켤 때 기기에 받아 둔 목록을 먼저 읽고 뒤에서 새 목록을 받는다 — 서버에 음성을 올리거나 바꾸면(key 의 ?v= 지문) 새 빌드 없이 따라간다.
/// 녹음이 없거나, 녹음한 글이 지금 대사와 다르거나, 재생에 실패하면 기기 음성([TtsService])으로 읽는다.
class DialogueAudio {
  DialogueAudio._();
  static final DialogueAudio instance = DialogueAudio._();

  static const manifestUrl = 'https://auth.talkverse.uk/art/fa/audio/manifest';
  String _base = 'https://auth.talkverse.uk/art';
  Map<String, Map<int, Map<String, AudioLine>>> _idx = {}; // 편 → 턴 → 판(m|f)
  Map<String, (String, int)>? _phrase; // L0 문장(편 id 가 l0_ 로 시작) — 글자로 찾음
  AudioPlayer? _player;
  Completer<void>? _wait;
  int _gen = 0;

  /// 시작 때 한 번(기다리지 않아도 됨).
  Future<void> init() async {
    File? f;
    try {
      f = File('${await dataDir()}/audio_manifest.json');
      if (await f.exists()) apply(await f.readAsString());
    } catch (e) {
      debugPrint('DialogueAudio: 저장된 목록 읽기 실패 $e');
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse(manifestUrl));
      req.headers.set(HttpHeaders.userAgentHeader, 'talkverse-fa/0.1');
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return;
      final body = await res.transform(utf8.decoder).join();
      if (apply(body)) await f?.writeAsString(body, flush: true);
    } catch (e) {
      debugPrint('DialogueAudio: 목록 받기 실패 $e');
    } finally {
      client.close(force: true);
    }
  }

  /// 목록 글을 색인으로. 깨진 글이면 false(앞 색인을 그대로 둔다).
  bool apply(String body) {
    try {
      final j = json.decode(body) as Map<String, dynamic>;
      final idx = <String, Map<int, Map<String, AudioLine>>>{};
      for (final it in (j['items'] as List? ?? const [])) {
        final m = it as Map<String, dynamic>;
        final ep = m['episode'], turn = m['turn'], voice = m['voice'], key = m['key'];
        if (ep is! String || turn is! int || voice is! String || key is! String) continue;
        idx.putIfAbsent(ep, () => {}).putIfAbsent(turn, () => {})[voice] = AudioLine(key, (m['ms'] as num?)?.toInt() ?? 0, '${m['text'] ?? ''}');
      }
      _base = (j['base'] as String? ?? _base).replaceAll(RegExp(r'/$'), '');
      _idx = idx;
      _phrase = null;
      return true;
    } catch (e) {
      debugPrint('DialogueAudio: 목록 해석 실패 $e');
      return false;
    }
  }

  static String get _ver => LearnerPrefs.isFemale ? 'f' : 'm';
  AudioLine? line(String episode, int turn) => _idx[episode]?[turn]?[_ver];

  static String _n(String s) => s.replaceAll(RegExp(r'\([^)]*\)'), '').replaceAll(RegExp(r'[^\p{L}\p{N}{}_]+', unicode: true), '');

  /// 녹음한 글과 지금 대사가 같은가 — 구두점·공백은 무시, 대사의 {name} 자리는 녹음의 어떤 이름과도 맞는다.
  static bool sameText(String rec, String script) {
    final parts = script.split(RegExp(r'\{[a-z_]+\}')).map(_n).toList();
    final r = _n(rec);
    if (r.isEmpty) return false;
    if (parts.length == 1) return r == parts[0];
    if (!r.startsWith(parts.first) || !r.endsWith(parts.last)) return false;
    var at = parts.first.length;
    for (final p in parts.sublist(1, parts.length - 1)) {
      final i = r.indexOf(p, at);
      if (i < 0) return false;
      at = i + p.length;
    }
    return at <= r.length - parts.last.length;
  }

  /// L0 문장처럼 편·턴 없이 글자로 찾는 녹음(서버 목록의 편 id 가 `l0_` 로 시작).
  (String, int)? phrase(String fa) {
    final p = _phrase ??= {
      for (final e in _idx.entries)
        if (e.key.startsWith('l0_'))
          for (final t in e.value.entries)
            if (t.value[_ver] != null) '$_ver:${_n(t.value[_ver]!.text)}': (e.key, t.key),
    };
    return p['$_ver:${_n(fa)}'];
  }

  /// 녹음을 끝까지 재생한다. 녹음이 없거나 실패하면 false(부르는 쪽이 기기 음성으로 넘긴다).
  Future<bool> play(String episode, int turn) async {
    final l = line(episode, turn);
    if (l == null) return false;
    await TtsService.instance.stop(); // 이 안에서 앞 녹음도 멈춘다(_gen 이 올라감)
    final my = ++_gen;
    try {
      final p = _player ??= AudioPlayer();
      final done = _wait = Completer<void>();
      final sub = p.onPlayerComplete.listen((_) {
        if (!done.isCompleted) done.complete();
      });
      try {
        await p.play(UrlSource('$_base/${l.key}')).timeout(const Duration(seconds: 12));
        if (my != _gen) return true;
        await done.future.timeout(Duration(milliseconds: l.ms + 6000), onTimeout: () {});
      } finally {
        await sub.cancel();
      }
      return true;
    } catch (e) {
      debugPrint('DialogueAudio: 재생 실패 $episode/$turn $e');
      return false;
    }
  }

  /// [TtsService.stop] 이 부른다 — 화면들이 기기 음성을 멈출 때 녹음도 같이 멈춘다.
  Future<void> stop() async {
    _gen++;
    final w = _wait;
    if (w != null && !w.isCompleted) w.complete();
    try {
      await _player?.stop();
    } catch (_) {}
  }
}

/// 회화 한 줄 듣기: 녹음이 있고 글이 지금 대사(입말 줄 또는 본문)와 같으면 녹음을 끝까지, 아니면 false.
Future<bool> playTurnAudio(Dialogue d, DialogueTurn t) async {
  final l = DialogueAudio.instance.line(d.id, t.num);
  if (l == null) return false;
  if (!DialogueAudio.sameText(l.text, t.gloss) && !DialogueAudio.sameText(l.text, t.tl)) return false;
  return DialogueAudio.instance.play(d.id, t.num);
}

/// 줄 옆 「듣기」 단추용 — 녹음, 없으면 기기 음성.
Future<void> speakTurn(Dialogue d, DialogueTurn t) async {
  if (await playTurnAudio(d, t)) return;
  await TtsService.instance.speakAs(t.tl.replaceAll(RegExp(r'\([^)]*\)'), '').replaceAll(RegExp(r'\{[a-z_]+\}'), ''), gender: d.voiceGender(t.speaker));
}

/// 문장 카드·문장 말하기·청크 검색의 듣기 — 그 편의 녹음이 있고 글이 화면과 같으면 녹음, 아니면 기기 음성(12-29).
Future<void> speakSaved(String? episode, int num, String text, {required String gender}) async {
  await TtsService.instance.stop(); // 앞 녹음도 같이 멈춘다
  final l = episode == null ? null : DialogueAudio.instance.line(episode, num);
  final d = episode == null ? null : DialogueService.instance.byId(episode);
  final t = d?.turns.where((x) => x.num == num).firstOrNull;
  // 화면의 글이 녹음한 글과 같거나, 그 녹음을 쓰는 본문 줄이면 녹음을 튼다
  if (l != null && DialogueAudio.sameText(l.text, text) && await DialogueAudio.instance.play(episode!, num)) return;
  if (d != null && t != null && DialogueAudio.sameText(LearnerPrefs.fill(t.tl), LearnerPrefs.fill(text)) && await playTurnAudio(d, t)) return;
  await TtsService.instance.speakAs(text, gender: gender);
}

/// 낱말·짧은 문장 듣기 — 서버에 그 글의 녹음이 있으면 그것, 없으면 기기 음성.
Future<void> speakPhrase(String fa, {required String gender}) async {
  final hit = DialogueAudio.instance.phrase(fa);
  if (hit != null && await DialogueAudio.instance.play(hit.$1, hit.$2)) return;
  await TtsService.instance.speakAs(fa, gender: gender);
}
