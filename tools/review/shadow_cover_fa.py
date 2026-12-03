#!/usr/bin/env python3
"""새 회화(밑글 또는 저장본)의 절벽구간 커버률 — 구간 낱말(기본형) 중 회화에 나온 수.
  ~/.venvs/fa/bin/python tools/review/shadow_cover_fa.py [draft|final] [--miss]   → 표 + data/review/shadow/cover.json"""
import csv, glob, json, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools')); sys.path.insert(0, str(ROOT / 'tools/freq'))
from fa_morph import analyse, words
import fa_lemma_merge as M
M.setup(M.load())
BAND = [('L0A', 1, 32), ('L0B', 33, 41), ('L1', 42, 230), ('L2', 231, 400), ('L3', 401, 754)]
W = [r['word'] for r in csv.DictReader(open(ROOT / 'data/cliff_2026-11-03/full_lemma.csv', encoding='utf-8'))]
rank = {w: i + 1 for i, w in enumerate(W)}
src = next((a for a in sys.argv[1:] if not a.startswith('-')), 'draft')
fs = sorted(glob.glob(str(ROOT / f'data/review/shadow/{src}/*.json')))
seen = set()
for f in fs:
    for l in json.load(open(f, encoding='utf-8'))['lines']:
        for w in words(l['fa'].replace('[', '').replace(']', '')):
            for x in analyse(w):
                for y in (M.resolve(x) or [x]): seen.add(rank.get(y))
rows = []
for name, a, b in BAND:
    got = sum(r in seen for r in range(a, b + 1)); n = b - a + 1
    rows.append({'band': name, 'words': n, 'seen': got, 'pct': round(got * 100 / n, 1)})
    print(f'{name}\t{n}\t{got}\t{got * 100 / n:.1f}%')
    if '--miss' in sys.argv: print('   안 나온 것:', ' '.join(W[r - 1] for r in range(a, b + 1) if r not in seen))
(ROOT / 'data/review/shadow/cover.json').write_text(json.dumps({'source': src, 'episodes': len(fs), 'bands': rows}, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
print('편 수', len(fs))
