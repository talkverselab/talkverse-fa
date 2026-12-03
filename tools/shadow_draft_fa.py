#!/usr/bin/env python3
"""Claude 가 쓴 밑글(글 파일)을 편마다 JSON 으로 나눈다.
  python3 tools/shadow_draft_fa.py data/review/shadow/draft_src/<파일>.txt   → data/review/shadow/draft/<편id>.json
글 형식: 「# 편id | 제목 | 반전」, 「A: 입말 | 글말 | 한국어」, 「K: 핵심 표현 | 쉬운 풀이 | 한국어 뜻」. 입말의 핵심 표현은 대괄호."""
import json, sys
from pathlib import Path
OUT = Path(__file__).resolve().parents[1] / 'data/review/shadow/draft'
N = {'l1': (8, 3), 'l2': (12, 5)}
ep = None; eps = []
for row in Path(sys.argv[1]).read_text(encoding='utf-8').split('\n'):
    row = row.strip()
    if not row: continue
    c = [x.strip() for x in row[2:].split('|')]
    if row[0] == '#': ep = {'id': c[0], 'title': c[1], 'twist': c[2], 'lines': [], 'keys': []}; eps.append(ep)
    elif row[0] in 'AB': assert len(c) == 3, row; ep['lines'].append({'sp': row[0], 'fa': c[0], 'lit': c[1], 'ko': c[2]})
    elif row[0] == 'K': assert len(c) == 3, row; ep['keys'].append({'fa': c[0], 'exp': c[1], 'ko': c[2]})
    else: sys.exit('모르는 줄: ' + row)
for e in eps:
    n, k = N[e['id'][:2]]
    assert len(e['lines']) == n and ''.join(l['sp'] for l in e['lines']) == 'AB' * (n // 2), e['id']
    assert len(e['keys']) == k, (e['id'], len(e['keys']))
    for x in e['keys']: assert any('[' + x['fa'] + ']' in l['fa'] for l in e['lines']), (e['id'], x['fa'])
    (OUT / (e['id'] + '.json')).write_text(json.dumps(e, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
print(len(eps), '편')
