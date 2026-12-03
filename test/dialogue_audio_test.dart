import 'package:flutter_test/flutter_test.dart';
import 'package:persian_universe/services/dialogue_audio.dart';

void main() {
  test('녹음 글과 대사 견주기 — 구두점·공백 무시, {name} 자리는 어떤 이름이든', () {
    expect(DialogueAudio.sameText('سلام، خوبی؟', 'سلام خوبی'), true);
    expect(DialogueAudio.sameText('سلام الکس، خوبی؟', 'سلام {name}، خوبی؟'), true);
    expect(DialogueAudio.sameText('سلام، خوبی؟', 'سلام، چطوری؟'), false);
    expect(DialogueAudio.sameText('', ''), false);
  });

  test('서버 목록을 색인으로 — 학습자 성별 판, L0 문장은 글자로 찾음', () {
    final a = DialogueAudio.instance;
    expect(a.apply('{"base":"https://x/art/","items":[{"episode":"r1_a","turn":2,"voice":"m","key":"audio/fa/r1_a/02_m.mp4?v=1","ms":900,"text":"سلام"},{"episode":"l0_day1","turn":3,"voice":"m","key":"k","ms":1,"text":"مرسی."}]}'), true);
    expect(a.line('r1_a', 2)?.key, 'audio/fa/r1_a/02_m.mp4?v=1');
    expect(a.line('r1_a', 1), null);
    expect(a.phrase('مرسی'), ('l0_day1', 3));
    expect(a.apply('깨진 글'), false);
    expect(a.line('r1_a', 2) != null, true);
  });
}
