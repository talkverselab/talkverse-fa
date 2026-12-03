#!/usr/bin/env python3
"""뜻풀이 번역 묶음 — 번역 원본을 250문장 묶음으로 나누고, 번역 원고를 검사한다.

  python3 tools/i18n/content_chunk.py split                 # content_src/<갈래>.json → content_chunks/<갈래>_<nn>.json
  python3 tools/i18n/content_chunk.py join <코드> <묶음> <번역목록.json>   # 번호순 번역 목록(list) → content_tr/<코드>/<묶음>.json
  python3 tools/i18n/content_chunk.py check <코드> [묶음]   # 키 집합·자리표·한글 남음
"""
import json, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
I = ROOT / 'data/i18n'
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]'); PH = re.compile(r'\{[^{}]*\}')
N = 250


def phk(x):   # {낱말|번호} 색칠 표시는 안의 낱말이 번역되므로 번호만 견준다
    return '|' + x.rsplit('|', 1)[1] if '|' in x else x


def split():
    (I / 'content_chunks').mkdir(exist_ok=True)
    for p in sorted((I / 'content_src').glob('*.json')):
        rows = json.loads(p.read_text(encoding='utf-8'))
        for i in range(0, len(rows), N):
            f = I / 'content_chunks' / f'{p.stem}_{i // N:02d}.json'
            f.write_text(json.dumps(rows[i:i + N], ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
            print(f.name, len(rows[i:i + N]))


def join(code, name, src):
    rows = json.loads((I / 'content_chunks' / f'{name}.json').read_text(encoding='utf-8'))
    tr = json.loads(Path(src).read_text(encoding='utf-8'))
    if len(tr) != len(rows): sys.exit(f'수가 다름: 원본 {len(rows)} · 번역 {len(tr)}')
    d = I / 'content_tr' / code; d.mkdir(parents=True, exist_ok=True)
    (d / f'{name}.json').write_text(json.dumps({r['ko']: t for r, t in zip(rows, tr)}, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
    check(code, name)


def check(code, only=None):
    bad = 0
    for p in sorted((I / 'content_chunks').glob('*.json')):
        if only and p.stem != only: continue
        f = I / 'content_tr' / code / p.name
        if not f.exists(): print(f'없음 {p.stem}'); bad += 1; continue
        rows = json.loads(p.read_text(encoding='utf-8')); tr = json.loads(f.read_text(encoding='utf-8'))
        errs = []
        if set(tr) != {r['ko'] for r in rows}: errs.append(f'키 집합이 다름(빠짐 {len({r["ko"] for r in rows} - set(tr))} · 남음 {len(set(tr) - {r["ko"] for r in rows})})')
        for i, r in enumerate(rows):
            v = tr.get(r['ko'])
            if not v: continue
            if HAN.search(v if '|' not in v else v): errs.append(f'{i}: 한글 남음 — {v[:40]}')
            if HAN.search(PH.sub('', v)) is None and sorted(map(phk, PH.findall(r['ko']))) != sorted(map(phk, PH.findall(v))): errs.append(f'{i}: 자리표 다름 — {v[:40]}')
        empty = sum(1 for v in tr.values() if not v)
        print(('OK ' if not errs else 'NG ') + f'{code}/{p.stem}: {len(tr) - empty} · 빈 값 {empty}')
        for e in errs[:15]: print('   ', e)
        bad += bool(errs)
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    a = sys.argv[1:]
    if a[:1] == ['split']: split()
    elif a[:1] == ['join']: join(*a[1:4])
    elif a[:1] == ['check']: check(a[1], a[2] if len(a) > 2 else None)
    else: sys.exit(__doc__)
