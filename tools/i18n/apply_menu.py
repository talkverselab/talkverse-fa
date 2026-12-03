#!/usr/bin/env python3
"""uk 의 화면 문구 번역표(~/talkverse/_shared/menu/, 2026-12-04)를 data/i18n/tr/<코드>.json 에 얹는다. shared 먼저, app/fa 가 이긴다.
값이 "" 인 것(일부러 비움)과 표에 없는 문구는 지금 번역을 그대로 둔다. 다음: tools/i18n/pack_ui.py → tools/script_publish.py --publish"""
import json
from pathlib import Path
R = Path(__file__).resolve().parents[2]; M = Path.home() / 'talkverse/_shared/menu'
for p in sorted((R / 'data/i18n/tr').glob('*.json')):
    c = p.stem; cur = json.loads(p.read_text(encoding='utf-8'))['s']; t = {}
    for f in (M / f'shared/{c}.json', M / f'app/fa/{c}.json'):
        if f.exists(): t.update(json.loads(f.read_text(encoding='utf-8')))
    new = {k: (t[k] if t.get(k) else v) for k, v in cur.items()}
    print(c, '표에서 바뀜', sum(new[k] != cur[k] for k in cur), '· 표가 비운 것', sum(1 for k in cur if t.get(k) == ''), '· 표에 없음', sum(k not in t for k in cur))
    p.write_text(json.dumps({'s': new}, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
