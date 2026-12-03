#!/usr/bin/env python3
"""밑글 회화 한 편을 젬마(GB10)에 보내 줄마다 바꿔 말한 문장 2개를 받는다 — 한 번에 한 편, 제한 30분, 실패하면 5분 뒤 한 번 더.
  python3 tools/gemma_para_fa.py [편id…]     밑글 data/review/shadow/draft/<편id>.json → 변형 data/review/shadow/gemma/<편id>.json
밑글 = {id,title,twist,lines:[{sp,fa,lit,ko}],keys:[{fa,exp,ko}]} (fa = 입말, 핵심 표현은 대괄호). 서비스 설정은 건드리지 않는다."""
import json, sys, time, urllib.request
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
D, G = ROOT / 'data/review/shadow/draft', ROOT / 'data/review/shadow/gemma'
URL = 'http://100.84.94.23:11434/api/chat'


def ask(ep):
    body = '\n'.join(f"{i + 1}. {l['sp']}: {l['fa'].replace('[', '').replace(']', '')}  ({l['ko']})" for i, l in enumerate(ep['lines']))
    msg = f'''این یک گفت‌وگوی کوتاه برای زبان‌آموزان مبتدی فارسی است (زبان محاوره‌ای تهران). عنوان: {ep['title']}

{body}

برای هر خط دو جملهٔ جایگزین بنویس: همان معنی، همان گوینده، همان لحن (تو/شما عوض نشود)، محاوره‌ای و طبیعی مثل حرف زدن واقعی مردم تهران، کوتاه و ساده، فقط با خط فارسی. جمله‌ها باید با خط قبل و بعد جور باشند.
فقط JSON بده، بدون هیچ توضیحی: {{"lines":[{{"n":1,"v":["...","..."]}}, ...]}}'''
    req = urllib.request.Request(URL, json.dumps({'model': 'gemma4:31b-it-qat', 'stream': False, 'think': False, 'format': 'json',
        'options': {'temperature': 0.7, 'num_ctx': 4096}, 'messages': [{'role': 'user', 'content': msg}]}).encode(), {'Content-Type': 'application/json'})
    out = json.loads(json.load(urllib.request.urlopen(req, timeout=1800))['message']['content'])
    assert len(out['lines']) == len(ep['lines']) and all(len(x['v']) == 2 for x in out['lines'])
    return out['lines']


if __name__ == '__main__':
    G.mkdir(parents=True, exist_ok=True)
    for f in sorted(D.glob('*.json')):
        if (sys.argv[1:] and f.stem not in sys.argv[1:]) or (G / f.name).exists(): continue
        ep = json.loads(f.read_text(encoding='utf-8'))
        for t in (1, 2):
            try:
                t0 = time.time(); v = ask(ep)
                (G / f.name).write_text(json.dumps({'id': ep['id'], 'lines': v}, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
                print(f'{f.stem} OK {time.time() - t0:.0f}s', flush=True); break
            except Exception as e:
                print(f'{f.stem} try{t}: {str(e)[:80]}', flush=True)
                if t == 1: time.sleep(300)
