#!/usr/bin/env python3
"""L0 문장마다 나오는 낱말·문법 조각 → assets/data/sentences/fa_l0_words.json (L0 묶음의 「새 단어」·「문법 한 장」).
문장을 기본형·접사로 풀어(tools/fa_morph.py) 절벽 단어표에 있는 것만 적는다. kind: w = 낱말, g = 문법 조각(접사·조사).
  ~/.venvs/fa/bin/python tools/review/l0_words_fa.py   (저장소 루트에서)"""
import csv, json, re, sys
sys.path.insert(0, 'tools'); sys.path.insert(0, 'tools/freq')
from fa_morph import analyse, words
import fa_lemma_merge as M
M.setup(M.load())
top = {}
for r in csv.DictReader(open('assets/data/freq/lang_es_top.csv', encoding='utf-8')):
    if r['rank'].isdigit() and int(r['rank']) <= 1317 and r['pos'] != 'x': top.setdefault(r['word'], r)
toks = lambda s: [y for w in words(re.sub(r'\{name\}', ' ', s)) for x in analyse(w) for y in (M.resolve(x) or [x])]
S = [s for x in json.load(open('assets/data/sentences/fa_l0_sentences.json', encoding='utf-8'))['sets'] for s in x['sentences']]
sent, gloss = {}, {}
for s in S:
    ws = []
    for x in toks(s['fa']):
        if x in top and x not in ws:
            ws.append(x); r = top[x]
            gloss[x] = {'ko': r['ko'], 'rd': r['rd'], 'kind': 'g' if r['pos'] == 'particle' or x.startswith('-') or x.endswith('-') else 'w'}
    sent[s['id']] = ws
json.dump({'_meta': 'L0 문장의 낱말·문법 조각 · tools/review/l0_words_fa.py', 'gloss': gloss, 'sentences': sent},
          open('assets/data/sentences/fa_l0_words.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0, sort_keys=True)
print(len(sent), len(gloss), sum(1 for g in gloss.values() if g['kind'] == 'g'))
