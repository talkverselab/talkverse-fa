#!/usr/bin/env python3
"""문장 연습용 묶음 — 무료 R1 회화(검수된 편)의 턴을 옛 화면(학습 탭·문장 말하기·문장 카드·오늘의 학습)이 읽는 틀로 뽑는다.

  python3 tools/build_l1_practice.py   # assets/data/dialogues/R1/**(free) → assets/data/dialogues/L1.json

옛 L1 초안 5편은 data/dialogues_old/ 에 두고 화면에서 뺐다(2026-12-08). 이름 자리표({name})가 든 편은 뺀다.
회화를 고치면 다시 돌리고 assets/data/version.json 의 db 번호를 올린다(턴을 다시 채움 — 문장 학습 기록이 지워진다).
"""
import glob, json
from pathlib import Path
R = Path(__file__).resolve().parents[1]
eps = []
FEM = {'negar', 'sara'}  # 상대역 목소리 성별(기기 음성 고르기) — 그 밖은 남자
for f in sorted(glob.glob(str(R / 'assets/data/dialogues/R1/*/*.json'))):
    d = json.loads(Path(f).read_text(encoding='utf-8'))
    if not d.get('free'): continue
    if '{' in json.dumps([[t.get(k, '') for k in ('tl', 'tl_col', 'ko', 'rd')] for t in d['turns']], ensure_ascii=False).replace('[', '').replace(']', ''): continue
    eps.append({'id': d['id'], 'title': d['title'], 'emoji': d.get('emoji', '💬'), 'scenario': d.get('scene', ''),
                'turns': [{'num': t['num'], 'speaker': t['speaker'] if t['speaker'] == 'A' else ('Bf' if (d.get('cast') or {}).get('B') in FEM else 'Bm'), 'es': t.get('tl_col') or t['tl'], 'rd': t.get('rd'),
                           'ko': t.get('ko'), 'note': t.get('note'), 'tags': t.get('tags') or []} for t in d['turns']]})
out = {'level': 'L1', 'variety': 'fa_IR', 'version': 'v3-practice', 'schema': 'v2-L1-8turn', 'title': 'L1', 'description': '',
       'characters': {'A': {'name': 'A', 'role': '', 'gender': 'male'}, 'Bf': {'name': 'B', 'role': '', 'gender': 'female'}, 'Bm': {'name': 'B', 'role': '', 'gender': 'male'}},
       'function_words': [], 'episodes': eps}
(R / 'assets/data/dialogues/L1.json').write_text(json.dumps(out, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
print(len(eps), '편', sum(len(e['turns']) for e in eps), '턴')
