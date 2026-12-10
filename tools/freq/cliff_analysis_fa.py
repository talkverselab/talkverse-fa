import csv, glob, json, os, re, sys
R = '/Users/talkverse/talkverse/fa'
sys.path.insert(0, R + '/tools'); sys.path.insert(0, '/Users/talkverse/talkverse/vi/tools/freq')
from fa_morph import analyse, words
from cliff_levels import levels
sys.path.insert(0, R + '/tools/freq')
import fa_lemma_merge as M
M.setup(M.load())
INFO = json.load(open(R + '/data/cliff_2026-11-03/full_lemma.json', encoding='utf-8'))
rows = list(csv.DictReader(open(R + '/data/cliff_2026-11-03/full_lemma.csv', encoding='utf-8')))
W = [r['word'] for r in rows]; F = [int(r['freq']) for r in rows]
TOT = sum(F); f = F
LV = levels(f)
meta = {r['word']: (r['rd'], r['ko']) for r in csv.DictReader(open(R + '/assets/data/freq/lang_es_top.csv', encoding='utf-8-sig')) if int(r['rank']) <= 1500}
rank = {}
for i, w in enumerate(W, 1): rank.setdefault(w, i)
# 회화: 입말 본문(tl_col)을 빈도표와 같은 방식(원형 + 접사 토큰)으로 쪼갠다
turns = []
for fn in sorted(glob.glob(R + '/assets/data/dialogues/R*/*/*.json')):
    d = json.load(open(fn, encoding='utf-8'))
    for t in d['turns']:
        toks = [y for w in words(re.sub(r'\{name\}', ' ', t['tl_col'])) for x in analyse(w) for y in (M.resolve(x) or [x])]
        if toks: turns.append((d['region'], [rank.get(x, 99999) for x in toks], toks))
allr = [r for _, rs, _ in turns for r in rs]
seen = {r for r in allr}
out, prev = [], 0
for name, end in LV:
    share = sum(F[prev:end]) / TOT * 100
    out.append(dict(level=name, **{'from': prev + 1}, to=end, words=end - prev, share=round(share, 2), cum=round(sum(F[:end]) / TOT * 100, 2), per100=round(share / (end - prev) * 100, 2),
                    known=round(sum(r <= end for r in allr) / len(allr) * 100, 1), lines=round(sum(all(r <= end for r in rs) for _, rs, _ in turns) / len(turns) * 100, 1),
                    held=round(sum(1 for k in range(prev + 1, end + 1) if k in seen) / (end - prev) * 100, 1),
                    list=[[k, W[k - 1], *meta.get(W[k - 1], ('', ''))] for k in range(prev + 1, end + 1)]))
    prev = end
byreg = {g: [round(sum(r <= e for r in [x for gg, rs, _ in turns if gg == g for x in rs]) / len([x for gg, rs, _ in turns if gg == g for x in rs]) * 100, 1) for _, e in LV] for g in ('R1', 'R2', 'R3')}
miss = {}
for _, rs, ts in turns:
    for r, t in zip(rs, ts):
        if r > LV[-1][1]: miss[t] = miss.get(t, 0) + 1
res = dict(info={k: v for k, v in INFO.items() if not k.endswith('top')}, dropped=[w for w, _ in INFO['dropped_top'] if len(w) > 2][:14], total=TOT, top2500=0, levels=out, turns=len(turns), tokens=len(allr), byreg=byreg, F=F[:6000],
           beyond=dict(known=100.0, n=len(miss), top=sorted(miss.items(), key=lambda x: -x[1])[:40], in2500=round(sum(r <= 99998 for r in allr) / len(allr) * 100, 1)))
json.dump(res, open(R + '/data/cliff_2026-11-03/res.json', 'w', encoding='utf-8'), ensure_ascii=False)
for o in out: print({k: v for k, v in o.items() if k != 'list'})
print(byreg, len(turns), len(allr), res['beyond']['in2500'], res['beyond']['top'][:25], res['top2500'])
print([(o['level'], sum(1 for x in o['list'] if not x[3])) for o in out])
