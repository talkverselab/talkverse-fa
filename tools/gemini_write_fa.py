#!/usr/bin/env python3
"""새 회화를 Gemini 가 쓴다 — 한 번에 한 편씩(사용자 2026-12-02 fa 창 「제미나이에는 한 다이얼로그씩 요청해」·「새 회화 작성 … 둘다」·「자동 모드」·「이름 그냥 정해서 진행해」).

  ~/.venvs/fa/bin/python tools/gemini_write_fa.py l1          → data/review/l1chat/e01~e20_prompt.md + plan.json(편마다 프롬프트 하나)
  GEMINI_CDP_PORT=9246 /usr/bin/python3 tools/gemini_write_fa.py l1 --send [편 번호…]   → 한 편씩 보내 e<NN>_gemini.md 로(번호를 주면 그 편만 새로, 옛 답은 _v<N>), 8줄·화자 순서 검사(틀리면 한 번 다시)
L1 = 챗으로 갈 수 있는 교두보: 짧은 채팅 8턴, 20편(소수언어 계획). 넣을 낱말 = L1 학습 낱말(42~230위) 가운데 L0 문장에서 아직 못 만난 것, 편당 3개(빈도 높은 것부터) — 참고로만 준다. 사용자 12-02 「레벨별 낱말폭을 벗어나는건 괜찮아 자연스러움이 더 중요해」.
A = 알렉스(الکس, 페르시아어를 배우는 외국인 — 나라를 밝히지 않음), B = 앱의 고정 인물. 앱에 넣을 때 الکس 는 {name} 으로 되돌린다. 힌디어앱 tools/gemini_write_hi.py 를 본뜸."""
import csv, json, os, re, subprocess, sys, time
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'data/review/l1chat'
L0E, L1E = 41, 230          # 절벽구간 확정(상위 2,000 기준)
B = {'s': 'سارا(사라, 여자)', 'n': 'نگار(네가르, 여자)', 'a': 'آرش(아라시, 남자)', 'r': 'رضا(레자, 남자)'}
# 사용자 12-02 「랜덤 챗방-> 언어교류앱으로 수정」: 랜덤 챗방 설정은 쓰지 않는다.
# (누가 어디서, 상황, B, 반전) — 상황과 반전이 겹치지 않게 편마다 하나씩
EP = [('언어교류 앱에서 처음 만난 사이', '서로 어디 사는지 묻는 첫인사', 's', '알고 보니 같은 동네, 같은 길에 살고 있었음'),
      ('언어교류 앱에서 처음 만난 사이', '늦은 밤 잠이 안 와서 뭐 하냐고 묻는 얘기', 'a', '둘이 같은 드라마를 보고 있었음'),
      ('언어교류 앱에서 처음 만난 사이', '가족 얘기', 'n', '「우리 집 아기」라고 한 것이 사실은 고양이였음'),
      ('언어교류 앱에서 처음 만난 사이', '오늘 하루가 어땠는지 묻는 얘기', 'r', 'B 가 오늘 처음으로 일을 시작한 날이었음'),
      ('언어교류 앱에서 처음 만난 사이', '자러 가기 전 내일 또 얘기하자는 인사', 's', 'B 가 내일 아침에 깨워 주겠다고 함'),
      ('언어교류 앱에서 서로 말을 가르쳐 주는 사이', '서로 이름을 묻다가', 'a', 'B 의 이름 뜻을 알고 A 가 놀람'),
      ('언어교류 앱에서 서로 말을 가르쳐 주는 사이', '페르시아어 낱말 하나의 뜻을 물어봄', 'n', 'A 가 방금 배운 낱말로 고맙다고 하자 B 가 크게 기뻐함'),
      ('언어교류 앱에서 서로 말을 가르쳐 주는 사이', '오늘 점심에 뭐 먹었는지 얘기', 'r', '둘이 오늘 똑같은 음식을 먹었음'),
      ('언어교류 앱에서 서로 말을 가르쳐 주는 사이', '좋아하는 노래 얘기', 's', '둘이 지금 같은 노래를 듣고 있었음'),
      ('언어교류 앱에서 서로 말을 가르쳐 주는 사이', '주말에 뭐 할지 얘기', 'a', 'B 가 이미 A 가 사는 도시에 와 있었음'),
      ('인스타그램 댓글·메시지로 알게 된 사이', 'B 가 올린 사진을 보고 A 가 말을 검', 'n', '사진 속 장소가 A 가 내일 가려던 곳이었음'),
      ('인스타그램 댓글·메시지로 알게 된 사이', 'B 가 만든 음식 사진 얘기', 'r', '사실 그 음식은 B 의 어머니가 만든 것이었음'),
      ('인스타그램 댓글·메시지로 알게 된 사이', 'A 가 처음 올린 페르시아어 글에 B 가 답함', 's', 'B 가 A 의 글을 친구들에게 보여 줬다고 함'),
      ('친구 사이 문자', '오늘 저녁에 볼 수 있냐고 묻는 약속 잡기', 'a', 'B 가 이미 A 의 집 앞에 와 있었음'),
      ('친구 사이 문자', '약속에 늦어서 미안하다고 하는 얘기', 'n', 'B 도 아직 집에서 나오지 않았음'),
      ('친구 사이 문자', 'A 가 아프다는 말에 B 가 걱정함', 'r', 'B 가 약과 차를 들고 문 앞에 와 있음'),
      ('친구 사이 문자', '어젯밤 같이 보기로 한 영화 얘기', 's', 'A 는 보다가 잠들어 결말을 모름 — B 가 결말을 말하지 않고 오늘 같이 다시 보자고 함'),
      ('친구 사이 문자', 'A 가 뭐 하냐고 인사하자 B(아라시)가 대뜸 A(알렉스)의 옷 사이즈와 좋아하는 색을 물어봄 — 묻는 쪽은 B, 대답하는 쪽은 A', 'a', '가게에 있던 B 가 A 의 생일 선물을 고르는 중이었음'),
      ('친구 사이 문자', '시험(일)이 끝난 B 에게 어땠냐고 묻는 얘기', 'n', '생각보다 아주 잘 돼서 B 가 저녁을 사겠다고 함'),
      ('친구 사이 문자', '지금 어디냐고 서로 묻는 얘기', 'r', '둘이 같은 가게 안, 서로 다른 자리에 앉아 있었음')]
LINE = re.compile(r'^\s*([AB])\s*[:：]\s*(.+)$')


def build():
    sys.path.insert(0, str(ROOT / 'tools')); sys.path.insert(0, str(ROOT / 'tools/freq'))
    from fa_morph import analyse, words
    import fa_lemma_merge as M
    M.setup(M.load())
    W = [r['word'] for r in csv.DictReader(open(ROOT / 'data/cliff_2026-11-03/full_lemma.csv', encoding='utf-8'))]
    rank = {w: i + 1 for i, w in enumerate(W)}
    meta = {r['word']: r['ko'] for r in csv.DictReader(open(ROOT / 'assets/data/freq/lang_es_top.csv', encoding='utf-8-sig')) if int(r['rank']) <= 1500}
    S = [s for x in json.load(open(ROOT / 'assets/data/sentences/fa_l0_sentences.json', encoding='utf-8'))['sets'] for s in x['sentences']]
    seen = {rank.get(y) for s in S for w in words(s['fa']) for x in analyse(w) for y in (M.resolve(x) or [x])}
    aff = lambda w: w.startswith('-') or w.endswith('-')
    new = [r for r in range(L0E + 1, L1E + 1) if r not in seen and not aff(W[r - 1]) and W[r - 1] in meta and len(W[r - 1]) > 1]
    n = len(EP); take = new[:n * 3]
    OUT.mkdir(parents=True, exist_ok=True); plan = []
    for k, (who, sit, b, twist) in enumerate(EP):
        ws = take[k::n]
        wl = ', '.join(f'{W[r - 1]}({meta[W[r - 1]]})' for r in ws)
        (OUT / f'e{k + 1:02d}_prompt.md').write_text(f'''페르시아어 학습 앱에 넣을 채팅 대화 한 편을 써 주세요.
페르시아어를 배우는 외국인 남자 الکس(알렉스, A)와 테헤란 사람 {B[b]}(B)이 {who}로 주고받는 글입니다. 상황: {sit}.
정확히 8줄(A·B 번갈아, A 로 시작), 한 줄은 짧게. 테헤란 젊은 사람들이 메신저에 실제로 쓰는 쉬운 입말(페르시아 글자, 핑글리시 아님)로, 서로 تو 로 부릅니다. 초급 첫 단계라 어려운 낱말과 긴 문장은 피하고, 뜻이 분명한 문장만 씁니다. 글로 주고받는 채팅이라 얼굴·목소리 얘기는 넣지 않습니다. می‌ 같은 반띄어쓰기는 지켜 주세요.
반전: {twist}. 이 일이 대화 안에서 실제로 일어나고 앞뒤가 맞게 써 주세요. 12세 이용가입니다.
가장 중요한 것은 자연스러움입니다. 테헤란 사람이 읽고 어색한 줄이 하나도 없어야 합니다. 아래 낱말은 참고일 뿐이니, 자연스럽게 들어갈 때만 쓰고 억지로 넣지 마세요(하나도 안 써도 됩니다): {wl}
표 없이 아래 형식 그대로, 다른 설명은 붙이지 말아 주세요. 둘째 칸은 같은 문장을 표준 글말 철자로 적은 것입니다(뜻과 말투는 그대로, تو 를 شما 로 바꾸지 않습니다).

## 제목(한국어)
반전: 한 줄
A: 입말 | 글말 | 한국어
B: 입말 | 글말 | 한국어
''', encoding='utf-8')
        plan.append({'ep': k + 1, 'who': who, 'situation': sit, 'b': b, 'twist': twist, 'words': [[r, W[r - 1], meta[W[r - 1]]] for r in ws]})
    (OUT / 'plan.json').write_text(json.dumps({'l1': [L0E + 1, L1E], 'to_meet': len(new), 'planned': len(take), 'episodes': plan}, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(f'프롬프트 {n}편 · 넣을 L1 낱말 {len(take)}/{len(new)}')


def check(p):
    """문제 없으면 '' — 8줄, A 로 시작해 번갈아, 줄마다 세 칸."""
    if not p.exists(): return '답 없음'
    ms = [m for m in map(LINE.match, p.read_text(encoding='utf-8').split('\n')) if m]
    if len(ms) != 8: return f'{len(ms)}줄'
    if [m.group(1) for m in ms] != list('ABABABAB'): return '화자 순서'
    return '' if all(len(m.group(2).split('|')) >= 3 for m in ms) else '칸 수'


def send():
    if not os.environ.get('GEMINI_CDP_PORT'): sys.exit('GEMINI_CDP_PORT 없음')
    env = {**os.environ, 'GEMINI_ANY': '1'}
    only = [int(x) for x in sys.argv[3:] if x.isdigit()]
    for k in (only or range(1, len(EP) + 1)):
        dst = OUT / f'e{k:02d}_gemini.md'
        if k in only and dst.exists():
            dst.rename(OUT / f'e{k:02d}_gemini_v{len(list(OUT.glob(f"e{k:02d}_gemini_v*.md"))) + 1}.md')
        if not check(dst): print(f'e{k:02d} 이미 있음'); continue
        for t in (1, 2):
            r = subprocess.run(['/usr/bin/python3', 'tools/gemini_send.py', str(OUT / f'e{k:02d}_prompt.md'), str(dst)], cwd=ROOT, env=env, capture_output=True, text=True)
            last = (r.stdout.strip().splitlines() or [r.stderr.strip()[-100:]])[-1]
            bad = check(dst) if last.startswith('OK') else last[:60]
            print(f'e{k:02d} try{t}: {bad or "OK"}', flush=True)
            if last.startswith(('LOGGEDOUT', 'BLOCKED', 'BADMODEL')): sys.exit('멈춤 — ' + last)
            time.sleep(20)
            if not bad: break


if __name__ == '__main__':
    if sys.argv[1:2] != ['l1']: sys.exit(__doc__)
    send() if '--send' in sys.argv else build()
