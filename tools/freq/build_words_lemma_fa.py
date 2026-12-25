#!/usr/bin/env python3
"""절벽 단어표를 확정 구간(사용자 2026-12-02·12-03)으로 다시 만든다 — 기본형 순위표(로컬 `data/cliff_2026-11-03/full_lemma.csv`)의 1~1,317위.
구간: L0 1~41(R1) · L1 ~230(R2) · L2 ~400(R3) · L3 ~754(R4) · L4 ~1,317(EXT, 학습범위 밖). 누적 % 는 상위 2,000개 = 100%.
뜻·독음은 지금 표(assets/data/freq/lang_es_top.csv)에서 낱말로 찾고, 없는 것은 tools/freq/gloss_add_fa.tsv. 낱말은 지우지 않고 「제외 · 이유」로 표시(pos = x).
회화 보충 행(rank 3001~)은 새 표에 없는 낱말만 그대로 둔다.   python3 tools/freq/build_words_lemma_fa.py   (저장소 루트에서)"""
import csv
TOP = 'assets/data/freq/lang_es_top.csv'
HEAD = ['rank', 'word', 'pos', 'gender', 'ko', 'freq', 'cum_pct', 'region', 'cefr', 'rd']
ENDS = [(41, 'R1'), (230, 'R2'), (400, 'R3'), (754, 'R4'), (1317, 'EXT')]
rows = list(csv.DictReader(open('data/cliff_2026-11-03/full_lemma.csv', encoding='utf-8')))[:2000]
old = {}
for r in csv.DictReader(open(TOP, encoding='utf-8-sig')):
    old.setdefault(r['word'], r)
add = {a: (b, c) for a, b, c in (l.rstrip('\n').split('\t') for l in open('tools/freq/gloss_add_fa.tsv', encoding='utf-8') if l.strip())}
tot = sum(int(r['freq']) for r in rows)
out, cum = [], 0
for i, r in enumerate(rows[:ENDS[-1][0]]):
    rank, w = i + 1, {'تاختن': 'تازه'}.get(r['word'], r['word'])   # تازه(방금)가 «질주하다» 로 잘못 풀린 것
    cum += int(r['freq'])
    o = old.get(w, {})
    ko, rd = add.get(w, (o.get('ko', ''), o.get('rd', '')))
    excl = ko.startswith('제외')
    assert ko and (rd or excl), (rank, w)
    out.append([rank, w, 'x' if excl else o.get('pos', ''), '', ko, round(int(r['freq']) / tot * 100, 4), round(cum / tot * 100, 2), next(k for e, k in ENDS if rank <= e), '', rd])
top = {r[1] for r in out}
extra = [r for r in old.values() if int(r['rank']) > 3000 and r['word'] not in top]
HIDE = {l.strip() for f in ('hide_12plus_fa.txt', 'hide_names_fa.txt', 'hide_fragments_fa.txt') for l in open('tools/freq/' + f, encoding='utf-8') if l.strip() and not l.startswith('#')}  # 12+ 숨김
with open(TOP, 'w', encoding='utf-8', newline='') as f:
    w = csv.writer(f, lineterminator='\n')
    w.writerow(HEAD); w.writerows(r for r in out if r[1] not in HIDE); w.writerows([r[h] for h in HEAD] for r in extra if r['word'] not in HIDE)
print(len(out), '제외', sum(1 for r in out if r[2] == 'x'), '회화 보충', len(extra), {k: round(next(r[6] for r in out if r[0] == e), 1) for e, k in ENDS})
