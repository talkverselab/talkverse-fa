#!/usr/bin/env python3
"""화면 문구 전부 다시 옮기기(12-03 밤 「메뉴전부다시」) — 옛 번역·다른 앱 번역을 끌어오지 않고 구간 파일만 모아 검사한다.
  python3 tools/i18n/tr_all.py show 0 100
  python3 tools/i18n/tr_all.py check de      # data/i18n/tr_in2/de/<시작번호>.json(100개씩 번역 목록) → data/i18n/tr/de.json"""
import json, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
L = json.loads((ROOT / 'data/i18n/ui_list.json').read_text(encoding='utf-8'))
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]'); PH = re.compile(r'\{\d+\}'); CTX = re.compile(r'^[가-힣A-Za-z]{1,8}@')
if sys.argv[1] == 'show':
    a, b = int(sys.argv[2]), int(sys.argv[3])
    for i in range(a, min(b, len(L))): print(f'{i}\t' + L[i].replace('\n', '\\n'))
    sys.exit(0)
code = sys.argv[2]; out = [None] * len(L); errs = []
for a in range(0, len(L), 100):
    p = ROOT / f'data/i18n/tr_in2/{code}/{a}.json'; want = min(100, len(L) - a)
    if not p.exists(): errs.append(f'{a}.json 없음'); continue
    xs = json.loads(p.read_text(encoding='utf-8'))
    if not isinstance(xs, list) or len(xs) != want: errs.append(f'{a}.json: 길이 {len(xs) if isinstance(xs, list) else "?"} (있어야 할 수 {want})'); continue
    for i, v in enumerate(xs): out[a + i] = v
for i, k in enumerate(L):
    v = out[i]
    if v is None: continue
    if not isinstance(v, str): errs.append(f'{i}: 문자열 아님'); continue
    if v and HAN.search(v): errs.append(f'{i}: 한글 남음 — {v[:40]}')
    if v and CTX.match(k) and '@' in v: errs.append(f'{i}: @ 남음 — {v[:40]}')
    if v and sorted(PH.findall(k)) != sorted(PH.findall(v)): errs.append(f'{i}: 자리표 다름 — {k[:30]} → {v[:30]}')
    if v and k.count('\n') != v.count('\n'): errs.append(f'{i}: 줄바꿈 수 다름 — {k[:30]!r}')
if errs:
    print('\n'.join(errs[:80])); print(f'어긋남 {len(errs)}개'); sys.exit(1)
(ROOT / f'data/i18n/tr/{code}.json').write_text(json.dumps({'s': dict(zip(L, out))}, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
print(f'OK {code}: 번역 {sum(1 for v in out if v)} · 빈 값 {sum(1 for v in out if not v)} · 모두 {len(L)}')
