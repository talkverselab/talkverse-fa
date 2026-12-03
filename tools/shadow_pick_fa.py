#!/usr/bin/env python3
"""젬마 변형을 검토해 고른 본문(글 파일)을 편마다 JSON 으로 — 핵심 표현은 밑글 것을 잇는다.
  python3 tools/shadow_pick_fa.py data/review/shadow/pick_src/<파일>.txt   → data/review/shadow/picked/<편id>.json(Gemini 검수 전)
글 형식: 「# 편id」, 「A: 입말 | 글말 | 한국어 | 출처」. 출처 G = 젬마 그대로 · GC = 젬마를 Claude 가 고침 · D = 밑글(쓸 변형 없음)."""
import json, sys
from pathlib import Path
R = Path(__file__).resolve().parents[1] / 'data/review/shadow'
SRC = {'G': 'gemma', 'GC': 'gemma+claude', 'D': 'draft'}
eps = []; ep = None
for row in Path(sys.argv[1]).read_text(encoding='utf-8').split('\n'):
    row = row.strip()
    if not row: continue
    if row[0] == '#':
        d = json.loads((R / 'draft' / (row[1:].strip() + '.json')).read_text(encoding='utf-8'))
        ep = {**d, 'lines': []}; ep['_n'] = len(d['lines']); eps.append(ep); continue
    c = [x.strip() for x in row[2:].split('|')]; assert len(c) == 4 and c[3] in SRC, row
    ep['lines'].append({'sp': row[0], 'fa': c[0], 'lit': c[1], 'ko': c[2], 'src': SRC[c[3]]})
(R / 'picked').mkdir(exist_ok=True); tot = {}
for e in eps:
    n = e.pop('_n'); assert len(e['lines']) == n and ''.join(l['sp'] for l in e['lines']) == 'AB' * (n // 2), e['id']
    for x in e['keys']: assert any('[' + x['fa'] + ']' in l['fa'] for l in e['lines']), (e['id'], x['fa'])
    for l in e['lines']: tot[l['src']] = tot.get(l['src'], 0) + 1
    (R / 'picked' / (e['id'] + '.json')).write_text(json.dumps(e, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
print(len(eps), '편', tot)
