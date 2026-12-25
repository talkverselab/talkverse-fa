#!/usr/bin/env python3
"""회화 줄의 낱말 → 기본형 표 assets/data/vocab/turn_lemmas.json (회화 화면의 낱말 줄·「누적 단어 포함」).
줄(입말)의 낱말마다 기본형을 찾아(tools/fa_morph.py) 단어표(절벽 단어·새 낱말 표)에 있는 것만 [표면형, 기본형] 으로 적는다.
  ~/.venvs/fa/bin/python tools/freq/build_turn_lemmas_fa.py   (저장소 루트에서)"""
import csv, glob, json, re, sys
sys.path.insert(0, 'tools'); sys.path.insert(0, 'tools/freq')
from fa_morph import analyse
import fa_lemma_merge as M
M.setup(M.load())
known = {}
for r in csv.DictReader(open('assets/data/freq/lang_es_top.csv', encoding='utf-8')):
    if r['pos'] not in ('x', 'particle') and not r['ko'].startswith('제외'): known.setdefault(r['word'], 1)
for w in json.load(open('assets/data/vocab/episode_words.json', encoding='utf-8'))['words']: known.setdefault(w, 1)
for t in json.load(open('assets/data/vocab/travel_words.json', encoding='utf-8'))['themes']:
    for s in t['sections']:
        for x in s['words']: known.setdefault(x['tx'].strip(), 1)
WORD = re.compile(r'(?:(?![،؛؟])[؀-ۿ‌])+')   # 앱 TappablePersianText 와 같은 낱말 자르기
# 기본형 풀이가 틀리는 입말 꼴 → 맞는 기본형
FIX = {'تازه': 'تازه', 'جون': 'جون', 'کاری': 'کار', 'کارم': 'کار', 'خوابم': 'خواب', 'پیدات': 'پیدا', 'بیارم': 'آوردن', 'بیارید': 'آوردن', 'میارید': 'آوردن', 'میارم': 'آوردن', 'می‌گذره': 'گذشتن', 'ببندش': 'بستن',
       'باهام': 'با', 'باهات': 'با', 'باهاش': 'با', 'باهاتون': 'با', 'برمی‌گردیم': 'برگشتن'}
def base(w):
    if w.startswith('بابا'): return 'بابا'   # بابام(우리 아빠)이 باب 으로 잘못 풀린다
    if w in FIX: return FIX[w]
    for x in analyse(w):
        for y in (M.resolve(x) or [x]):
            if y in known and not y.startswith('-') and not y.endswith('-'): return y
    return None
# 문장을 보고 바로잡은 연결(편 → 줄 → 낱말 → 기본형, null = 잇지 않음). 기본형 풀이로는 못 가리는 것(تو 너/안에, بدون ~없이/알다)
OVER = json.load(open('tools/freq/turn_lemma_fix_fa.json', encoding='utf-8'))
out, n = {}, 0
for f in sorted(glob.glob('assets/data/dialogues/R[0-4]/*/*.json')):
    d = json.load(open(f, encoding='utf-8')); ep = {}
    for t in d['turns']:
        text = re.sub(r'\{[a-z_]+\}', ' ', t.get('tl_col') or t['tl']); pairs, seen = [], set()
        for w in WORD.findall(text):
            o = OVER.get(d['id'], {}).get(str(t['num']), {})
            b = o[w] if w in o else base(w)
            if b and w in o: assert b in known, (d['id'], t['num'], w, b)
            if b and w not in seen: seen.add(w); pairs.append([w, b])
        if pairs: ep[str(t['num'])] = pairs; n += len(pairs)
    out[d['id']] = ep
json.dump({'_meta': '회화 줄의 낱말 → 기본형 · tools/freq/build_turn_lemmas_fa.py', 'turns': out}, open('assets/data/vocab/turn_lemmas.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'), sort_keys=True)
print(len(out), '편', n, '낱말')
