#!/usr/bin/env python3
"""화면 문구 번역 보조 — 번호로 보여 주고(show), 구간 파일을 모아 검사한다(check). 지침 data/i18n/TRANSLATE_BRIEF.md.
  python3 tools/i18n/tr_chunk.py show 0 100
  python3 tools/i18n/tr_chunk.py check de [--seed data/i18n/seed/en.json]   # seed = 이미 있는 번역(있으면 그것을 씀)"""
import glob, json, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
L = json.loads((ROOT / 'data/i18n/ui_list.json').read_text(encoding='utf-8'))
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]'); PH = re.compile(r'\{\d+\}')
if sys.argv[1] == 'show':
    a, b = int(sys.argv[2]), int(sys.argv[3])
    for i in range(a, min(b, len(L))): print(f'{i}\t' + L[i].replace('\n', '\\n'))
else:
    code = sys.argv[2]; out = [None] * len(L); errs = []
    ok = lambda k, v: isinstance(v, str) and v and not HAN.search(v) and sorted(PH.findall(k)) == sorted(PH.findall(v))
    # 이미 있는 번역: ① --seed 파일(옛 사전) ② 베트남어앱 번역 원고에서 문구가 같은 것(uk 12-03: 같은 문구는 다시 번역하지 않는다)
    seed = {}
    vi = ROOT.parent / f'vi/data/i18n/tr/{code}.json'
    if vi.exists():
        d = json.loads(vi.read_text(encoding='utf-8')); seed.update(d.get('t', {})); seed.update(d.get('s', {}))
    if '--seed' in sys.argv: seed.update(json.loads(Path(sys.argv[sys.argv.index('--seed') + 1]).read_text(encoding='utf-8')))
    for p in glob.glob(str(ROOT / f'data/i18n/tr_in/{code}/*.json')):
        xs = json.loads(Path(p).read_text(encoding='utf-8'))
        if isinstance(xs, dict):          # {"번호": "번역"} — 빠진 번호만 채운 파일
            for i, v in xs.items(): out[int(i)] = v
            continue
        a = int(Path(p).stem); want = min(100, 818 - a)   # 구간 파일은 처음 818개까지(뒤에 붙은 문구는 more_*.json)
        if not isinstance(xs, list) or len(xs) != want: errs.append(f'{Path(p).name}: 길이 {len(xs) if isinstance(xs, list) else "?"} (있어야 할 수 {want})'); continue
        for i, v in enumerate(xs): out[a + i] = v
    for i, k in enumerate(L):
        if ok(k, seed.get(k)): out[i] = seed[k]
    if sys.argv[1] == 'todo':             # 아직 번역이 없는 번호만 보여 준다
        for i, k in enumerate(L):
            if out[i] is None: print(f'{i}\t' + k.replace('\n', '\\n'))
        sys.exit(0)
    for i, k in enumerate(L):
        v = out[i]
        if v is None: errs.append(f'{i}: 번역 없음'); continue
        if not isinstance(v, str): errs.append(f'{i}: 문자열 아님'); continue
        if v and (HAN.search(v) or '@' in v and '@' in k): errs.append(f'{i}: 한글·@ 남음 — {v[:40]}')
        if v and sorted(PH.findall(k)) != sorted(PH.findall(v)): errs.append(f'{i}: 자리표 다름 — {k[:30]} → {v[:30]}')
    if errs:
        print('\n'.join(errs[:60])); print(f'어긋남 {len(errs)}개'); sys.exit(1)
    (ROOT / 'data/i18n/tr').mkdir(exist_ok=True)
    (ROOT / f'data/i18n/tr/{code}.json').write_text(json.dumps({'s': dict(zip(L, out))}, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
    print(f'OK {code}: 번역 {sum(1 for v in out if v)} · 빈 값 {sum(1 for v in out if not v)}')
