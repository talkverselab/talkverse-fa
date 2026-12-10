#!/usr/bin/python3
"""회화 파일 → 감정 계획 data/tts/plan/<편id>.json 자동 생성(2026-11-07 사용자 지시 — 감정을 다시 손으로 적지 않는다).
턴의 `emotion`, 감정이 바뀌는 턴은 `segs`([[감정, 입말 본문], …])를 읽는다. 목소리는 편의 `cast`(A 외 인물), 고정 인물은 없어도 이름으로 채운다.
본문을 고친 뒤 다시 돌리면 된다. segs 가 tl_col 과 어긋나면 check_plan.py 가 잡는다. make_jobs.py 는 이 계획의 (목소리, 감정)으로 참고 음성과 조각을 만든다.
  python3 tools/tts/make_plan.py [편id...]   (없으면 전편)"""
import json, sys
import ttslib as L
FIXED = {'سارا': 'sara', 'نگار': 'negar', 'آرش': 'arash', 'رضا': 'reza'}
bad = n = 0
for ep in sys.argv[1:] or sorted(k for k in L.EP):
    d = json.load(open(L.EP[ep], encoding='utf-8'))
    cast = {k: d.get('cast', {}).get(k) or FIXED.get(v) for k, v in d['speakers'].items() if k != 'A'}
    miss = [k for k, v in cast.items() if not v]
    T = {}
    for t in d['turns']:
        if t.get('segs'):
            T[str(t['num'])] = {'segs': t['segs']}
        elif t.get('emotion'):
            T[str(t['num'])] = {'segs': [[t['emotion'], t['tl_col']]]}
        else:
            miss.append(f"턴{t['num']} emotion")
    if miss:
        print(ep, '빠짐', miss); bad += 1; continue
    json.dump({'ep': ep, 'cast': cast, 'turns': T}, open(f'{L.R}/data/tts/plan/{ep}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
    n += 1
print('계획', n, '문제', bad)
