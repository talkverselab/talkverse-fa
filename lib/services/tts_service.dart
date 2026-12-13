import 'package:flutter/material.dart' show ScaffoldMessengerState, GlobalKey, SnackBar, Text;
import 'dialogue_audio.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../core/platform.dart';
import '../core/l10n.dart';

/// flutter_tts 기반 — 시스템 fa-IR voice 사용.
///
/// 화자별 음성: 기기에 남/여 es 보이스가 있으면 voice 전환,
/// 없으면 피치(남 0.72 / 여 1.12)로 구분한다.
class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  static const String locale = 'fa-IR';

  /// 앱 맨 바깥 ScaffoldMessenger — 목소리가 없을 때 어느 화면에서든 한 줄 안내(외부 리뷰 12-13).
  static final messenger = GlobalKey<ScaffoldMessengerState>();
  bool? _hasVoice;
  bool _told = false;

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  String? _speaking;

  Map<String, String>? _maleVoice;
  Map<String, String>? _femaleVoice;
  bool _voicesScanned = false;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    if (isIOS) {
      // 무음 스위치가 켜져 있어도 재생되게, 다른 앱 소리는 잠시 줄이게
      await _tts.setSharedInstance(true);
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [
          IosTextToSpeechAudioCategoryOptions.duckOthers,
          IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
        ],
        IosTextToSpeechAudioMode.spokenAudio,
      );
    }
    await _tts.setLanguage(locale);
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    _tts.setCompletionHandler(() => _speaking = null);
    _tts.setCancelHandler(() => _speaking = null);
    _tts.setErrorHandler((msg) => _speaking = null);
    try {
      final a = await _tts.isLanguageAvailable(locale);
      _hasVoice = a == true || a == 1;
    } catch (_) {
      _hasVoice = null; // 모름 — 안내하지 않는다
    }
    _initialized = true;
  }

  /// es 보이스 중 이름에 male/female 힌트가 있는 것을 1회 스캔.
  Future<void> _scanVoices() async {
    if (_voicesScanned) return;
    _voicesScanned = true;
    try {
      final voices = await _tts.getVoices;
      if (voices is! List) return;
      for (final v in voices) {
        if (v is! Map) continue;
        final name = (v['name'] ?? '').toString();
        final vLocale = (v['locale'] ?? '').toString();
        if (!vLocale.toLowerCase().startsWith('fa')) continue;
        final lower = name.toLowerCase();
        final voice = {'name': name, 'locale': vLocale};
        // 안드로이드는 이름에 male/female 이 들어 있고, iOS 는 gender 필드로 준다.
        final gender = (v['gender'] ?? '').toString().toLowerCase();
        final isFemale = gender == 'female' || lower.contains('female');
        final isMale = gender == 'male' ||
            (lower.contains('male') && !lower.contains('female'));
        if (_maleVoice == null && isMale) _maleVoice = voice;
        if (_femaleVoice == null && isFemale) _femaleVoice = voice;
      }
    } catch (_) {
      // 보이스 목록 실패 시 피치 폴백만 사용
    }
  }

  bool isSpeaking(String text) => _speaking == text;

  Future<void> speak(String text) => _speakWith(text, null, 1.0);

  /// 화자 성별에 맞춰 읽기. gender: 'male' | 'female'
  /// rate: 말 속도(기본 0.45) — 회화 재생 패널의 속도 칩이 바꾼다.
  Future<void> speakAs(String text, {required String gender, double? rate}) async {
    await _scanVoices();
    final male = gender == 'male';
    final voice = male ? _maleVoice : _femaleVoice;
    final pitch = voice != null ? 1.0 : (male ? 0.72 : 1.12);
    await _speakWith(text, voice, pitch, rate: rate);
  }

  Future<void> _speakWith(
      String text, Map<String, String>? voice, double pitch, {double? rate}) async {
    await _ensureInit();
    await _tts.stop();
    if (voice != null) {
      await _tts.setVoice(voice);
    } else {
      await _tts.setLanguage(locale);
    }
    await _tts.setPitch(pitch);
    await _tts.setSpeechRate(rate ?? 0.45);
    if (_hasVoice == false) {
      // 기기에 페르시아어 목소리가 없으면 아무 소리도 안 난다 — 조용히 넘기지 않고 한 번 알린다
      if (!_told) {
        _told = true;
        messenger.currentState?.showSnackBar(SnackBar(
            duration: const Duration(seconds: 6),
            content: Text(tr('이 기기에 페르시아어 음성이 없어 소리를 낼 수 없어요. 기기 설정의 「텍스트 음성 변환」에서 페르시아어 음성을 내려받아 주세요.'))));
      }
      return;
    }
    _speaking = text;
    await _tts.speak(text);
  }

  Future<void> stop() async {
    await DialogueAudio.instance.stop(); // 녹음(서버 음성)도 같이 멈춤
    await _tts.stop();
    _speaking = null;
  }
}
